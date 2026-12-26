import 'dart:convert';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/auth/firebase_environment.dart';
import 'package:flixie_app/core/navigation/current_route.dart';
import 'foreground_inbox_tracker.dart';
import 'package:flixie_app/models/notification.dart';
import 'foreground_notification_dispatcher.dart';
import 'foreground_watch_plan_notice.dart';
import 'dart:io';
import 'package:flixie_app/core/navigation/tab_refresh_controller.dart';
import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:go_router/go_router.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'package:flixie_app/core/auth/firebase_options.dart';
import 'package:flixie_app/core/auth/notification_deep_link.dart';
import 'package:flixie_app/core/auth/watch_plan_reminder_policy.dart';
import 'package:flixie_app/core/utils/app_logger.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';

bool _hasFirebaseDartDefines(FirebaseOptions options) {
  return options.apiKey.isNotEmpty &&
      options.appId.isNotEmpty &&
      options.messagingSenderId.isNotEmpty &&
      options.projectId.isNotEmpty;
}

/// Top-level handler for messages received while the app is in the background
/// or terminated. Must be a top-level function (not a class method) so that
/// FCM can invoke it in a separate isolate.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (FirebaseEnvironment.useEmulators) return;
  try {
    if (Firebase.apps.isEmpty) {
      final options = DefaultFirebaseOptions.currentPlatform;
      if (_hasFirebaseDartDefines(options)) {
        await Firebase.initializeApp(
          options: options,
        );
      } else {
        await Firebase.initializeApp();
      }
    }
  } catch (e) {
    logger.w('[FCM] Background isolate Firebase init failed: $e');
  }

  logger.d(
      '[FCM] Background message received id=${message.messageId} title=${message.notification?.title} data=${message.data}');

  // Android displays notification payloads itself in the background, but
  // data-only watch-request pushes are silent unless the app shows them.
  if (message.notification == null) {
    await PushNotificationService.showBackgroundDataNotification(message);
  }
}

/// Manages Firebase Cloud Messaging for push notifications.
///
/// Call [initialize] after the user is authenticated to register the device
/// token with the backend and wire up foreground / background handlers.
/// Call [removeToken] when the user signs out.
class PushNotificationService {
  PushNotificationService._();

  static final _messaging = FirebaseMessaging.instance;
  static final _localNotifications = FlutterLocalNotificationsPlugin();
  static const _nativeTapChannel = MethodChannel('flixie/push_taps');
  static StreamSubscription<String>? _tokenRefreshSubscription;
  static StreamSubscription<RemoteMessage>? _onMessageSubscription;
  static StreamSubscription<RemoteMessage>? _onMessageOpenedSubscription;
  static Future<void>? _initializationFuture;
  static String? _initializedUserId;
  static Timer? _pendingNavigationTimer;
  static GoRouter? _router;
  static AnalyticsController? _analytics;
  static Map<String, dynamic>? _pendingAlertPayload;
  static GlobalKey<NavigatorState>? _navigatorKey;
  static final _watchPlanNotices = WatchPlanNoticePresenter();
  static String? _pendingNavigationPath;
  static String? _openingNotificationPath;
  static bool _navigationReady = false;
  static bool _nativeTapBridgeInitialized = false;
  static bool _localNotificationsReady = false;
  static bool _timeZonesInitialized = false;
  static bool _usingTimeZoneFallback = false;
  static String? _lastNavigatedPath;
  static DateTime? _lastNavigatedAt;

  /// The database ID (not Firebase UID) of the logged-in user. Used to suppress
  /// notifications intended for a different user (e.g. the sender).
  static String? _currentUserId;
  static final _inboxTracker = ForegroundInboxTracker();
  static final Map<String, Future<void>> _watchPlanReminderScheduling = {};

  /// High-importance notification channel used for Android.
  static const _androidChannel = AndroidNotificationChannel(
    'flixie_notifications',
    'Flixie Notifications',
    description: 'Friend and Watch Plan notifications from Flixie.',
    importance: Importance.high,
  );

  static const _navigationRetryDelay = Duration(milliseconds: 250);
  static const _duplicateNavigationWindow = Duration(seconds: 2);
  static const int _maxNavigationAttempts = 12;

  /// Connects push navigation directly to the app router. Any notification
  /// tapped during startup is retained and applied once routing is available.
  static void attachRouter(GoRouter router, {AnalyticsController? analytics}) {
    _router = router;
    _analytics = analytics;
  }

