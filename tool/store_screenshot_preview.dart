// Native store-artwork preview. Reuses the production screens and isolated
// screenshot fixtures without attaching Flutter's live-test frame scheduler.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/gestures.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/core/api/api_client.dart';
import '../patrol_test/support/store_screenshot_fixture.dart';

const _scenes = {
  '01-home': ('/pick-for-us', 'Tonight’s pick'),
  '02-diary': ('/profile/diary', 'Dear film diary,'),
  '03-watchlist': ('/watchlist', 'Interstellar'),
  '04-watch-plan': ('/plans/store-movie-night', 'Alien'),
  '05-community': ('/community/spaces/18', 'The shows that stay with you'),
  '06-interstellar': ('/movies/157336', 'Interstellar'),
  '07-the-newsroom': ('/shows/15621', 'The Newsroom'),
  '08-rating': ('/movies/157336', 'Interstellar'),
};

final _errors = <String>[];
void _walk(Element element, void Function(Element) visit) {
  if (element.widget case Offstage(offstage: true)) return;
  visit(element);
  element.visitChildren((child) => _walk(child, visit));
}

List<Element> _currentElements() {
  final result = <Element>[];
  final root = WidgetsBinding.instance.rootElement;
  if (root != null) {
    _walk(root, (element) {
      result.add(element);
    });
  }
  return result;
}

String? _text(Element element) => switch (element.widget) {
      Text(:final data, :final textSpan) => data ?? textSpan?.toPlainText(),
      RichText(:final text) => text.toPlainText(),
      _ => null,
    };

bool _visibleBox(RenderBox box) {
  if (!box.attached || !box.hasSize || box.size.isEmpty) return false;
  final offset = box.localToGlobal(box.size.center(Offset.zero));
  if (!offset.dx.isFinite || !offset.dy.isFinite) return false;
  final result = HitTestResult();
  WidgetsBinding.instance.hitTestInView(result, offset,
      WidgetsBinding.instance.platformDispatcher.views.first.viewId);
  return result.path.any((entry) => identical(entry.target, box));
}

