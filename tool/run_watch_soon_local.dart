// Debug-only full app preview using the fictional localhost database/emulator user.
// scripts/run-local.sh -t tool/run_watch_soon_local.dart -d <screenshot-simulator>
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/main.dart' as app;
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/firebase_environment.dart';
import 'package:flixie_app/app/router/router.dart';

Future<void> main() async {
  if (!kDebugMode || !FirebaseEnvironment.useEmulators ||
      !{'localhost', '127.0.0.1'}.contains(Uri.parse(ApiClient.baseUrl).host)) {
    throw StateError('This target requires localhost and Firebase emulators.');
  }
  await app.main();
  await FirebaseEnvironment.auth.signInWithEmailAndPassword(
    email: 'dev_watch_soon@example.invalid', password: 'FlixieLocal1!');
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 8775);
  await for (final request in server) {
    if (request.uri.path == '/decline') {
      Element? button;
      void find(Element element) {
        if (element.widget case Text(data: 'Decline')) button = element;
        element.visitChildren(find);
      }
      WidgetsBinding.instance.rootElement?.visitChildren(find);
      VoidCallback? action;
      button?.visitAncestorElements((element) {
        if (element.widget case ButtonStyleButton(onPressed: final callback)) action = callback;
        return action == null;
      });
      action?.call();
      request.response.write(action == null ? 'No prompt' : 'Declined optional analytics in fictional local preview.');
      await request.response.close();
      continue;
    }
    final route = switch (request.uri.path) {
      '/home' => '/', '/watchlist' => '/watchlist', '/updates' => '/watchlist', _ => null,
    };
    final context = rootNavigatorKey.currentContext;
    if (route == null || context == null || !context.mounted) {
      request.response.statusCode = 404;
    } else {
      GoRouter.of(context).go(route);
      await WidgetsBinding.instance.endOfFrame;
      final label = request.uri.path == '/updates' ? 'From your saved films' : route == '/' ? 'You wanted to watch' : 'Watch soon';
      final deadline = DateTime.now().add(const Duration(seconds: 35));
      Element? target;
      while (target == null && DateTime.now().isBefore(deadline)) {
        void visit(Element element) {
          if (element.widget case Offstage(offstage: true)) return;
          if (element.widget case Text(data: final text) when text == label) target ??= element;
          element.visitChildren(visit);
        }
        final root = WidgetsBinding.instance.rootElement;
        if (root != null) visit(root);
        if (target == null) await Future<void>.delayed(const Duration(milliseconds: 150));
      }
      if (target != null && target!.mounted) {
        await Scrollable.ensureVisible(target!, alignment: .12);
        await Future<void>.delayed(const Duration(milliseconds: 900));
      }
      request.response.write('Opened $route in the normal local app.');
    }
    await request.response.close();
  }
}
