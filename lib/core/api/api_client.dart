import 'package:flixie_app/core/auth/startup_trace.dart';
import 'dart:convert';
import 'dart:async';
import 'package:flutter/foundation.dart'
    show compute, kDebugMode, visibleForTesting;
import 'package:http/http.dart' as http;
import 'package:flixie_app/core/utils/app_logger.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  final String? code;

  const ApiException({
    required this.statusCode,
    required this.message,
    this.code,
  });

  @override
  String toString() => message;
}

/// An absent result means the server confirmed a previously validated body.
typedef ApiGetResult = ({dynamic data, String? etag});

class _PendingGet {
  _PendingGet(this.response);
  final Future<ApiGetResult?> response;

  // Preserve a shared Future for body-only callers. Only subscribe when a
  // caller needs it, so an unused projection cannot leak a second error.
  late final Future<dynamic> data = response.then((value) => value?.data);
}

class ApiClient {
  static http.Client? _testClient;
  static http.Client? _transport;

  /// Application-owned transport. Tests can still override requests explicitly
  /// or use runWithClient before application initialisation.
  static void initializeTransport({http.Client? client}) {
    _transport ??= client ?? http.Client();
  }

  static void closeTransport() {
    _transport?.close();
    _transport = null;
  }

  /// Native frame callbacks do not retain runWithClient's zone. Device tests
  /// supply a client explicitly and restore null in tearDown. Caller owns it.
  @visibleForTesting
  static void useClientForTesting(http.Client? client) {
    _testClient = client;
    _inFlightGets.clear();
  }