Future<Element> _waitText(String label, {bool exact = false}) async {
  final deadline = DateTime.now().add(const Duration(seconds: 45));
  while (DateTime.now().isBefore(deadline)) {
    for (final element in _currentElements()) {
      final value = _text(element);
      if (value != null && (exact ? value == label : value.contains(label))) {
        final object = element.findRenderObject();
        if (object is RenderBox && _visibleBox(object)) {
          return element;
        }
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  throw StateError('Scene did not show $label');
}

Future<void> _press(String label, {bool exact = true}) async {
  final element = await _waitText(label, exact: exact);
  VoidCallback? action;
  element.visitAncestorElements((parent) {
    action = switch (parent.widget) {
      ButtonStyleButton(:final onPressed) => onPressed,
      InkResponse(:final onTap) => onTap,
      GestureDetector(:final onTap) => onTap,
      _ => null,
    };
    return action == null;
  });
  if (action == null) throw StateError('No enabled action for $label');
  action!();
  await WidgetsBinding.instance.endOfFrame;
}

Future<void> _settleFrames() async {
  final deadline = DateTime.now().add(const Duration(seconds: 15));
  await WidgetsBinding.instance.endOfFrame;
  while (SchedulerBinding.instance.transientCallbackCount > 0 &&
      DateTime.now().isBefore(deadline)) {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await WidgetsBinding.instance.endOfFrame;
  }
  if (SchedulerBinding.instance.transientCallbackCount > 0) {
    throw StateError('Scene animations did not settle');
  }
}

List<String> _pendingNetworkArtwork() {
  final pending = <String>[];
  for (final element in _currentElements()) {
    final widget = element.widget;
    if (widget is! CachedNetworkImage) continue;
    var rendered = false;
    _walk(element, (child) {
      if (child.widget case RawImage(image: final image?)
          when image.width > 0) {
        rendered = true;
      }
    });
    if (!rendered) pending.add(widget.imageUrl);
  }
  return pending;
}

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  // Android can attach the engine before its first viewport metrics arrive.
  // Start the fixture only once it has a real display to lay out against.
  final viewportDeadline = DateTime.now().add(const Duration(seconds: 15));
  while (binding.platformDispatcher.views.isEmpty ||
      binding.platformDispatcher.views.first.physicalSize.isEmpty) {
    if (DateTime.now().isAfter(viewportDeadline)) {
      throw StateError('The screenshot device did not report a viewport');
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
  const token = String.fromEnvironment('SCREENSHOT_TOKEN');
  const region = String.fromEnvironment('SCREENSHOT_REGION', defaultValue: 'GB');
  if (token.isEmpty) throw StateError('A local capture token is required');
  // The preview is an isolated fictional account, never a signed-in app session.
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues(
      {'build_taste_v1:store-viewer:hidden': true});
  final fixture = StoreScreenshotFixture(americanEnglish: region == 'US');
  // ignore: invalid_use_of_visible_for_testing_member
  ApiClient.useClientForTesting(fixture.client);
  final auth = StoreScreenshotAuth(americanEnglish: region == 'US');
  final router = storeScreenshotRouter(americanEnglish: region == 'US');
  final previousErrorHandler = FlutterError.onError;
  FlutterError.onError = (details) {
    _errors.add(details.exceptionAsString());
    previousErrorHandler?.call(details);
  };
  if (!const ['GB', 'US'].contains(region)) {
    throw StateError('Unsupported screenshot region');
  }
  runApp(storeScreenshotApp(auth, router, locale: Locale('en', region)));
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  // The secret stays in the local launch arguments; only the port is printed.
  debugPrint('FLIXIE_SCREENSHOT_CONTROL=http://127.0.0.1:${server.port}');
  await for (final request in server) {
    if (request.method != 'POST' ||
        request.uri.path != '/scene' ||
        request.headers.value('X-Flixie-Capture-Token') != token) {
      request.response.statusCode = 403;
      await request.response.close();
      continue;
    }
    try {
      final body = jsonDecode(await utf8.decoder.bind(request).join()) as Map;
      final name = body['scene'] as String;
      final scene = _scenes[name];
      if (scene == null) throw StateError('Unknown scene');
      if (name != '01-home') {
        router.go('/');
        await _waitText('Trending now');
      }
      if (name == '01-home') {
        router.go(scene.$1);
      } else if (scene.$1 != '/') {
        unawaited(router.push<void>(scene.$1));
      }
      await _settleFrames();
      if (name == '01-home') {
        await _press('Get hooked');
        await _press('Continue');
        await _press('3 hours');
        await _press('Find my film');
      }
      var target = await _waitText(scene.$2);
      if (name == '08-rating') {
        await _press('Log watch', exact: false);
        await _waitText('Save watch');
        await _waitText('Interstellar');
        await _press('9');
        await _press('Recommend');
        target = await _waitText('Save watch');
      } else if (name == '06-interstellar') {
        await _press('Buy', exact: false);
      }
      await _settleFrames();
      if (!target.mounted) {
        throw StateError('Scene was replaced during capture');
      }
      final captureContext = router.routerDelegate.navigatorKey.currentContext!;
      if (!captureContext.mounted) {
        throw StateError('Capture navigator was disposed');
      }
      final viewHeight = captureContext
          .getInheritedWidgetOfExactType<MediaQuery>()!
          .data
          .size
          .height;
      final box = target.findRenderObject()! as RenderBox;
      final top = box.localToGlobal(Offset.zero).dy;
      if (top < 0 || top > viewHeight - 80) {
        await Scrollable.ensureVisible(target, alignment: .08);
      }
      final providers = <ImageProvider>{};
      for (final element in _currentElements()) {
        final widget = element.widget;
        if (widget is Image) providers.add(widget.image);
        if (widget is CachedNetworkImage) {
          providers.add(CachedNetworkImageProvider(widget.imageUrl));
        }
      }
      for (final provider in providers) {
        if (!captureContext.mounted) {
          throw StateError('Capture context was disposed');
        }
        Object? failure;
        await precacheImage(provider, captureContext,
                onError: (error, _) => failure = error)
            .timeout(const Duration(seconds: 45));
        if (failure != null) throw StateError('Artwork failed: $failure');
      }
      // Decoding into the cache does not mean the widget's placeholder/fade
      // has finished. Require rendered pixels, then settle the image fades.
      final artworkDeadline = DateTime.now().add(const Duration(seconds: 15));
      while (_pendingNetworkArtwork().isNotEmpty &&
          DateTime.now().isBefore(artworkDeadline)) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await WidgetsBinding.instance.endOfFrame;
      }
      if (_pendingNetworkArtwork().isNotEmpty) {
        throw StateError(
            'Artwork placeholders remain: ${_pendingNetworkArtwork()}');
      }
      await _settleFrames();
      if (_errors.isNotEmpty) throw StateError('Runtime errors: $_errors');
      if (fixture.unexpectedRequests.isNotEmpty) {
        throw StateError('Unconfigured API: ${fixture.unexpectedRequests}');
      }
      final loadingDeadline = DateTime.now().add(const Duration(seconds: 10));
      while (_currentElements()
              .any((e) => e.widget is CircularProgressIndicator) &&
          DateTime.now().isBefore(loadingDeadline)) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      for (final element in _currentElements()) {
        if (element.widget is CircularProgressIndicator) {
          throw StateError('Loading indicator remains');
        }
        final text = _text(element) ?? '';
        if (text.contains('Couldn’t load') ||
            text.contains('couldn’t load') ||
            text == 'Episode details unavailable') {
          throw StateError('Error state remains: $text');
        }
      }
      if (!captureContext.mounted) {
        throw StateError('Capture context was disposed');
      }
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode({
        'scene': name,
        'locale': Localizations.localeOf(captureContext).toLanguageTag(),
        'visibleText': _currentElements()
            .where((e) {
              final object = e.findRenderObject();
              return object is RenderBox && _visibleBox(object);
            })
            .map(_text)
            .whereType<String>()
            .toSet()
            .toList(),
        'route':
            router.routerDelegate.currentConfiguration.last.matchedLocation,
        'images': providers.length,
        'errors': _errors,
        'unexpectedRequests': fixture.unexpectedRequests
      }));
    } catch (error, stack) {
      debugPrint('$error\n$stack');
      request.response.statusCode = 500;
      request.response.write(error.toString());
    }
    await request.response.close();
  }
}