  /// Releases the router owned by an app root that is being disposed.
  /// A retiring root must not disconnect a newer root's router.
  static void detachRouter(GoRouter router) {
    if (!identical(_router, router)) {
      return;
    }
    _router = null;
    _analytics = null;
    _pendingAlertPayload = null;
    _navigatorKey = null;
    _navigationReady = false;
    _pendingNavigationTimer?.cancel();
    _pendingNavigationTimer = null;
  }

  /// Schedules two device-local nudges for a confirmed watch plan. They are
  /// deliberately local: no server job is required and each participant gets
  /// reminders according to their own device clock and permissions.
  static Future<void> scheduleWatchPlanReminders({
    required String planId,
    required DateTime scheduledFor,
    bool dateOnly = false,
    required String title,
    required String withName,
    required String deepLink,
    String scope = 'DIRECT',
  }) {
    final key = '$scope:$planId';
    final previous = _watchPlanReminderScheduling[key] ?? Future<void>.value();
    final scheduled = previous.then((_) => _scheduleWatchPlanReminders(
          planId: planId,
          scheduledFor: scheduledFor,
          dateOnly: dateOnly,
          title: title,
          withName: withName,
          deepLink: deepLink,
          scope: scope,
        ));
    _watchPlanReminderScheduling[key] = scheduled;
    return scheduled.whenComplete(() {
      if (identical(_watchPlanReminderScheduling[key], scheduled)) {
        _watchPlanReminderScheduling.remove(key);
      }
    });
  }

