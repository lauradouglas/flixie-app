// Full production app entry point and router, with a fictional localhost login.
// scripts/run-local.sh -t tool/run_season_ratings_full_app.dart -d <test-device>
import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/main.dart' as app;
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/auth/firebase_environment.dart';
import 'package:flixie_app/app/router/router.dart';
import 'package:flixie_app/features/movies/presentation/pages/show_detail_screen.dart';

void _walk(Element element, void Function(Element) visit) {
  if (element.widget case Offstage(offstage: true)) return;
  visit(element);
  element.visitChildren((child) => _walk(child, visit));
}

Element? _text(String label) {
  Element? result;
  final root = WidgetsBinding.instance.rootElement;
  if (root != null)
    _walk(root, (element) {
      if (element.widget case Text(data: final data) when data == label)
        result ??= element;
    });
  return result;
}

Future<bool> _press(String label) async {
  final element = _text(label);
  VoidCallback? action;
  element?.visitAncestorElements((parent) {
    action = switch (parent.widget) {
      ButtonStyleButton(:final onPressed) => onPressed,
      InkResponse(:final onTap) => onTap,
      _ => null,
    };
    return action == null;
  });
  if (action == null) return false;
  action!();
  await WidgetsBinding.instance.endOfFrame;
  return true;
}

ScrollableState? _showScroll() {
  Element? page;
  final root = WidgetsBinding.instance.rootElement;
  if (root != null)
    _walk(root, (e) {
      if (e.widget is ShowDetailScreen) page ??= e;
    });
  ScrollableState? scroll;
  if (page != null)
    _walk(page!, (e) {
      if (e is StatefulElement && e.state is ScrollableState) {
        final candidate = e.state as ScrollableState;
        if (candidate.widget.axisDirection == AxisDirection.down)
          scroll ??= candidate;
      }
    });
  return scroll;
}

Future<void> _ratings() async {
  for (var attempt = 0; attempt < 25; attempt++) {
    final tab = _text('Ratings');
    if (tab != null) {
      await Scrollable.ensureVisible(tab, alignment: .1);
      if (await _press('Ratings')) break;
    }
    final scroll = _showScroll();
    if (scroll != null && scroll.position.hasContentDimensions) {
      await scroll.position.animateTo(
          (scroll.position.pixels + 180)
              .clamp(0, scroll.position.maxScrollExtent),
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut);
    }
    await Future<void>.delayed(const Duration(milliseconds: 120));
  }
  final deadline = DateTime.now().add(const Duration(seconds: 15));
  while (DateTime.now().isBefore(deadline)) {
    final heading = _text('Season ratings');
    if (heading != null) {
      await Scrollable.ensureVisible(heading, alignment: .12);
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  throw StateError('The show Ratings tab did not appear.');
}

Future<void> main() async {
  if (!kDebugMode ||
      !FirebaseEnvironment.useEmulators ||
      !{'localhost', '127.0.0.1'}.contains(Uri.parse(ApiClient.baseUrl).host)) {
    throw StateError(
        'The full-app season preview requires localhost and Firebase emulators.');
  }
  await app.main();
  await FirebaseEnvironment.auth.signInWithEmailAndPassword(
      email: 'dev_sr_casey@example.invalid', password: 'FlixieLocal1!');
  final deadline = DateTime.now().add(const Duration(seconds: 60));
  while (DateTime.now().isBefore(deadline)) {
    final context = rootNavigatorKey.currentContext;
    if (context != null &&
        context.mounted &&
        context.read<AuthProvider>().dbUser?.id ==
            'local-season-ratings-casey') {
      await _press('Decline');
      final router = GoRouter.of(context);
      router.go('/');
      await Future<void>.delayed(const Duration(milliseconds: 500));
      unawaited(router.push<void>('/shows/15621'));
      break;
    }
    await _press('Decline');
    await Future<void>.delayed(const Duration(milliseconds: 150));
  }
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 8776);
  await for (final request in server) {
    try {
      switch (request.uri.path) {
        case '/ratings':
          await _ratings();
        case '/top':
          final scroll = _showScroll();
          if (scroll != null)
            await scroll.position.animateTo(0,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut);
        case '/decline':
          await _press('Decline');
        default:
          request.response.statusCode = 404;
      }
      request.response.write('Full app show-page preview: ${request.uri.path}');
    } catch (_) {
      request.response.statusCode = 500;
      request.response.write('The requested full-app view is not ready.');
    }
    await request.response.close();
  }
}
