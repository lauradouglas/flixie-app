// Native-only offline visual fixture. Never distribute this entrypoint.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/startup_wordmark.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_personal_section.dart';
import '../test/features/home/support/home_watchlist_fixture.dart';
import '../test/features/home/support/startup_handoff_fixture.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final fixture = StartupHandoffFixture();
  await fixture.install(artworkServer: true);
  final auth = HomeWatchlistFixtureAuth(poster: fixture.poster);
  final service = HomeWatchlistFixtureService();
  final router = GoRouter(routes: [
    GoRoute(
        path: '/',
        builder: (context, __) => Scaffold(
            backgroundColor: context.colors.background,
            appBar: AppBar(
                title: const SizedBox(
                    width: 82, height: 32, child: StartupWordmark())),
            body: SafeArea(
                child: SingleChildScrollView(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                  const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Illustrative local preview',
                          style: TextStyle(fontSize: 12))),
                  HomeSavedFilmRail(service: service),
                ])))))
  ]);
  runApp(ChangeNotifierProvider<AuthProvider>.value(
      value: auth,
      child: ValueListenableBuilder(
          valueListenable: fixture.options,
          builder: (_, options, __) => MaterialApp.router(
                debugShowCheckedModeBanner: false,
                theme: options.light ? AppTheme.lightTheme : AppTheme.darkTheme,
                themeAnimationDuration: Duration.zero,
                routerConfig: router,
                builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                        textScaler: TextScaler.linear(options.scale),
                        disableAnimations: options.reduced),
                    child: child!),
              ))));
  debugPrint('HOME_WATCH_NOW_PORT=${fixture.artworkPort}');
}