  static Future<void> _scheduleWatchPlanReminders({
    required String planId,
    required DateTime scheduledFor,
    bool dateOnly = false,
    required String title,
    required String withName,
    required String deepLink,
    required String scope,
  }) async {
    try {
      // Home can refresh before auth has completed notification setup. Wait
      // for that in-flight setup instead of silently dropping the reminder.
      if (!_localNotificationsReady && _initializationFuture != null) {
        await _initializationFuture;
      }
      if (!_localNotificationsReady) {
        logger.w(
            '[Local reminders] Skipped $planId: notifications are not ready');
        return;
      }
      final currentUserId = _currentUserId;
      if (currentUserId == null || currentUserId.isEmpty) {
        logger.w('[Local reminders] Skipped $planId: no signed-in user');
        return;
      }
      if (!_timeZonesInitialized) {
        tz.initializeTimeZones();
        try {
          final deviceTimeZone = await FlutterTimezone.getLocalTimezone();
          tz.setLocalLocation(tz.getLocation(deviceTimeZone));
        } on MissingPluginException catch (error) {
          // A hot restart cannot register a newly-added native plugin. Keep
          // scheduling in this session using Dart's local DateTime instants;
          // a full app restart restores the named time-zone path.
          _usingTimeZoneFallback = true;
          logger.w('[Local reminders] Time-zone plugin unavailable: $error');
        }
        _timeZonesInitialized = true;
      }
      final reminderId = _watchPlanReminderId(planId, scope);
      final followUpId = (reminderId + 1) & 0x3fffffff;
      final morningId = (reminderId + 2) & 0x3fffffff;
      await _localNotifications.cancel(reminderId);
      await _localNotifications.cancel(followUpId);
      await _localNotifications.cancel(morningId);
      // Older builds could schedule before auth attached the current user,
      // producing a second set under the anonymous identity. Remove that set
      // whenever the canonical signed-in schedule is refreshed.
      final anonymousId = _watchPlanReminderIdForUser(
        planId,
        scope,
        'anonymous',
      );
      await _localNotifications.cancel(anonymousId);
      await _localNotifications.cancel((anonymousId + 1) & 0x3fffffff);
      await _localNotifications.cancel((anonymousId + 2) & 0x3fffffff);

      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          _androidChannel.id,
          _androidChannel.name,
          channelDescription: _androidChannel.description,
          icon: 'ic_stat_flixie',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: false,
          presentBanner: false,
          presentBadge: true,
          presentSound: false,
        ),
      );
      final now = DateTime.now();
      final times =
          watchPlanReminderTimes(scheduledFor, now: now, dateOnly: dateOnly);
      tz.TZDateTime scheduleAt(DateTime dateTime) => _usingTimeZoneFallback
          ? tz.TZDateTime.from(dateTime.toUtc(), tz.UTC)
          : tz.TZDateTime.from(dateTime, tz.local);
      if (times.morning != null) {
        await _localNotifications.zonedSchedule(
          morningId,
          'Watch plan today',
          'Remember you’re seeing $title with $withName today.',
          scheduleAt(times.morning!),
          details,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: deepLink,
        );
      }
      if (times.beforeWatch != null) {
        await _localNotifications.zonedSchedule(
          reminderId,
          'Watch starts soon',
          watchPlanOneHourReminderBody(
            title: title,
            withName: withName,
            scope: scope,
          ),
          scheduleAt(times.beforeWatch!),
          details,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: deepLink,
        );
      }
      if (times.followUp != null) {
        await _localNotifications.zonedSchedule(
          followUpId,
          'Did you watch $title?',
          'Log your watch and add your rating when you’re ready.',
          scheduleAt(times.followUp!),
          details,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: deepLink,
        );
      }
      final pending = await _localNotifications.pendingNotificationRequests();
      logger.i(
        '[Local reminders] Registered $planId '
        '(morning=${times.morning != null}, oneHour=${times.beforeWatch != null}, '
        'followUp=${times.followUp != null}, pending=${pending.length})',
      );
    } catch (error) {
      logger.w('[Local reminders] Unable to schedule $planId: $error');
    }
  }

  // Plans can be cancelled or completed on a different device. Discover
  // their existing reminders even on the first refresh after a cold start.
  static Future<Set<String>> pendingUnifiedPlans(String viewer) async {
    if (!_localNotificationsReady && _initializationFuture != null) {
      await _initializationFuture;
    }
    if (!_localNotificationsReady || viewer != _currentUserId) return {};
    final pending = await _localNotifications.pendingNotificationRequests();
    final ids = <String>{};
    for (final notification in pending) {
      final path = notification.payload;
      if (path == null || !path.startsWith('/plans/')) continue;
      final id = path.substring('/plans/'.length);
      if (id.isEmpty || id.contains('/')) continue;
      for (final user in [viewer, 'anonymous']) {
        final base = _watchPlanReminderIdForUser(id, 'UNIFIED', user);
        if (((notification.id - base) & 0x3fffffff) <= 2) ids.add(id);
      }
    }
    return ids;
  }

  static Future<void> cancelWatchPlanReminders(
    String planId, {
    String scope = 'DIRECT',
  }) async {
    // Let an in-flight Home refresh finish scheduling before removing this
    // plan's reminders; otherwise it can recreate them after a decline.
    final pending = _watchPlanReminderScheduling['$scope:$planId'];
    if (pending != null) await pending;
    if (!_localNotificationsReady && _initializationFuture != null) {
      await _initializationFuture;
    }
    if (!_localNotificationsReady) return;
    final reminderId = _watchPlanReminderId(planId, scope);
    await _localNotifications.cancel(reminderId);
    await _localNotifications.cancel((reminderId + 1) & 0x3fffffff);
    await _localNotifications.cancel((reminderId + 2) & 0x3fffffff);
    final anonymousId = _watchPlanReminderIdForUser(
      planId,
      scope,
      'anonymous',
    );
    await _localNotifications.cancel(anonymousId);
    await _localNotifications.cancel((anonymousId + 1) & 0x3fffffff);
    await _localNotifications.cancel((anonymousId + 2) & 0x3fffffff);
  }

  /// Dart's String.hashCode is deliberately not stable between app launches.
  /// Local notification IDs must survive a restart, so use a deterministic
  /// FNV-1a hash over the signed-in user, plan scope and plan ID instead.
  static int _watchPlanReminderId(String planId, String scope) {
    return _watchPlanReminderIdForUser(
      planId,
      scope,
      _currentUserId ?? 'anonymous',
    );
  }

  static int _watchPlanReminderIdForUser(
    String planId,
    String scope,
    String userId,
  ) {
    final key = '$userId:$scope:$planId';
    var hash = 0x811c9dc5;
    for (final unit in key.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash & 0x3ffffffc;
  }

  /// Captures an FCM notification launch before the widget tree and auth
  /// redirects start. Navigation is deliberately deferred until [initialize]
  /// confirms that the signed-in app shell is ready.
  static Future<void> captureInitialNotification() async {
    if (FirebaseEnvironment.useEmulators) return;
    _initializeNativeTapBridge();
    _ensureRemoteTapListener();
    try {
      final message = await _messaging.getInitialMessage();
      if (message == null) return;
      _pendingAlertPayload = {
        ...message.data,
        '_transportMessageId': message.messageId
      };
      _pendingNavigationPath = notificationDeepLinkPath(message.data);
      logger.i(
        '[FCM] Captured cold-start notification → $_pendingNavigationPath',
      );
      _flushPendingNavigation();
    } catch (error) {
      logger.w('[FCM] Failed to capture cold-start notification: $error');
    }
  }

  static void _initializeNativeTapBridge() {
    if (_nativeTapBridgeInitialized || !Platform.isIOS) return;
    _nativeTapBridgeInitialized = true;
    _nativeTapChannel.setMethodCallHandler((call) async {
      if (call.method == 'notificationTapped') {
        _handleNativeTapPayload(call.arguments);
      }
    });
    unawaited(_nativeTapChannel
        .invokeMethod<Object?>('getInitialPushTap')
        .then((payload) => _handleNativeTapPayload(payload, coldStart: true))
        .catchError((Object error) {
      logger.w('[FCM] Native initial notification lookup failed: $error');
    }));
  }

  static void _handleNativeTapPayload(Object? arguments,
      {bool coldStart = false}) {
    if (arguments is! Map || arguments.isEmpty) return;
    final data = <String, dynamic>{
      for (final entry in arguments.entries)
        entry.key.toString(): entry.value?.toString(),
    };
    _pendingAlertPayload = Map.of(data);
    final path = notificationDeepLinkPath(data);
    logger.i('[FCM] Native iOS notification tap → $path data=$data');
    if (!_navigationReady || _router == null) {
      _pendingNavigationPath = path;
      return;
    }
    _navigateWithRouter(path, coldStart: coldStart);
  }

  /// Routes a platform notification tap through the same path used by FCM.
  /// A launch replaces startup navigation; a resumed app retains its page.
  static void handleNotificationTap(Map<String, dynamic> data,
      {bool coldStart = false}) {
    _pendingAlertPayload = Map.of(data);
    final path = notificationDeepLinkPath(data);
    if (!_navigationReady || _router == null) {
      _pendingNavigationPath = path;
      return;
    }
    _navigateWithRouter(path, coldStart: coldStart);
  }

  /// Initialises FCM for [userId].
  ///
  /// * Requests notification permissions (required on iOS / Android 13+).
  /// * Registers the FCM token with the backend.
  /// * Wires up foreground and background notification handlers.
  /// * When a notification is tapped the app navigates to `/notifications`.
  ///
  /// Safe to call multiple times; subsequent calls are no-ops for the
  /// permission / channel setup that has already been performed.
  static Future<void> initialize({
    required String userId,
    required String databaseUserId,
    required GlobalKey<NavigatorState> navigatorKey,
  }) {
    // Local inbox delivery uses the same account/navigation state as FCM.
    // Emulator mode skips only remote transport setup.
    _navigatorKey = navigatorKey;
    _currentUserId = databaseUserId;
    _navigationReady = true;
    _flushPendingNavigation();
    if (FirebaseEnvironment.useEmulators) return Future<void>.value();
    if (_initializedUserId == userId && _initializationFuture != null) {
      logger.d('[FCM] Push service already initialized for userId=$userId');
      return _initializationFuture!;
    }

    _initializedUserId = userId;
    final future = _initialize(
        userId: userId,
        databaseUserId: databaseUserId,
        navigatorKey: navigatorKey);
    _initializationFuture = future;
    return future;
  }

  static Future<void> _initialize({
    required String userId,
    required String databaseUserId,
    required GlobalKey<NavigatorState> navigatorKey,
  }) async {
    _navigatorKey = navigatorKey;
    _currentUserId = databaseUserId;
    _navigationReady = true;
    _flushPendingNavigation();
    logger.i(
        '[FCM] Initializing push service (platform=${Platform.operatingSystem}, userId=$userId)');

    // Ensure old listeners do not duplicate local notifications across re-logins.
    await _tokenRefreshSubscription?.cancel();
    await _onMessageSubscription?.cancel();
    _ensureRemoteTapListener();

    // Authentication must not interrupt signup with a permission prompt.
    final settings = await _messaging.getNotificationSettings();

    logger.i(
      '[FCM] Permission status: auth=${settings.authorizationStatus}, '
      'alert=${settings.alert}, badge=${settings.badge}, sound=${settings.sound}, '
      'announcement=${settings.announcement}, carPlay=${settings.carPlay}, '
      'criticalAlert=${settings.criticalAlert}, lockScreen=${settings.lockScreen}, '
      'notificationCenter=${settings.notificationCenter}',
    );

    final canPresentNotifications =
        settings.authorizationStatus == AuthorizationStatus.authorized ||
            settings.authorizationStatus == AuthorizationStatus.provisional;

    // A device may still need an FCM token when alert permission is denied:
    // the user can re-enable notifications later, and the app can receive
    // data-only messages. Do not make token registration depend on the
    // permission prompt's result.
    if (!canPresentNotifications) {
      logger.w(
          '[FCM] Notification permission denied – registering token without foreground presentation');
    } else {
      // Initialise flutter_local_notifications so we can display a heads-up
      // banner when a message arrives while the app is in the foreground.
      await _initLocalNotifications(navigatorKey);
    }

    // Ensure Firebase Messaging auto-init is enabled so token generation
    // starts even if the user has denied notification alerts.
    await _messaging.setAutoInitEnabled(true);
    logger.d('[FCM] Auto-init enabled');

    // Present foreground alerts ourselves so Watch Plans get one in-app
    // banner. Background system notification behavior is unchanged.
    if (Platform.isIOS && canPresentNotifications) {
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
        alert: false,
        badge: true,
        sound: false,
      );
      logger.d(
          '[FCM] Foreground alerts presented by the app; background alerts unchanged');
    }

    // Re-register whenever the token is rotated by Firebase.
    _tokenRefreshSubscription = _messaging.onTokenRefresh.listen((token) {
      logger.d(
          '[FCM] Token refreshed: ${_redactToken(token)} – updating backend for userId=$userId');
      _saveToken(userId, token);
    });

    // Token registration can wait for APNs retries on iOS. Do not let that
    // delay installing tap listeners or consuming the launch notification.
    unawaited(_registerToken(userId));

    // Foreground messages use app banners for actionable updates only.
    // Only show if we still have a logged-in user (guards against post-logout delivery).
    // Keep in-app updates working when OS alert permission is disabled.
    _onMessageSubscription =
        FirebaseMessaging.onMessage.listen(handleForegroundMessage);

    // Terminated-state notification taps are captured once during main()
    // before auth redirects begin. Do not call getInitialMessage here too:
    // Firebase exposes it as a one-time launch value.
  }

  /// Fallback for foreground inbox events when remote push is unavailable.
  static void observeInbox(String userId, List<FlixieNotification> items,
      {bool announce = true}) {
    // Startup prefetch may finish before the post-frame Firebase setup.
    // A quiet baseline is safe to record independently of that transport.
    if (!announce) {
      _inboxTracker.observe(userId, items, announce: false);
      return;
    }
    if (_currentUserId != userId) return;
    for (final message
        in _inboxTracker.observe(userId, items, announce: announce)) {
      handleForegroundMessage(message);
    }
  }

  /// Handles foreground delivery using the active Flixie database identity.
  /// Also usable by transport integration tests without sending a real push.
  static void handleForegroundMessage(RemoteMessage message) {
    logger.d('[FCM] Foreground message: ${message.notification?.title}');
    logger.d('[FCM] Foreground payload: data=${message.data}');
    final context = _navigatorKey?.currentContext;
    final currentUri = context == null || !context.mounted
        ? null
        : currentRouterUri(GoRouter.of(context));
    dispatchForegroundNotification(message,
        currentUserId: _currentUserId,
        currentUri: currentUri,
        refreshWatchPlans: () => TabRefreshController.watchPlans.value++,
        refreshSocial: TabRefreshController.requestSocialRefresh,
        showBanner: (notice) {
          _watchPlanNotices.show(_navigatorKey?.currentState?.overlay, notice,
              onOpen: () {
            final context = _navigatorKey?.currentContext;
            if (!_navigationReady || context == null || !context.mounted) {
              return;
            }
            final router = GoRouter.of(context);
            if (currentRouterUri(router).toString() == notice.path) {
              return;
            }
            // Foreground banners continue the user's current session. Keep the
            // existing page and its state underneath so Back returns there.
            unawaited(router.push<void>(notice.path));
          });
        });
    // Quiet categories stay in their existing inbox/chat. Never fall back
    // to a system alert while the user is already in the app.
  }

  /// Removes the stored FCM token from the backend and deregisters the device
  /// from FCM so no further messages are delivered after sign-out.
  static Future<void> removeToken(String userId,
      {bool removeFromBackend = true}) async {
    _watchPlanNotices.reset();
    _currentUserId = null;
    _pendingAlertPayload = null;
    _inboxTracker.reset();
    _navigationReady = false;
    _openingNotificationPath = null;
    _initializedUserId = null;
    _initializationFuture = null;
    await _tokenRefreshSubscription?.cancel();
    await _onMessageSubscription?.cancel();
    await _onMessageOpenedSubscription?.cancel();
    _tokenRefreshSubscription = null;
    _onMessageSubscription = null;
    _onMessageOpenedSubscription = null;
    if (FirebaseEnvironment.useEmulators) return;
    try {
      final token = removeFromBackend
          ? await _messaging.getToken().timeout(const Duration(seconds: 3))
          : null;
      if (token != null && removeFromBackend) {
        await UserService.removeFcmToken(userId, token)
            .timeout(const Duration(seconds: 5));
        logger.i('[FCM] This device token removed from backend');
      }
    } catch (e) {
      logger.w('[FCM] Failed to remove FCM token from backend: $e');
    }
    try {
      await _messaging.deleteToken().timeout(const Duration(seconds: 3));
      logger.i('[FCM] FCM token deleted from Firebase - device unsubscribed');
    } catch (e) {
      logger.w('[FCM] Failed to delete FCM token from Firebase: $e');
    }
  }

  static Future<bool> needsPermissionChoice(
      {bool includeDenied = false}) async {
    try {
      final status =
          (await _messaging.getNotificationSettings()).authorizationStatus;
      return status == AuthorizationStatus.notDetermined ||
          (includeDenied && status == AuthorizationStatus.denied);
    } catch (_) {
      return false;
    }
  }

  /// Called only from an explicit Enable notifications button.
  static Future<bool> enableNotifications() async {
    final settings = await _messaging.requestPermission(
        alert: true, badge: true, sound: true);
    final allowed =
        settings.authorizationStatus == AuthorizationStatus.authorized ||
            settings.authorizationStatus == AuthorizationStatus.provisional;
    if (allowed && _navigatorKey != null) {
      await _initLocalNotifications(_navigatorKey!);
      await _messaging.setForegroundNotificationPresentationOptions(
          alert: false, badge: true, sound: false);
      TabRefreshController.watchPlans.value++;
    }
    return allowed;
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  static String? _localTapPath(String? payload) {
    if (payload == null || payload.startsWith('/')) return payload;
    try {
      final value = jsonDecode(payload);
      if (value is Map && value['path'] is String && value['data'] is Map) {
        _pendingAlertPayload = Map<String, dynamic>.from(value['data'] as Map);
        return value['path'] as String;
      }
    } catch (_) {}
    return null;
  }

  static Future<void> _initLocalNotifications(
      GlobalKey<NavigatorState> navigatorKey) async {
    const androidSettings = AndroidInitializationSettings('ic_stat_flixie');
    const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false);

    await _localNotifications.initialize(
      const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
      onDidReceiveNotificationResponse: (response) {
        final path = _localTapPath(response.payload);
        if (path != null && path.isNotEmpty) {
          _navigateToPath(path, navigatorKey);
        } else {
          _navigateToNotifications(navigatorKey);
        }
      },
    );
    _localNotificationsReady = true;

    // Firebase's getInitialMessage only covers notifications opened by FCM.
    // Data-only messages are displayed through flutter_local_notifications,
    // so recover that plugin's payload when its tap launched the app.
    final launchDetails =
        await _localNotifications.getNotificationAppLaunchDetails();
    final launchPayload =
        _localTapPath(launchDetails?.notificationResponse?.payload);
    if (launchDetails?.didNotificationLaunchApp == true &&
        launchPayload != null &&
        launchPayload.isNotEmpty) {
      logger.d('[FCM] App launched from local notification → $launchPayload');
      _navigateToPath(launchPayload, navigatorKey, coldStart: true);
    }

    // Create (or update) the Android notification channel.
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_androidChannel);
  }

  static Future<void> _registerToken(String userId) async {
    try {
      String? apnsToken;

      // On iOS the APNs token must exist before Firebase can reliably return
      // the corresponding FCM token.
      if (Platform.isIOS) {
        for (var i = 0; i < 8; i++) {
          apnsToken = await _messaging.getAPNSToken();
          if (apnsToken != null) break;
          await Future<void>.delayed(const Duration(seconds: 2));
          logger.d('[FCM] Waiting for APNs token... attempt ${i + 1}/8');
        }

        logger.i(
          apnsToken == null
              ? '[FCM] APNs token is null after retries; iOS push delivery will fail until APNs registration succeeds'
              : '[FCM] APNs token: ${_redactToken(apnsToken)}',
        );
      }

      // Keep the stable token Firebase has assigned to this installation.
      // Deleting it during normal startup can invalidate the token already
      // stored by the backend, especially when authentication initializes
      // more than once. The backend safely moves a token between users, and
      // sign-out explicitly deletes it when that is actually required.
      final token = await _messaging.getToken();
      if (token != null) {
        logger.i('[FCM] FCM token: ${_redactToken(token)}');
        await _saveToken(userId, token);
      } else {
        logger.w('[FCM] FCM token returned null');
      }
    } catch (e) {
      logger.w('[FCM] Failed to obtain/register FCM token: $e');
    }
  }

  static Future<void> _saveToken(String userId, String token) async {
    try {
      await UserService.saveFcmToken(userId, token);
      logger.i(
          '[FCM] Token saved to backend for userId=$userId token=${_redactToken(token)}');
    } catch (e) {
      logger.w(
          '[FCM] Failed to save FCM token to backend for userId=$userId token=${_redactToken(token)} error=$e');
    }
  }

  static Future<void> showBackgroundDataNotification(
      RemoteMessage message) async {
    // Older queued data-only replies must also respect the inbox-only policy.
    if ((message.data['type'] ?? message.data['notificationType'])
            ?.toString()
            .toUpperCase() ==
        'COMMUNITY_REPLY') {
      return;
    }
    const androidSettings = AndroidInitializationSettings('ic_stat_flixie');
    const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false);
    await _localNotifications.initialize(
      const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_androidChannel);
    await _showLocalNotification(message);
  }

  static Future<void> _showLocalNotification(RemoteMessage message) async {
    final notification = message.notification;
    final type = (message.data['type']?.toString() ?? '').toUpperCase();
    final isWatchRequest = type == 'MOVIE_WATCH_REQUEST' ||
        type == 'SHOW_WATCH_REQUEST' ||
        type == 'GROUP_REQUEST' ||
        type == 'WATCH_REQUEST';
    final title = notification?.title ??
        message.data['title']?.toString() ??
        (isWatchRequest ? 'New Watch Plan' : null);
    final body = notification?.body ??
        message.data['body']?.toString() ??
        message.data['message']?.toString() ??
        (isWatchRequest ? 'Someone invited you to watch something.' : null);
    if (title == null && body == null) {
      logger.d('[FCM] Data-only message has no displayable content');
      return;
    }

    await _localNotifications.show(
      message.messageId?.hashCode ?? message.hashCode,
      title ?? 'Flixie',
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _androidChannel.id,
          _androidChannel.name,
          channelDescription: _androidChannel.description,
          icon: 'ic_stat_flixie',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(
            presentAlert: true, presentBanner: true, presentSound: true),
      ),
      // Attach the raw data so the local notification tap can also deep-link.
      payload: jsonEncode({
        'path': notificationDeepLinkPath(message.data),
        'data': {...message.data, '_transportMessageId': message.messageId}
      }),
    );
  }

  static void _ensureRemoteTapListener() {
    if (_onMessageOpenedSubscription != null) return;
    _onMessageOpenedSubscription =
        FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _pendingAlertPayload = {
        ...message.data,
        '_transportMessageId': message.messageId
      };
      final path = notificationDeepLinkPath(message.data);
      logger.i('[FCM] Notification tapped → $path data=${message.data}');
      if (!_navigationReady || _router == null) {
        _pendingNavigationPath = path;
        logger
            .d('[FCM] Holding notification tap until app navigation is ready');
        return;
      }
      handleNotificationTap(message.data);
    });
  }

  static String _redactToken(String? token) {
    if (token == null || token.isEmpty) return '<null>';
    if (token.length <= 12) return token;
    return '${token.substring(0, 6)}...${token.substring(token.length - 6)}';
  }

  static void _navigateToNotifications(GlobalKey<NavigatorState> navigatorKey) {
    _navigateToPath('/notifications', navigatorKey);
  }

  static void _navigateToPath(
    String path,
    GlobalKey<NavigatorState> navigatorKey, {
    int attempt = 0,
    bool coldStart = false,
  }) {
    final now = DateTime.now();
    if (attempt == 0 &&
        _lastNavigatedPath == path &&
        _lastNavigatedAt != null &&
        now.difference(_lastNavigatedAt!) < _duplicateNavigationWindow) {
      logger.d('[FCM] Ignoring duplicate deep-link tap: $path');
      return;
    }

    if (!_navigationReady) {
      _pendingNavigationPath = path;
      logger.d('[FCM] Holding deep-link until authentication is ready: $path');
      return;
    }

    if (_wrongFilmCheckInRecipient(path)) return;
    if (_router != null) {
      _navigateWithRouter(path, coldStart: coldStart);
      return;
    }

    _pendingNavigationPath = path;

    final context = navigatorKey.currentContext;
    if (context == null) {
      if (attempt >= _maxNavigationAttempts) {
        logger.w('[FCM] Failed to navigate to $path (context unavailable)');
        return;
      }
      _pendingNavigationTimer?.cancel();
      _pendingNavigationTimer = Timer(_navigationRetryDelay, () {
        _navigateToPath(path, navigatorKey,
            attempt: attempt + 1, coldStart: coldStart);
      });
      return;
    }

    _pendingNavigationTimer?.cancel();
    _pendingNavigationTimer = null;
    _lastNavigatedPath = path;
    _lastNavigatedAt = now;
    final router = GoRouter.of(context);
    if (coldStart) {
      router.go(path);
    } else {
      unawaited(router.push<void>(path));
    }
  }

  static bool _isFilmCheckIn(String path) {
    final uri = Uri.tryParse(path);
    return uri != null && (uri.path == '/profile/diary' || uri.path == '/watchlist') &&
        uri.queryParameters['checkIn'] == 'log';
  }

  static bool _wrongFilmCheckInRecipient(String path) => _isFilmCheckIn(path) &&
      (_currentUserId == null ||
          _pendingAlertPayload?['type'] != 'RETURN_PROMPT' ||
          _pendingAlertPayload?['recipientId'] != _currentUserId);

  static void _navigateWithRouter(String path, {bool coldStart = false}) {
    try {
      if (_wrongFilmCheckInRecipient(path)) return;
      final payload = _pendingAlertPayload;
      _pendingAlertPayload = null;
      final filmCheckIn = _isFilmCheckIn(path);
      if (filmCheckIn && (_openingNotificationPath == path || currentRouterUri(_router!).toString() == path)) return;
      if (payload != null && payload['recipientId'] == _currentUserId) {
        unawaited(_analytics?.availabilityAlertOpened(payload) ??
            Future<void>.value());
      }
      // A platform tap opens content rather than leaving an unfinished modal
      // above it, including when the underlying destination is already open.
      _navigatorKey?.currentState?.popUntil((route) => route is! PopupRoute);
      if (_openingNotificationPath == path ||
          currentRouterUri(_router!).toString() == path) {
        return;
      }
      _openingNotificationPath = path;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_openingNotificationPath == path) _openingNotificationPath = null;
      });
      _pendingNavigationTimer?.cancel();
      _pendingNavigationTimer = null;
      _lastNavigatedPath = path;
      _lastNavigatedAt = DateTime.now();
      logger.i('[FCM] Navigating with GoRouter → $path');
      if (currentRouterUri(_router!).toString() == path) return;
      if (coldStart) {
        _router!.go(path);
      } else {
        unawaited(_router!.push<void>(path));
      }
      if (filmCheckIn) {
        unawaited(_analytics?.logEvent('film_check_in_opened',
            {'variant': path.startsWith('/watchlist') ? 'watchlist' : 'diary'}) ?? Future<void>.value());
      }
    } catch (error) {
      logger.w('[FCM] Router not ready for $path: $error');
      _pendingNavigationPath = path;
    }
  }

  static void _flushPendingNavigation() {
    final path = _pendingNavigationPath;
    if (!_navigationReady || _router == null || path == null) return;
    final payload = _pendingAlertPayload;
    _pendingNavigationPath = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isFilmCheckIn(path) && (!_navigationReady || !identical(payload, _pendingAlertPayload))) return;
      _navigateWithRouter(path, coldStart: true);
    });
  }
}