  // Debug runs use the local API; profile/release builds use production.
  // Explicit API_BASE_URL always takes precedence over USE_PROD_API.
  static const bool _useProdApi = bool.fromEnvironment(
    'USE_PROD_API',
    defaultValue: !kDebugMode,
  );
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: _useProdApi
        ? 'https://flixie-api-fmcehvaecwdheccm.northeurope-01.azurewebsites.net'
        : 'http://localhost:3000',
  );

  static const Duration _timeout = Duration(seconds: 15);

  /// Maximum number of automatic retries when the server returns a 500
  /// DATABASE_ERROR response (Supabase overload).
  static const int _maxRetries = 2;

  /// Back-off delays between consecutive retry attempts.
  static const List<Duration> _retryDelays = [
    Duration(milliseconds: 600),
    Duration(milliseconds: 1200),
  ];

  /// In-flight GETs keyed by session, URI, request scope and validator.
  /// Concurrent callers for the same URL share a single network request,
  /// which prevents the common "N widgets fetch the same endpoint in the
  /// same frame" pattern that puts unnecessary load on Supabase.
  static final _inFlightGets = <(String, String?), _PendingGet>{};

  static int _sessionGeneration = 0;

  /// Changes on sign-out or auth provider replacement, not token refresh.
  static int get sessionGeneration => _sessionGeneration;

  static int _tokenRevision = 0;
  static int get tokenRevision => _tokenRevision;
  static String? _token;
  static Future<String> Function()? _authTokenRefresher;
  static Future<String>? _tokenRefreshInFlight;

  static void setToken(String? token) {
    _tokenRevision++;
    if (token == null) {
      _sessionGeneration++;
      _tokenRefreshInFlight = null;
    }
    _token = token;
    if (token != null) {
      apiLogger.d('Token set');
    } else {
      apiLogger.d('Token cleared');
      // Clear deduplication state on sign-out so stale auth-keyed entries
      // are not reused by a subsequent user session.
      _inFlightGets.clear();
    }
  }

  static void setAuthTokenRefresher(Future<String> Function()? refresher) {
    _sessionGeneration++;
    _inFlightGets.clear();
    _tokenRefreshInFlight = null;
    _authTokenRefresher = refresher;
  }

  static String? getToken() => _token;

  static Map<String, String> _headers({bool includeAuth = true}) {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (includeAuth && _token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  static Uri _buildUri(String path, {Map<String, String>? queryParams}) {
    final uri = Uri.parse('$baseUrl$path');
    if (queryParams != null && queryParams.isNotEmpty) {
      return uri.replace(queryParameters: queryParams);
    }
    return uri;
  }

  // A transport response can reference a live request or stream. Send only
  // its bytes and headers, preserving http's charset handling in the worker.
  static dynamic _decodeBody((List<int>, Map<String, String>) message) {
    final (bytes, headers) = message;
    return jsonDecode(http.Response.bytes(bytes, 200, headers: headers).body);
  }

  static Future<dynamic> _parseResponse(http.Response response) async {
    Future<dynamic> decode() async {
      if (response.bodyBytes.length > 32 * 1024) {
        return compute(_decodeBody, (response.bodyBytes, response.headers),
            debugLabel: 'API JSON decode');
      }
      return jsonDecode(response.body);
    }

    if (response.statusCode >= 400) {
      String? serverMessage;
      String? code;
      try {
        final decoded = await decode();
        if (decoded is Map<String, dynamic>) {
          final value = decoded['error'] ?? decoded['message'];
          if (value is String) serverMessage = value;
          if (decoded['code'] is String) code = decoded['code'] as String;
        }
      } catch (_) {
        // HTML proxy errors and malformed responses are not user messages.
      }
      final message = _responseMessage(response.statusCode, serverMessage);
      apiLogger.e(
          'Error ${response.statusCode}${code == null ? '' : ' ($code)'}: ${serverMessage ?? message}');
      throw ApiException(
        statusCode: response.statusCode,
        message: message,
        code: code,
      );
    }
    if (response.bodyBytes.isEmpty) return null;
    return decode();
  }

  static String _responseMessage(int status, String? message) {
    if (status == 401) return 'Please sign in again to continue.';
    if (status == 429) {
      return 'Too many requests. Wait a moment, then try again.';
    }
    if (status >= 500) {
      return 'Flixie is having trouble responding. Please try again shortly.';
    }
    final value = message?.trim() ?? '';
    final technical = RegExp(
      r'prisma|sql|stack trace|exception|<[^>]+>|https?://',
      caseSensitive: false,
    ).hasMatch(value);
    if (value.isNotEmpty && value.length <= 300 && !technical) return value;
    if (status == 403) return 'You don’t have permission to do this.';
    if (status == 404) {
      return 'This item is no longer available. Refresh and try again.';
    }
    if (status == 409) {
      return 'This has changed since you opened it. Refresh and try again.';
    }
    return 'Please check the details you entered and try again.';
  }

  static Future<T> _send<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on TimeoutException {
      throw const ApiException(
        statusCode: 0,
        code: 'REQUEST_TIMEOUT',
        message:
            'Flixie took too long to respond. If you were saving a change, check whether it saved before trying again.',
      );
    } on http.ClientException {
      throw const ApiException(
        statusCode: 0,
        code: 'CONNECTION_ERROR',
        message:
            'Couldn’t connect to Flixie. Check your internet connection. If you were saving a change, check whether it saved before trying again.',
      );
    }
  }

  /// Performs a GET request.
  ///
  /// Concurrent calls for the **same URL + auth combination** are coalesced
  /// into a single network request (in-flight deduplication).  This prevents
  /// the "N widgets all fetch the same endpoint on the same frame" pattern
  /// that overloads the Supabase database.
  ///
  /// [requestScope] separates loads after explicit cache invalidation without
  /// changing the request URL. Ordinary callers keep the default scope.
  ///
  /// If the server responds with a 500 DATABASE_ERROR the request is retried
  /// up to [_maxRetries] times with exponential back-off before propagating
  /// the error to the caller.
  static Future<dynamic> get(
    String path, {
    Map<String, String>? queryParams,
    bool authenticated = true,
    Object? requestScope,
  }) =>
      _get(path,
              queryParams: queryParams,
              authenticated: authenticated,
              requestScope: requestScope)
          .data;

  /// A conditional read must not join a caller expecting an unconditional body.
  /// Validators belong to the feature that owns the matching account data.
  static Future<ApiGetResult?> getIfChanged(
    String path, {
    String? ifNoneMatch,
  }) =>
      _get(path, ifNoneMatch: ifNoneMatch).response;

  static _PendingGet _get(
    String path, {
    String? ifNoneMatch,
    Map<String, String>? queryParams,
    bool authenticated = true,
    Object? requestScope,
  }) {
    final uri = _buildUri(path, queryParams: queryParams);
    final key = (
      '${authenticated ? _sessionGeneration : 'anon'}:$uri:${requestScope ?? ''}',
      ifNoneMatch
    );

    final existing = _inFlightGets[key];
    if (existing != null) {
      apiLogger.d('GET $uri [coalesced]');
      return existing;
    }

    final future = _withAuthRetry(
      authenticated: authenticated,
      requestLabel: 'GET $uri',
      request: () => _fetchWithRetry(uri,
          authenticated: authenticated, ifNoneMatch: ifNoneMatch),
    );
    final pending = _PendingGet(future);
    _inFlightGets[key] = pending;
    void clearInFlight() {
      if (identical(_inFlightGets[key], pending)) {
        _inFlightGets.remove(key);
      }
    }

    // Do not return the removed Future from the error callback: doing so
    // creates a second, unhandled copy of an otherwise handled failure.
    future.then<void>(
      (_) {
        clearInFlight();
      },
      onError: (Object _) {
        clearInFlight();
      },
    );
    return pending;
  }

  static Future<T> _withAuthRetry<T>({
    required bool authenticated,
    required String requestLabel,
    required Future<T> Function() request,
  }) async {
    final session = _sessionGeneration;
    final hadAuthToken = _token?.isNotEmpty ?? false;
    void checkSession() {
      if (authenticated && session != _sessionGeneration) {
        throw StateError('Session changed while request was pending');
      }
    }

    try {
      final result = await _send(request);
      checkSession();
      return result;
    } on ApiException catch (error) {
      checkSession();
      if (!authenticated ||
          !hadAuthToken ||
          (_token?.isEmpty ?? true) ||
          error.statusCode != 401 ||
          _authTokenRefresher == null) {
        rethrow;
      }
      apiLogger.w(
        '$requestLabel returned 401 - refreshing auth token and retrying once',
      );
      await refreshAuthToken();
      checkSession();
      final result = await _send(request);
      checkSession();
      return result;
    }
  }

  /// One bounded forced refresh shared by 401 retries and explicit recovery.
  /// The refresher returns a token; only this guarded owner may install it.
  static Future<void> refreshAuthToken() async {
    final refresher = _authTokenRefresher;
    if (refresher == null) return;
    final session = _sessionGeneration;
    final refreshFuture = _tokenRefreshInFlight ??= Future<String>.sync(
      refresher,
    ).timeout(const Duration(seconds: 8));
    try {
      final token = await refreshFuture;
      if (session == _sessionGeneration &&
          identical(_tokenRefreshInFlight, refreshFuture)) {
        setToken(token);
      }
    } finally {
      if (identical(_tokenRefreshInFlight, refreshFuture)) {
        _tokenRefreshInFlight = null;
      }
    }
  }

  static Future<ApiGetResult?> _fetchWithRetry(
    Uri uri, {
    required bool authenticated,
    String? ifNoneMatch,
  }) async {
    // Redact Authorization header from logs
    final headers = _headers(includeAuth: authenticated);
    if (uri.pathSegments.contains('watch-plans')) {
      headers['Accept'] = 'application/json; plan-version=2';
    }
    final headersForLog = Map<String, String>.from(headers);
    if (headersForLog.containsKey('Authorization')) {
      headersForLog['Authorization'] = '[REDACTED]';
    }
    apiLogger.d('GET $uri');
    apiLogger.d('Headers: $headersForLog');
    if (ifNoneMatch != null) headers['If-None-Match'] = ifNoneMatch;

    for (var attempt = 0; attempt <= _maxRetries; attempt++) {
      try {
        final phase = uri.path == '/groups/home/watch-plans'
            ? 'api.home-plans-group'
            : RegExp(r'^/requests/[^/]+/all$').hasMatch(uri.path)
                ? 'api.home-plans-direct'
                : uri.path.startsWith('/users/external-id/')
                    ? 'api.profile'
                    : uri.path == '/users/me/terms'
                        ? 'api.terms'
                        : 'api.other';
        final response = await StartupTrace.run(
            '$phase.transport',
            () => ((_testClient ?? _transport)?.get ?? http.get)(uri,
                    headers: headers)
                .timeout(_timeout));
        final server = <String, Object?>{
          'status': response.statusCode,
          'bytes': response.bodyBytes.length
        };
        for (final match in RegExp(r'(app|auth|data);dur=([0-9.]+)')
            .allMatches(response.headers['server-timing'] ?? '')) {
          final value = double.tryParse(match.group(2)!);
          if (value != null && value.isFinite) {
            server['${match.group(1)}Ms'] = value;
          }
        }
        StartupTrace.mark('$phase.response', server);
        apiLogger.d('Response ${response.statusCode}');
        if (response.statusCode == 304 && ifNoneMatch != null) return null;
        final data = await StartupTrace.run(
            '$phase.decode', () => _parseResponse(response));
        return (data: data, etag: response.headers['etag']);
      } on ApiException catch (e) {
        if (e.statusCode == 500 &&
            e.code == 'DATABASE_ERROR' &&
            attempt < _maxRetries) {
          apiLogger.w(
            'DATABASE_ERROR (attempt ${attempt + 1}/$_maxRetries) for $uri - '
            'retrying in ${_retryDelays[attempt].inMilliseconds}ms…',
          );
          await Future<void>.delayed(_retryDelays[attempt]);
          continue;
        }
        rethrow;
      }
    }
    // Unreachable - the loop always returns or rethrows.
    throw StateError('Unreachable retry loop exit for $uri');
  }

  static Future<dynamic> post(
    String path, {
    dynamic body,
    Duration? timeout,
    bool logRequestBody = true,
  }) async {
    // Redact sensitive fields if present
    dynamic logBody = body;
    if (body is Map && body.containsKey('password')) {
      logBody = Map.of(body);
      logBody['password'] = '[REDACTED]';
      if (logBody.containsKey('newPassword')) {
        logBody['newPassword'] = '[REDACTED]';
      }
      if (logBody.containsKey('currentPassword')) {
        logBody['currentPassword'] = '[REDACTED]';
      }
    }
    apiLogger.d('POST $path');
    apiLogger.d(
      'Headers: ${_headers().map((k, v) => MapEntry(k, k == "Authorization" ? "[REDACTED]" : v))}',
    );
    if (logRequestBody && logBody != null) apiLogger.d('Body: $logBody');
    return _withAuthRetry(
      authenticated: true,
      requestLabel: 'POST $path',
      request: () async {
        final response = await ((_testClient ?? _transport)?.post ?? http.post)(
          _buildUri(path),
          headers: _headers(),
          body: body != null ? jsonEncode(body) : null,
        ).timeout(timeout ?? _timeout);
        return _parseResponse(response);
      },
    );
  }

  static Future<dynamic> put(String path, {dynamic body}) async {
    return _withAuthRetry(
      authenticated: true,
      requestLabel: 'PUT $path',
      request: () async {
        final response = await ((_testClient ?? _transport)?.put ?? http.put)(
          _buildUri(path),
          headers: _headers(),
          body: body != null ? jsonEncode(body) : null,
        ).timeout(_timeout);
        return _parseResponse(response);
      },
    );
  }

  static Future<dynamic> patch(String path, {dynamic body}) async {
    return _withAuthRetry(
      authenticated: true,
      requestLabel: 'PATCH $path',
      request: () async {
        final response =
            await ((_testClient ?? _transport)?.patch ?? http.patch)(
          _buildUri(path),
          headers: _headers(),
          body: body != null ? jsonEncode(body) : null,
        ).timeout(_timeout);
        return _parseResponse(response);
      },
    );
  }

  static Future<dynamic> delete(String path, {dynamic body}) async {
    return _withAuthRetry(
      authenticated: true,
      requestLabel: 'DELETE $path',
      request: () async {
        final request = http.Request('DELETE', _buildUri(path));
        request.headers.addAll(_headers());
        if (body != null) {
          request.body = jsonEncode(body);
        }
        final response =
            await ((_testClient ?? _transport)?.send(request) ?? request.send())
                .then(http.Response.fromStream)
                .timeout(_timeout);
        return _parseResponse(response);
      },
    );
  }
}
