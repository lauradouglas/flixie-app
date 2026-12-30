import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import 'package:flixie_app/features/saved_for_us/presentation/controllers/saved_for_us_controller.dart';
import 'package:flixie_app/features/close_friends/presentation/controllers/close_friends_controller.dart';
import 'package:flixie_app/features/offline_library/presentation/controllers/offline_library_controller.dart';
import 'package:flixie_app/core/widgets/startup_wordmark.dart';
import 'package:flixie_app/core/widgets/startup_projection.dart';
import 'package:flixie_app/features/return_reminders/data/return_reminder_service.dart';
import 'package:flixie_app/l10n/localization.dart';
import 'package:flixie_app/core/analytics/campaign_attribution_store.dart';
import 'package:flixie_app/core/analytics/first_open_analytics_store.dart';
import 'package:flixie_app/features/pip/presentation/controllers/pip_collection_controller.dart';
import 'package:flixie_app/core/auth/firebase_environment.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flixie_app/core/app_icon/app_icon_service.dart';
import 'package:flixie_app/features/library_import/data/library_import_session.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flixie_app/core/navigation/tab_refresh_controller.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/appearance_controller.dart';
import 'package:flixie_app/features/social/data/chat_unread_controller.dart';
import 'dart:async';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'features/home/data/continue_watching_store.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:flixie_app/app/router/router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/auth/auth_service.dart';
import 'package:flixie_app/core/auth/firebase_options.dart';
import 'package:flixie_app/core/auth/push_notification_service.dart';
import 'package:flixie_app/core/auth/referral_attribution_store.dart';
import 'package:flixie_app/core/analytics/analytics_backend.dart';
import 'package:flixie_app/core/analytics/posthog_analytics_backend.dart';
import 'package:flixie_app/core/analytics/analytics_consent_prompt.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/analytics/shared_preferences_analytics_consent_store.dart';
import 'package:flixie_app/core/storage/movie_cache_service.dart';
import 'package:flixie_app/core/utils/app_icon_badge_service.dart';
import 'package:flixie_app/core/utils/app_logger.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/social/data/watch_request_cache.dart';
import 'package:flixie_app/features/guest/data/first_open_store.dart';
import 'package:flixie_app/features/whats_new/data/whats_new_store.dart';

final _importMessenger = GlobalKey<ScaffoldMessengerState>();

bool _hasFirebaseDartDefines(FirebaseOptions options) {
  return options.apiKey.isNotEmpty &&
      options.appId.isNotEmpty &&
      options.messagingSenderId.isNotEmpty &&
      options.projectId.isNotEmpty;
}

Future<void> _activateFirebaseAppCheck() async {
  try {
    await FirebaseAppCheck.instance.activate(
      androidProvider:
          kReleaseMode ? AndroidProvider.playIntegrity : AndroidProvider.debug,
      appleProvider: kReleaseMode
          ? AppleProvider.appAttestWithDeviceCheckFallback
          : AppleProvider.debug,
    );
    logger.i(
      'Firebase App Check activated with '
      '${kReleaseMode ? 'production' : 'debug'} providers',
    );
  } catch (error) {
    // App Check should protect Firebase resources without preventing the app
    // from starting if a provider is temporarily unavailable.
    logger.e('Firebase App Check activation error: $error');
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final firstOpenAnalytics = FirstOpenAnalyticsStore(
    enabled: kReleaseMode &&
        !kIsWeb &&
        !FirebaseEnvironment.useEmulators &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.android),
  );
  await firstOpenAnalytics.prepareLaunch();
  ApiClient.initializeTransport();

  FirebaseEnvironment.validate(
      local: FirebaseEnvironment.useEmulators,
      release: kReleaseMode,
      apiUrl: ApiClient.baseUrl,
      emulatorHost: FirebaseEnvironment.host);
  if (FirebaseEnvironment.useEmulators) {
    await FirebaseEnvironment.initializeLocal();
    // Native platform config may still create its default app; disable telemetry.
    if (Firebase.apps.any((app) => app.name == defaultFirebaseAppName)) {
      await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(false);
    }
  } else {
    try {
      // Initialize Firebase only if not already initialized
      if (Firebase.apps.isEmpty) {
        logger.i('Initializing Firebase');
        final options = DefaultFirebaseOptions.currentPlatform;
        if (_hasFirebaseDartDefines(options)) {
          await Firebase.initializeApp(
            options: options,
          );
        } else {
          logger.w(
            'Firebase dart-defines missing; using native Firebase config fallback (GoogleService-Info.plist/google-services.json)',
          );
          await Firebase.initializeApp();
        }
        logger.i('Firebase initialized successfully');
      } else {
        logger.d('Firebase already initialized, skipping');
      }
    } catch (e) {
      // Only log non-duplicate app errors
      if (!e.toString().contains('duplicate-app')) {
        logger.e('Firebase initialization error: $e');
      }
    }

    if (Firebase.apps.isNotEmpty) {
      await _activateFirebaseAppCheck();
    }
  }

  // Register FCM background message handler (must be called before runApp).
  if (!FirebaseEnvironment.useEmulators) {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }
  // Capture a notification that launched the terminated app before auth and
  // splash redirects can consume its intended destination.
  unawaited(PushNotificationService.captureInitialNotification());

  // Clear stale movie cache from previous days
  MovieCacheService().clearStaleCache();

  final analyticsController = AnalyticsController(
    backend: CompositeAnalyticsBackend([
      if (!FirebaseEnvironment.useEmulators) FirebaseAnalyticsBackend(),
      if (!FirebaseEnvironment.useEmulators) PostHogAnalyticsBackend(),
    ]),
    consentStore: SharedPreferencesAnalyticsConsentStore(),
    campaignStore: CampaignAttributionStore(),
    firstOpenStore: firstOpenAnalytics,
  );
  await analyticsController.initialize();

  // Screens stay portrait; the trailer route temporarily requests landscape.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Explicitly enable edge-to-edge on older Android versions as well.
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  // Safe-area widgets keep controls clear while backgrounds fill the window.
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final preferences = await SharedPreferences.getInstance();
  final appearance = AppearanceController(preferences);
  final whatsNew = WhatsNewStore(preferences,
      existingInstall: preferences.get(FirstOpenStore.welcomeSeenKey) == true);
  await warmStartupWordmarks().catchError((Object error) {
    logger.w('Could not prepare startup branding: $error');
  });

  runApp(
    MultiProvider(
      providers: [
        Provider<WhatsNewStore>.value(value: whatsNew),
        ChangeNotifierProvider<AppearanceController>.value(value: appearance),
        ChangeNotifierProvider<AnalyticsController>.value(
          value: analyticsController,
        ),
        Provider<MovieService>(create: (_) => MovieService()),
        ChangeNotifierProvider(
          create: (context) => AuthProvider(
            AuthService(),
            context.read<MovieService>(),
          ),
        ),
        ChangeNotifierProxyProvider<AuthProvider, OfflineLibraryController>(
          lazy: false,
          create: (context) => OfflineLibraryController(
              currentIdentity: () =>
                  context.read<AuthProvider>().firebaseUser?.uid),
          update: (_, auth, controller) => controller!..sync(auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, CloseFriendsController>(
          create: (_) => CloseFriendsController(),
          update: (_, auth, controller) => controller!..sync(auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, SavedForUsController>(
          create: (_) => SavedForUsController(),
          update: (_, auth, controller) => controller!..sync(auth.dbUser?.id),
        ),
        ChangeNotifierProxyProvider<AuthProvider, WatchSoonController>(
          lazy: false,
          create: (_) => WatchSoonController(),
          update: (_, auth, controller) => controller!
            ..syncUser(
                auth.dbUser?.id, auth.revisionFor(ActivityArea.watchlist),
                savedFilmIds: auth.dbUser?.hasLibrarySnapshot == true
                    ? auth.dbUser!.movieWatchlist
                        ?.where((item) => item.removed != true)
                        .map((item) => item.movieId)
                        .toSet()
                    : null),
        ),
        ProxyProvider<AuthProvider, ContinueWatchingStore>(
          lazy: false,
          update: (_, auth, __) => ContinueWatchingStore.shared
            ..syncOwner(auth.dbUser?.id,
                activity: auth.revisionFor(ActivityArea.showProgress)),
        ),
        ChangeNotifierProxyProvider<AuthProvider, PipCollectionController>(
          lazy: false,
          create: (_) => PipCollectionController(),
          update: (_, auth, controller) =>
              controller!..syncUser(auth.dbUser?.id, auth.activityVersion),
        ),
        ChangeNotifierProxyProvider<AuthProvider, LibraryImportSession>(
          lazy: false,
          create: (context) => LibraryImportSession(
            onNotice: (message, kind, changed) {
              _importMessenger.currentState?.showFlixieToast(FlixieToast(
                content: Text(message),
                type: switch (kind) {
                  LibraryImportNoticeKind.success => FlixieToastType.success,
                  LibraryImportNoticeKind.info => FlixieToastType.info,
                  LibraryImportNoticeKind.error => FlixieToastType.error,
                },
              ));
              if (changed) {
                TabRefreshController.watchlist.value++;
                TabRefreshController.requestHomeRefresh();
                unawaited(context
                    .read<AuthProvider>()
                    .refreshUserData()
                    .catchError((Object error) {
                  logger.w('Could not refresh the library after import.');
                }));
              }
            },
          ),
          update: (_, auth, session) => session!..syncUser(auth.dbUser?.id),
        ),
        ChangeNotifierProxyProvider<AuthProvider, MovieRatingPrivacy>(
          create: (_) => MovieRatingPrivacy.instance,
          update: (_, auth, privacy) => (privacy ?? MovieRatingPrivacy.instance)
            ..syncUser(auth.dbUser?.id),
        ),
        ChangeNotifierProxyProvider<AuthProvider, ChatUnreadController>(
          create: (_) => ChatUnreadController(),
          update: (_, auth, controller) =>
              (controller ?? ChatUnreadController())..syncUser(auth.dbUser?.id),
        ),
        ChangeNotifierProxyProvider<AuthProvider, WatchRequestCache>(
          lazy: false,
          create: (_) => WatchRequestCache(),
          update: (_, auth, cache) {
            final requestCache = cache ?? WatchRequestCache();
            requestCache.syncUser(auth.dbUser?.id, deferWarm: true);
            return requestCache;
          },
        ),
      ],
      child: const FlixieApp(),
    ),
  );
}

class FlixieApp extends StatefulWidget {
  const FlixieApp({super.key});

  @override
  State<FlixieApp> createState() => _FlixieAppState();
}

class _FlixieAppState extends State<FlixieApp> with WidgetsBindingObserver {
  final _returnPresence = ReturnReminderPresence();
  late final GoRouter _router;
  late final AuthProvider _iconAuth;
  void _syncAppIcon() {
    if (_iconAuth.status == AuthStatus.unknown) return;
    context
        .read<AnalyticsController>()
        .bindAvailabilityAccount(_iconAuth.dbUser?.id);
    AppIconService.instance.updateUser(_iconAuth.dbUser);
    _returnPresence.bind(_iconAuth.dbUser?.id);
  }

  final ReferralAttributionStore _referralStore =
      SharedPreferencesReferralAttributionStore();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Create router once - it will refresh via authStatusListenable, not by rebuilding this widget
    final authProvider = context.read<AuthProvider>();
    _iconAuth = authProvider;
    _iconAuth.addListener(_syncAppIcon);
    _syncAppIcon();
    _router = buildRouter(
      authProvider,
      context.read<AnalyticsController>(),
      _referralStore,
    );
    PushNotificationService.attachRouter(_router,
        analytics: context.read<AnalyticsController>());
    // Give the navigator key to AuthProvider so push notifications can navigate.
    authProvider.setNavigatorKey(rootNavigatorKey);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncAppIcon();
      _returnPresence.resumed();
      final unread = context.read<AuthProvider>().unreadNotificationCount;
      AppIconBadgeService.setCount(unread);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _returnPresence.dispose();
    _iconAuth.removeListener(_syncAppIcon);
    PushNotificationService.detachRouter(_router);
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mode = context.watch<AppearanceController>().mode;
    return MaterialApp.router(
      title: 'Flixie',
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      localeListResolutionCallback: resolveEnglishLocale,
      scaffoldMessengerKey: _importMessenger,
      debugShowCheckedModeBanner: false,
      color: FlixieColors.background,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: mode,
      routerConfig: _router,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: (Theme.of(context).brightness == Brightness.dark
                  ? SystemUiOverlayStyle.light
                  : SystemUiOverlayStyle.dark)
              .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: context.colors.tabBarBackground,
          ),
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () {
              final focus = FocusManager.instance.primaryFocus;
              focus?.unfocus();
            },
            child: Selector<AuthProvider, bool>(
              selector: (_, auth) => auth.recoveryError != null,
              builder: (_, recovery, __) => StartupProjectionGate(
                router: _router,
                interrupt: recovery,
                child: RoutedAnalyticsConsentPrompt(
                  router: _router,
                  child: ColoredBox(
                    color: context.colors.background,
                    child: FirebaseEnvironment.useEmulators
                        ? Banner(
                            message: 'LOCAL',
                            location: BannerLocation.topEnd,
                            child: child ?? const SizedBox.shrink())
                        : child ?? const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          )),
    );
  }
}
