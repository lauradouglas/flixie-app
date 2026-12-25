import 'package:flixie_app/features/flixie_picks/data/pick_collection_store.dart';
import 'package:flixie_app/features/flixie_picks/presentation/pages/pick_collection_page.dart';
import 'package:flixie_app/features/watch_plans/presentation/pages/unified_watch_plans_page.dart';
import 'package:flixie_app/features/discovery/presentation/pages/first_open_intro_screen.dart';
import 'package:flixie_app/features/discovery/models/discovery_topic.dart';
import 'package:flixie_app/features/discovery/presentation/pages/discovery_screen.dart';
import 'package:flixie_app/features/movies/presentation/widgets/search/search_mode.dart';
import 'ios_glass_navigation.dart';
import 'package:flixie_app/features/curated_lists/presentation/pages/curated_list_page.dart';
import 'package:flixie_app/features/flixie_picks/presentation/pages/flixie_picks_page.dart';
import 'package:flixie_app/features/flixie_picks/presentation/pages/flixie_pick_page.dart';
import 'package:flixie_app/features/curated_lists/presentation/pages/curated_lists_page.dart';
import 'package:flixie_app/models/watch_request.dart';
import 'package:flixie_app/features/guest/data/guest_diary_store.dart';
import 'package:flixie_app/features/guest/presentation/guest_diary_page.dart';
import 'package:flixie_app/core/reviews/app_review_idle_gate.dart';
import 'package:flixie_app/features/taste/presentation/pages/build_taste_page.dart';
import 'package:flixie_app/features/watchlist/presentation/pages/guest_watchlist_page.dart';
import 'package:flixie_app/features/authentication/presentation/pages/signup_journey_page.dart';
import 'package:flixie_app/features/authentication/models/signup_journey.dart';
import 'package:flixie_app/features/profile/presentation/pages/profile_diary_screen.dart';
import 'package:flixie_app/features/guest/presentation/pages/why_flixie_screen.dart';
import 'package:flixie_app/features/movies/presentation/pages/watch_invite_saved_screen.dart';
import 'package:flixie_app/core/auth/pending_watch_invite_store.dart';
import 'package:flixie_app/features/movies/presentation/pages/external_watch_invite_screen.dart';
import 'package:flixie_app/features/space_premiere/presentation/pages/space_premiere_screen.dart';
import 'package:flixie_app/features/pip_games/presentation/pages/pip_games_screen.dart';
import 'package:flixie_app/features/pip_pairs/presentation/pages/pip_pairs_screen.dart';
import 'route_error_screen.dart';
import 'package:flixie_app/features/popcorn_catch/presentation/pages/popcorn_catch_screen.dart';
import 'package:flixie_app/features/guest/presentation/guest_community_feed.dart';
import 'package:flixie_app/features/social/presentation/pages/private_communities_screen.dart';
import 'flixie_tablet_navigation.dart';
import 'package:flixie_app/features/collections/collection_screen.dart';
import 'package:flixie_app/features/authentication/presentation/cinema_auth_page.dart';
import 'package:flixie_app/features/guest/data/first_open_store.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/features/guest/presentation/guest_home_screen.dart';
import 'package:flixie_app/core/navigation/navigation_retap_region.dart';
import 'package:flixie_app/core/auth/setup_destination.dart';
import 'package:flixie_app/features/social/presentation/widgets/conversations_hub.dart';
import 'package:flixie_app/features/social/presentation/pages/community_discussion_screen.dart';
import 'package:flixie_app/features/social/data/community_space_service.dart';
import 'package:flixie_app/features/pick_for_us/pick_for_us_screen.dart';
import 'package:flixie_app/features/social/presentation/pages/community_space_screen.dart';
import 'package:flixie_app/core/navigation/instant_swipe_page.dart';
import 'package:flixie_app/features/social/presentation/pages/community_people_screen.dart';
import 'package:flixie_app/features/social/presentation/pages/friend_activity_screen.dart';
import 'package:flixie_app/features/social/presentation/pages/community_post_screen.dart';
import 'package:flixie_app/core/legal/terms_acceptance_screen.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/features/social/data/chat_unread_controller.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/features/taste/presentation/pages/taste_swipe_page.dart';
import 'package:flixie_app/core/widgets/library_readiness_gate.dart';
import 'package:go_router/go_router.dart';

import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/auth/referral_attribution_store.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/analytics/detail_source.dart';
import 'package:flixie_app/core/analytics/recommendation_attribution.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/home/presentation/pages/home_screen.dart';
import 'package:flixie_app/features/movies/presentation/pages/movie_detail_screen.dart';
import 'package:flixie_app/features/movies/presentation/pages/title_cast_screen.dart';
import 'package:flixie_app/features/movies/models/title_cast.dart';
import 'package:flixie_app/features/movies/presentation/pages/person_detail_screen.dart';
import 'package:flixie_app/features/movies/presentation/pages/show_detail_screen.dart';
import 'package:flixie_app/features/movies/presentation/pages/search_screen.dart';
import 'package:flixie_app/features/movies/presentation/pages/advanced_search_screen.dart';
import 'package:flixie_app/features/authentication/presentation/pages/splash_screen.dart';
import 'package:flixie_app/features/watchlist/presentation/pages/watchlist_screen.dart';
import 'package:flixie_app/features/watch_plans/presentation/pages/group_watch_plan_v2_screen.dart';
import 'package:flixie_app/features/profile/presentation/pages/profile_screen.dart';
import 'package:flixie_app/features/profile/presentation/pages/friend_profile_screen.dart';
import 'package:flixie_app/features/movies/presentation/pages/my_reviews_screen.dart';
import 'package:flixie_app/features/profile/presentation/pages/notification_screen.dart';
import 'package:flixie_app/features/settings/presentation/pages/help_support_screen.dart';
import 'package:flixie_app/features/settings/presentation/pages/settings_screen.dart';
import 'package:flixie_app/features/whats_new/presentation/pages/whats_new_screen.dart';
import 'package:flixie_app/features/whats_new/presentation/widgets/whats_new_prompt.dart';
import 'package:flixie_app/features/settings/presentation/pages/about_credits_screen.dart';
import 'package:flixie_app/features/settings/presentation/pages/invite_friend_screen.dart';
import 'package:flixie_app/features/movies/presentation/pages/stats_screen.dart';
import 'package:flixie_app/features/movies/presentation/pages/user_wrapped_screen.dart';
import 'package:flixie_app/features/movies/presentation/pages/watch_history_screen.dart';
import 'package:flixie_app/features/social/presentation/pages/watch_requests_screen.dart';
import 'package:flixie_app/features/movies/presentation/pages/movie_list_detail_screen.dart';
import 'package:flixie_app/features/movies/presentation/pages/movie_lists_screen.dart';
import 'package:flixie_app/features/social/presentation/pages/social_screen.dart';
import 'package:flixie_app/features/social/presentation/pages/friends_activity_screen.dart';
import 'package:flixie_app/features/social/presentation/pages/group_detail_screen.dart';
import 'package:flixie_app/features/social/presentation/pages/group_invitation_detail_screen.dart';
import 'package:flixie_app/features/social/presentation/pages/direct_chat_screen.dart';
import 'package:flixie_app/features/social/presentation/utils/activity_reply_payload.dart';
import 'package:flixie_app/features/social/presentation/pages/group_members_screen.dart';
import 'package:flixie_app/features/authentication/presentation/pages/login_screen.dart';
import 'package:flixie_app/features/authentication/presentation/pages/signup_screen.dart';
import 'package:flixie_app/features/authentication/presentation/pages/forgot_password_screen.dart';
import 'package:flixie_app/features/authentication/presentation/pages/getting_started_guide_screen.dart';
import 'package:flixie_app/features/return_reminders/presentation/film_check_in_screen.dart';

/// Global navigator key shared between [buildRouter] and
/// [PushNotificationService] so the service can navigate without a BuildContext.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

Widget _withLibraryReadiness(GoRouterState state, Widget child) {
  // Only pages whose initial state/actions require the viewer's collections.
  // Profile and optional personal sections guard their own dependent content;
  // social, inbox, discovery and settings use independent reads.
  // Watchlist owns a narrow saved-title read and its own loading/retry state.
  final needsLibrary =
      RegExp(r'^/(stats|movies|shows|collections|pick-for-us)(/|$)')
          .hasMatch(state.uri.path);
  if (!needsLibrary || state.uri.path.endsWith('/cast')) return child;
  return LibraryReadinessGate(
      requiredForRoute: true,
      onHome: () => rootNavigatorKey.currentContext?.go('/'),
      child: child);
}

Page<void> _calmPage(GoRouterState state, Widget child) {
  return NoTransitionPage<void>(
    key: state.pageKey,
    name: _screenNameFor(state),
    child: SelectionArea(child: _withLibraryReadiness(state, child)),
  );
}

/// Opens immediately on iOS, retaining an interactive left-edge back gesture.
/// CupertinoPageRoute supplies iOS's interactive left-edge back gesture.
Page<void> _pushPage(GoRouterState state, Widget child, {LocalKey? pageKey}) {
  if (state.uri.path == '/watchlist' ||
      state.uri.path == '/plans' ||
      state.uri.path.startsWith('/movies/') ||
      state.uri.path.startsWith('/shows/')) {
    child = FlixieTabletRouteFrame(
        watchlist: state.uri.path == '/watchlist',
        titleNavigation: state.uri.path.startsWith('/movies/') ||
            state.uri.path.startsWith('/shows/'),
        child: child);
  }
  // Keep selection inside each route's Overlay and focus scope. The app-level
  // builder sits above Navigator, where native selection handles cannot attach.
  final content = SelectionArea(child: _withLibraryReadiness(state, child));
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    final quickReturn = child is FriendActivityScreen ||
        child is CommunityPostScreen ||
        child is FriendProfileScreen;
    if (quickReturn) {
      return InstantSwipePage<void>.quick(
          key: pageKey ?? state.pageKey,
          name: _screenNameFor(state),
          child: content);
    }
    return InstantSwipePage<void>(
      key: pageKey ?? state.pageKey,
      name: _screenNameFor(state),
      child: content,
    );
  }
  return MaterialPage<void>(
    key: pageKey ?? state.pageKey,
    name: _screenNameFor(state),
    child: content,
  );
}

String _screenNameFor(GoRouterState state) {
  final path = state.fullPath ?? state.matchedLocation;
  return switch (path) {
    '/' => 'Home',
    '/picks' => 'Flixie Picks',
    '/picks/:slug' => 'Flixie Pick',
    '/search' => 'Search',
    '/search/advanced' => 'Advanced Search',
    '/watchlist' => 'Watchlist',
    '/social' => 'Social',
    '/friends-activity' => 'Activity',
    '/groups/:id' => 'Group Detail',
    '/group-invites/:requestId' => 'Group Invitation',
    '/groups/:id/members' => 'Group Members',
    '/profile' => 'Profile',
    '/friends/:id' => 'User Profile',
    '/movies/:id' => 'Movie Detail',
    '/shows/:id' => 'Show Detail',
    '/movies/:id/cast' => 'Film Cast',
    '/shows/:id/cast' => 'Show Cast',
    '/people/:id' => 'Person Detail',
    '/chat/:id' => 'Friend Chat',
    '/notifications' => 'Notifications',
    '/watch-history' => 'Watch History',
    '/profile/diary' => 'Film diary',
    '/movie-lists' => 'Lists',
    '/movie-lists/:id' => 'List Detail',
    '/my-reviews' => 'My Reviews',
    '/stats' => 'Stats',
    '/wrapped' || '/wrapped/:userId' => 'Wrapped',
    '/plans' => 'Watch Plans',
    '/pick-for-us' => 'Pick',
    '/messages' => 'Messages',
    '/watch-requests' => 'Watch Plans',
    '/watch-requests/:requestId' => 'Watch Plan',
    '/settings' => 'Settings',
    '/whats-new' => 'What’s new',
    '/help-support' => 'Help and Support',
    '/about-credits' => 'About Flixie',
    '/invite-friend' => 'Invite Friend',
    '/onboarding' => 'Onboarding',
    '/getting-started' => 'Getting Started',
    '/auth/login' => 'Login',
    '/auth/signup' => 'Sign Up',
    '/auth/forgot-password' => 'Forgot Password',
    '/splash' => 'Splash',
    _ => 'Flixie',
  };
}

class _FlixieAnalyticsObserver extends NavigatorObserver {
  _FlixieAnalyticsObserver(this.analytics);

  final AnalyticsController analytics;

  void _record(Route<dynamic>? route) {
    final name = route?.settings.name;
    if (name != null && name.isNotEmpty) analytics.screenViewed(name);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _record(route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    _record(newRoute);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _record(previousRoute);
  }
}

/// Builds the GoRouter, refreshing only when auth status changes (not user data).
GoRouter buildRouter(
  AuthProvider authProvider,
  AnalyticsController analytics,
  ReferralAttributionStore referralStore,
) {
  final recordedInviteCodes = <String>{};
  String? pendingSetupDestination;
  String? initialGuestPath;
  var previousAuthStatus = authProvider.status;
  var initialEntryResolved = false;
  final firstOpenStore = FirstOpenStore();
  Future<bool>? firstWelcome;
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    errorBuilder: (context, state) => RouteErrorScreen(
      unknownLink: state.error is GoException,
    ),
    observers: [_FlixieAnalyticsObserver(analytics)],
    refreshListenable: authProvider.authStatusListenable,
    initialLocation: '/',
    redirect: (context, state) async {
      analytics.campaignLinkOpened(state.uri);
      final status = authProvider.status;
      final signedOut = previousAuthStatus == AuthStatus.authenticated &&
          status == AuthStatus.unauthenticated;
      previousAuthStatus = status;
      if (signedOut) {
        analytics.clearAcquisition();
        initialEntryResolved = true;
        GuestAccess.clear();
        await PickCollectionStore.instance
            .clearAccount()
            .catchError((Object _) {});
        await PendingWatchInviteStore.clear();
        pendingSetupDestination = null;
        initialGuestPath = null;
        return '/';
      }
      final externalToken = state.uri.path == '/invite'
          ? state.uri.queryParameters['watch']
          : state.uri.path.startsWith('/watch-invites/')
              ? state.uri.path.split('/').last
              : null;
      if (PendingWatchInviteStore.valid(externalToken)) {
        await PendingWatchInviteStore.save(externalToken!);
        pendingSetupDestination = '/watch-invites/$externalToken';
        if (state.uri.path == '/invite') return pendingSetupDestination;
      }
      if (status != AuthStatus.unknown &&
          (state.uri.path == '/splash' ||
              state.uri.path == '/' ||
              (status == AuthStatus.authenticated &&
                  !authProvider.needsSocialProfile &&
                  state.uri.path.startsWith('/auth')))) {
        final pendingInvite = await PendingWatchInviteStore.read();
        if (pendingInvite != null) return '/watch-invites/$pendingInvite';
        if (status == AuthStatus.authenticated &&
            !authProvider.needsSocialProfile) {
          final pendingLog =
              await PendingWatchInviteStore.readLog(authProvider.dbUser?.id);
          if (pendingLog != null) return '/watch-requests/$pendingLog?log=true';
        }
      }
      final hasCompletedSetup = authProvider.dbUser?.completedSetup ?? false;
      // Native universal links may retain their HTTPS origin in state.uri.
      // Setup stores only internal paths, including the title's source query.
      final internalLocation = Uri(
        path: state.uri.path,
        query: state.uri.hasQuery ? state.uri.query : null,
      ).toString();
      if (state.uri.path == '/onboarding') {
        pendingSetupDestination =
            setupDestination(state.uri.queryParameters['next'] ?? '') ??
                pendingSetupDestination;
      }
      if (state.uri.path == '/search' &&
          state.uri.queryParameters['focus'] == '1') {
        pendingSetupDestination = '/search?focus=1';
      } else if (state.uri.path == '/watchlist') {
        pendingSetupDestination = '/watchlist';
      } else if (state.uri.path == '/social') {
        pendingSetupDestination = '/social';
      }
      if (!hasCompletedSetup) {
        pendingSetupDestination =
            setupDestination(internalLocation) ?? pendingSetupDestination;
      }
      final isAuthRoute = state.matchedLocation.startsWith('/auth');
      final isSplash = state.matchedLocation == '/splash';
      final isOnboarding = state.matchedLocation == '/onboarding';
      final isReferralInvite = state.matchedLocation == '/invite';
      final referralCode = isReferralInvite
          ? state.uri.queryParameters['code']?.trim().toUpperCase()
          : null;

      if (referralCode != null && referralCode.isNotEmpty) {
        try {
          await referralStore.save(referralCode);
        } catch (_) {
          // Persistence improves recovery but must never break a valid link.
        }
        if (recordedInviteCodes.add(referralCode)) {
          unawaited(analytics.referralLinkOpened());
        }
      }

      // Show splash only while Firebase resolves initial auth state
      if (status == AuthStatus.unknown) {
        if (!isSplash &&
            GuestAccess.isPublicPath(state.uri.path) &&
            state.uri.path != '/') {
          initialGuestPath = internalLocation;
          // Retain a cold-start title for restored members too, even when a
          // cached complete profile is already present during auth loading.
          pendingSetupDestination =
              setupDestination(internalLocation) ?? pendingSetupDestination;
        }
        return isSplash ? null : '/splash';
      }

      if (authProvider.needsSocialProfile) {
        return state.matchedLocation == '/auth/signup' ? null : '/auth/signup';
      }

      if (status == AuthStatus.unauthenticated && isReferralInvite) {
        return Uri(
          path: '/auth/signup',
          queryParameters: {
            'entry': 'referral_link',
            if (referralCode != null) 'code': referralCode
          },
        ).toString();
      }

      if (status == AuthStatus.authenticated && !initialEntryResolved) {
        initialEntryResolved = true;
        try {
          await firstOpenStore.markWelcomeSeen();
        } catch (_) {
          // Local persistence must not interrupt a restored member session.
        }
      }
      if (status == AuthStatus.unauthenticated && !initialEntryResolved) {
        final target = isSplash ? (initialGuestPath ?? '/') : state.uri.path;
        if (target == '/' && !isAuthRoute) {
          try {
            final showWelcome =
                await (firstWelcome ??= firstOpenStore.shouldShowWelcome());
            // Keep this decision pending until the welcome has rendered. Auth
            // can refresh twice during startup and cancel an earlier redirect.
            if (showWelcome) return '/welcome';
          } catch (_) {
            // A preference read failure must not block catalogue browsing.
          }
          initialEntryResolved = true;
        } else if (target != '/welcome') {
          // Explicit destinations retain priority and do not force a later tour.
          initialEntryResolved = true;
          try {
            await firstOpenStore.markWelcomeSeen();
          } catch (_) {
            // Storage failure must not interrupt a direct destination.
          }
        }
      }
      if (status == AuthStatus.unauthenticated && !isAuthRoute) {
        // The agreement gate belongs to a signed-in account. A stale refresh
        // after deletion/sign-out must not start another protected-route signup.
        if (state.uri.path == '/terms-required') return '/';
        if (isSplash) {
          final target = initialGuestPath ?? '/';
          initialGuestPath = null;
          return target;
        }
        if (GuestAccess.isPublicPath(state.uri.path) &&
            !(state.uri.path == '/play/popcorn-catch' &&
                state.uri.queryParameters.containsKey('challenge'))) {
          return null;
        }
        GuestAccess.destination = state.uri.toString();
        GuestAccess.action = null;
        GuestAccess.awaitingAccount = true;
        return '/auth/signup?entry=protected_route';
      }

      if (status == AuthStatus.authenticated) {
        if (!authProvider.termsVerified) {
          return state.matchedLocation == '/terms-required'
              ? null
              : '/terms-required';
        }
        // An article's explicit selection returns before optional setup. It is
        // device state only; the reader confirms all API writes on that page.
        final articleOwner = authProvider.dbUser!.id;
        final articleTarget = await PickCollectionStore.instance
            .claimPending(articleOwner)
            .catchError((Object _) => null);
        if (authProvider.dbUser?.id != articleOwner) return '/';
        if (articleTarget != null) {
          if (GuestAccess.action == 'article-selection') {
            GuestAccess.clear();
          }
          final reading = articleTarget.substring(
              0, articleTarget.length - '/choose'.length);
          if (state.uri.path == articleTarget || state.uri.path == reading) {
            return null;
          }
          if (isAuthRoute ||
              isSplash ||
              state.uri.path == '/terms-required' ||
              (!hasCompletedSetup && state.uri.path == '/')) {
            return articleTarget;
          }
        }
        if (state.matchedLocation == '/terms-required') {
          return (hasCompletedSetup ||
                  pendingSetupDestination?.startsWith('/watch-invites/') ==
                      true)
              ? (pendingSetupDestination ?? '/')
              : '/signup-journey';
        }
        // A persisted draft survives OAuth/restarts and binds to one account.
        final diaryUserId = authProvider.dbUser!.id;
        final diary = await GuestDiaryStore.instance
            .claim(diaryUserId)
            .catchError((Object _) => null);
        if (authProvider.dbUser?.id != diaryUserId) return '/';
        if (diary != null && diary.owner == authProvider.dbUser?.id) {
          if (diary.watchInviteToken != null) {
            final invitePath = '/watch-invites/${diary.watchInviteToken}';
            return state.uri.path == invitePath ? null : invitePath;
          }

          if (GuestAccess.journey?.diaryDraftId != diary.id) {
            GuestAccess.journey = null;
          }
          GuestAccess.diaryDraftId = diary.id;
          GuestAccess.destination = '/movies/${diary.movieId}';
          GuestAccess.action = diary.logWatch ? 'log' : 'rate';
          GuestAccess.bookmarkTitle = diary.title;
          GuestAccess.awaitingAccount = true;
          GuestAccess.claimJourney(authProvider.dbUser!.id);
          return state.uri.path == '/signup-journey' ? null : '/signup-journey';
        }
        // Referral codes apply only to new account creation. Never carry one
        // into an existing authenticated account or a later sign-up.
        unawaited(referralStore.clear().catchError((_) {}));
        // Invited members can log this one viewing before optional setup.
        // This does not mark onboarding complete or unlock other app routes.
        if (GuestAccess.action == 'guest-watchlist' &&
            GuestAccess.claimJourney(authProvider.dbUser!.id) != null) {
          return state.uri.path == '/signup-journey' ? null : '/signup-journey';
        }
        if (!hasCompletedSetup) {
          if (state.uri.path == '/guest-diary') return null;
          final pendingLog =
              await PendingWatchInviteStore.readLog(authProvider.dbUser?.id);
          final invitePath = RegExp(r'^/watch-invites/[A-Za-z0-9_-]{43}$')
              .hasMatch(state.uri.path);
          final logPath = pendingLog != null &&
              (state.uri.path == '/watch-requests/$pendingLog' ||
                  state.uri.path == '/watch-entry-saved/$pendingLog');
          if (invitePath || logPath) return null;
          final journey = GuestAccess.claimJourney(authProvider.dbUser!.id);
          if (journey != null) {
            return state.uri.path == '/signup-journey'
                ? null
                : '/signup-journey';
          }
          // Fulfil a guest's explicit bookmark before optional personalisation.
          if (GuestAccess.allowBookmarkBeforeSetup(state.uri.path)) return null;
          final bookmarkPath = GuestAccess.bookmarkSetupPath;
          if (bookmarkPath != null && GuestAccess.pendingBookmarkPath != null) {
            return bookmarkPath;
          }
          // Updating or restarting clears GuestAccess's in-memory journey.
          // An unfinished account still belongs in the current first-task
          // chooser, with its saved work restored from that account's library.
          GuestAccess.journey = SignupJourney(
              userId: authProvider.dbUser!.id,
              action: 'home',
              path: pendingSetupDestination ?? '/',
              restoreProgress: true);
          return state.uri.path == '/signup-journey' ? null : '/signup-journey';
        }

        if (GuestAccess.awaitingAccount && GuestAccess.destination != null) {
          final target = GuestAccess.destination!;
          GuestAccess.awaitingAccount = false;
          if (GuestAccess.action == null) GuestAccess.clear();
          return target;
        }

        // Completed users should land in the app shell, not auth/splash/onboarding.
        if (isAuthRoute ||
            isSplash ||
            isOnboarding ||
            state.uri.path == '/welcome') {
          final destination =
              GuestAccess.destination ?? pendingSetupDestination ?? '/';
          pendingSetupDestination = null;
          return destination;
        }
        pendingSetupDestination = null;
      }

      return null;
    },
    routes: [
      GoRoute(
          path: '/picks',
          pageBuilder: (_, state) => _pushPage(state, const FlixiePicksPage())),
      GoRoute(
          path: '/picks/:slug/choose',
          pageBuilder: (_, state) => _pushPage(
              state, PickCollectionPage(slug: state.pathParameters['slug']!))),
      GoRoute(
          path: '/picks/:slug',
          pageBuilder: (_, state) => _pushPage(
              state, FlixiePickPage(slug: state.pathParameters['slug']!))),
      GoRoute(
          path: '/flixie-lists',
          pageBuilder: (_, state) =>
              _pushPage(state, const CuratedListsPage())),
      GoRoute(
          path: '/flixie-lists/:id',
          pageBuilder: (_, state) => _pushPage(
              state, CuratedListPage(id: state.pathParameters['id']!))),
      GoRoute(
          path: '/guest-diary',
          builder: (_, state) =>
              GuestDiaryPage(draftId: state.uri.queryParameters['draft'])),
      GoRoute(
          path: '/signup-journey',
          // Account creation is complete: replace the form in one frame rather
          // than running the platform's default entrance over its old content.
          pageBuilder: (_, state) =>
              _calmPage(state, const SignupJourneyPage())),
      GoRoute(
          path: '/around-flixie',
          pageBuilder: (_, state) =>
              _pushPage(state, const GuestCommunityFeed())),
      GoRoute(
          path: '/tune-your-picks',
          pageBuilder: (_, state) => _pushPage(state, const TasteSwipePage())),
      GoRoute(
          path: '/build-your-taste',
          pageBuilder: (_, state) => _pushPage(state, const BuildTastePage())),
      GoRoute(
          path: '/guest-watchlist',
          builder: (_, __) => const GuestWatchlistPage()),
      GoRoute(
          path: '/welcome',
          builder: (_, __) =>
              FirstOpenIntroScreen(onShown: () => initialEntryResolved = true)),
      GoRoute(
          path: '/start-exploring',
          builder: (_, __) => const GuestWelcomeScreen()),
      GoRoute(
          path: '/explore-flixie',
          pageBuilder: (_, state) => _pushPage(
              state,
              DiscoveryScreen(
                  topic: DiscoveryTopic.fromName(
                      state.uri.queryParameters['topic']),
                  returning: state.uri.queryParameters['view'] == 'returning'),
              // InstantSwipePage retains its original child on iOS. Give
              // independently addressed guide views their own page identity.
              pageKey: ValueKey('${state.pageKey.value}:${state.uri}'))),
      GoRoute(
          path: '/why-flixie',
          pageBuilder: (_, state) => _pushPage(state, const WhyFlixieScreen())),
      GoRoute(
        path: '/splash',
        pageBuilder: (context, state) => _calmPage(state, const SplashScreen()),
      ),
      GoRoute(
        path: '/getting-started',
        pageBuilder: (context, state) => _pushPage(
          state,
          GettingStartedGuideScreen(
            openedFromSettings: state.uri.queryParameters['from'] == 'settings',
          ),
        ),
      ),

      // Each primary destination owns a retained navigator and scroll state.
      StatefulShellRoute.indexedStack(
        // Home's wordmark handoff owns the opening transition. A default iOS
        // page slide offsets the header while that handoff measures its target.
        pageBuilder: (context, state, shell) => NoTransitionPage<void>(
          key: state.pageKey,
          child: MainNavigationShell(navigationShell: shell),
        ),
        branches: [
          StatefulShellBranch(observers: [
            _FlixieAnalyticsObserver(analytics)
          ], routes: [
            GoRoute(
              path: '/',
              pageBuilder: (context, state) => _calmPage(
                  state,
                  Consumer<AuthProvider>(
                    builder: (context, auth, _) => auth.dbUser == null
                        ? const GuestHomeScreen()
                        : const HomeScreen(),
                  )),
            ),
          ]),
          StatefulShellBranch(observers: [
            _FlixieAnalyticsObserver(analytics)
          ], routes: [
            GoRoute(
              path: '/search',
              pageBuilder: (context, state) => _calmPage(
                state,
                SearchScreen(
                  focusSearch: state.uri.queryParameters['focus'] == '1',
                  initialMode:
                      SearchMode.fromName(state.uri.queryParameters['mode']),
                  onFocusHandled: () {
                    final location = Uri(
                            path: '/search',
                            queryParameters: SearchMode.fromName(
                                        state.uri.queryParameters['mode']) ==
                                    null
                                ? null
                                : {'mode': state.uri.queryParameters['mode']!})
                        .toString();
                    // A pushed search keeps its caller for Back. Primary-tab
                    // entries keep a restorable location after consuming focus.
                    if (context.canPop()) {
                      context.replace(location);
                    } else {
                      context.go(location);
                    }
                  },
                ),
              ),
            ),
          ]),
          StatefulShellBranch(observers: [
            _FlixieAnalyticsObserver(analytics)
          ], routes: [
            GoRoute(
              path: '/watchlist',
              pageBuilder: (context, state) => _calmPage(
                  state,
                  Consumer<AuthProvider>(
                    builder: (context, auth, _) => auth.dbUser == null
                        ? const SizedBox.shrink()
                        : state.uri.queryParameters['checkIn'] == 'log'
                            ? const FilmCheckInScreen(savedOnly: true)
                            : WatchlistScreen(
                                embedded: true,
                                showWatched:
                                    state.uri.queryParameters['view'] ==
                                        'watched',
                                onViewChanged: (watched) {
                                  final query = Map<String, String>.of(
                                      state.uri.queryParameters);
                                  if (watched) {
                                    query['view'] = 'watched';
                                  } else {
                                    query.remove('view');
                                  }
                                  context.go(state.uri
                                      .replace(queryParameters: query)
                                      .toString());
                                },
                                availableOn:
                                    state.uri.queryParameters['availableOn']),
                  )),
            ),
          ]),
          StatefulShellBranch(observers: [
            _FlixieAnalyticsObserver(analytics)
          ], routes: [
            GoRoute(
              path: '/social',
              redirect: (_, state) =>
                  state.uri.queryParameters['tab'] == 'chats'
                      ? '/messages'
                      : null,
              pageBuilder: (context, state) => _calmPage(
                  state,
                  SocialScreen(
                      initialTab: switch (state.uri.queryParameters['tab']) {
                    'communities' => 4,
                    'groups' => 3,
                    'chats' => 2,
                    'activity' => 1,
                    'people' => 0,
                    _ => 1,
                  })),
            ),
          ]),
          StatefulShellBranch(observers: [
            _FlixieAnalyticsObserver(analytics)
          ], routes: [
            GoRoute(
              path: '/profile',
              pageBuilder: (context, state) => _calmPage(
                  state,
                  Consumer<AuthProvider>(
                    builder: (context, auth, _) => auth.dbUser == null
                        ? const GuestWelcomeScreen(you: true)
                        : const ProfileScreen(),
                  )),
              routes: [
                GoRoute(
                  path: 'people',
                  pageBuilder: (context, state) =>
                      _pushPage(state, const SocialScreen(initialTab: 0)),
                ),
              ],
            ),
          ]),
        ],
      ),
      GoRoute(
          path: '/messages',
          pageBuilder: (context, state) =>
              _pushPage(state, const _MessagesPage())),
      GoRoute(
          path: '/pick-for-us',
          pageBuilder: (context, state) => _pushPage(
              state,
              Consumer<AuthProvider>(
                  builder: (context, auth, _) => auth.dbUser == null
                      ? const SizedBox.shrink()
                      : PickForUsScreen(
                          userId: auth.dbUser!.id,
                          initialCompany: switch (
                              state.uri.queryParameters['company']) {
                            'friend' => 'friend',
                            'group' => 'group',
                            _ => 'solo',
                          },
                          initialGroupId:
                              state.uri.queryParameters['groupId'])))),
      GoRoute(
        path: '/plans',
        pageBuilder: (context, state) => _pushPage(
          state,
          state.uri.queryParameters['requestId'] != null
              ? WatchRequestsScreen(
                  initialRequestId: state.uri.queryParameters['requestId'])
              : const UnifiedWatchPlansPage(),
        ),
      ),
      GoRoute(
        path: '/plans/:planId',
        pageBuilder: (context, state) => _pushPage(
            state, UnifiedWatchPlansPage(id: state.pathParameters['planId'])),
      ),
      GoRoute(
        path: '/play',
        pageBuilder: (context, state) => _pushPage(
            state,
            PipGamesScreen(
                guest: context.watch<AuthProvider>().dbUser == null)),
      ),
      GoRoute(
        path: '/play/space-premiere',
        pageBuilder: (context, state) =>
            _pushPage(state, const SpacePremiereScreen()),
      ),
      GoRoute(
        path: '/play/pip-pairs',
        pageBuilder: (context, state) =>
            _pushPage(state, const PipPairsScreen()),
      ),
      GoRoute(
        path: '/play/popcorn-catch',
        pageBuilder: (context, state) => _pushPage(
            state,
            PopcornCatchScreen(
                userId: context.watch<AuthProvider>().dbUser?.id,
                challengeId: state.uri.queryParameters['challenge'],
                autoStartChallenge: state.extra == true)),
      ),
      GoRoute(
        path: '/group-watch-plans-v2',
        pageBuilder: (context, state) => _calmPage(
          state,
          GroupWatchPlanV2Screen(
            groupId: state.uri.queryParameters['groupId'],
            groupName: state.uri.queryParameters['groupName'],
            initialRequestId: state.uri.queryParameters['requestId'],
          ),
        ),
      ),
      GoRoute(
          path: '/community/people',
          pageBuilder: (context, state) =>
              _pushPage(state, const CommunityPeopleScreen())),
      GoRoute(
          path: '/community/profiles/:id',
          redirect: (context, state) =>
              context.read<AuthProvider>().dbUser?.id ==
                      state.pathParameters['id']
                  ? '/profile'
                  : null,
          pageBuilder: (context, state) => _pushPage(
              state,
              FriendProfileScreen(
                userId: state.pathParameters['id']!,
                showCommunityFollow: true,
              ))),
      GoRoute(
          path: '/genre-communities/:genreId/discussions/:discussionId',
          pageBuilder: (context, state) => _pushPage(
              state,
              CommunityDiscussionScreen(
                  communityId:
                      int.tryParse(state.pathParameters['genreId'] ?? '') ?? 0,
                  discussionId: state.pathParameters['discussionId']!,
                  initialReplyId: state.uri.queryParameters['reply'],
                  service: const CommunitySpaceService()))),
      GoRoute(
          path: '/private-communities',
          pageBuilder: (context, state) => _pushPage(
              state,
              PrivateCommunitiesScreen(
                  key: ValueKey(
                      'private:${state.uri.queryParameters['invitation']}:${context.read<AuthProvider>().dbUser?.id}'),
                  inviteKey: state.uri.queryParameters['invitation']))),
      GoRoute(
          path: '/community-invites/:token',
          pageBuilder: (context, state) => _pushPage(
              state,
              PrivateCommunitiesScreen(
                  key: ValueKey(
                      'invite:${state.pathParameters['token']}:${context.read<AuthProvider>().dbUser?.id}'),
                  inviteKey: state.pathParameters['token']))),
      GoRoute(
          path: '/genre-communities/:genreId',
          pageBuilder: (context, state) => _pushPage(
              state,
              CommunitySpaceScreen(
                  key: ValueKey(
                      'genre:${state.pathParameters['genreId']}:${context.read<AuthProvider>().dbUser?.id}'),
                  communityId:
                      int.tryParse(state.pathParameters['genreId'] ?? '') ??
                          0))),
      GoRoute(
          path: '/community/posts/:ownerId/:type/:id',
          pageBuilder: (context, state) => _pushPage(
              state,
              CommunityPostScreen(
                  ownerId: state.pathParameters['ownerId']!,
                  type: state.pathParameters['type']!,
                  postId: state.pathParameters['id']!))),
      GoRoute(
        path: '/friends-activity',
        pageBuilder: (context, state) => _calmPage(
            state,
            FriendsActivityScreen(
                initialCommunity:
                    state.uri.queryParameters['tab'] == 'community')),
      ),
      GoRoute(
        path: '/groups/:id',
        pageBuilder: (context, state) => _calmPage(
          state,
          GroupDetailScreen(
            groupId: state.pathParameters['id'] ?? '',
            initialRequestId: state.uri.queryParameters['requestId'],
            initialTab: state.uri.queryParameters['tab'] == 'requests'
                ? 2
                : state.uri.queryParameters['tab'] == 'insights'
                    ? 3
                    : state.uri.queryParameters['tab'] == 'chat'
                        ? 0
                        : null,
          ),
        ),
      ),
      GoRoute(
        path: '/groups/:id/members',
        pageBuilder: (context, state) => _calmPage(
          state,
          GroupMembersScreen(
            groupId: state.pathParameters['id'] ?? '',
            groupName: state.extra as String? ?? 'Group',
          ),
        ),
      ),
      GoRoute(
          path: '/collections/:id',
          builder: (_, state) => _withLibraryReadiness(
              state,
              CollectionScreen(
                  collectionId: int.parse(state.pathParameters['id']!)))),
      for (final isShow in [false, true])
        GoRoute(
          path: '/${isShow ? 'shows' : 'movies'}/:id/cast',
          pageBuilder: (context, state) => _pushPage(
            state,
            TitleCastScreen(
              contentId: int.parse(state.pathParameters['id']!),
              isShow: isShow,
              initialCast:
                  state.extra is TitleCast ? state.extra as TitleCast : null,
            ),
          ),
        ),
      GoRoute(
        path: '/search/advanced',
        pageBuilder: (_, state) =>
            _pushPage(state, const AdvancedSearchScreen()),
      ),
      GoRoute(
        path: '/movies/:id',
        pageBuilder: (context, state) => _pushPage(
          state,
          MovieDetailScreen(
            movieId: state.pathParameters['id'] ?? '0',
            initialTitle: state.extra is Map
                ? (state.extra as Map)['title'] as String?
                : null,
            initialPoster: state.extra is Map
                ? (state.extra as Map)['poster'] as String?
                : null,
            source: DetailSource.fromValue(
              state.uri.queryParameters['source'],
            ),
            fromMovieMatch:
                state.uri.queryParameters['source'] == 'movie_match' ||
                    state.uri.queryParameters['movieMatch'] == '1',
            recommendation: state.uri.queryParameters['recSource'] == null
                ? null
                : RecommendationAttribution.fromRoute(
                    contentId:
                        int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
                    contentType: 'movie',
                    query: state.uri.queryParameters,
                  ),
          ),
        ),
      ),
      GoRoute(
        path: '/shows/:id',
        pageBuilder: (context, state) => _pushPage(
          state,
          ShowDetailScreen(
            showId: state.pathParameters['id'] ?? '0',
            initialTitle: state.extra is Map
                ? (state.extra as Map)['title'] as String?
                : null,
            initialPoster: state.extra is Map
                ? (state.extra as Map)['poster'] as String?
                : null,
            source: DetailSource.fromValue(
              state.uri.queryParameters['source'],
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/people/:id',
        pageBuilder: (context, state) => _pushPage(
          state,
          PersonDetailScreen(
            personId: state.pathParameters['id'] ?? '0',
            source: DetailSource.fromValue(
              state.uri.queryParameters['source'],
            ),
            parentContentId: int.tryParse(
              state.uri.queryParameters['parentContentId'] ?? '',
            ),
            parentContentType: state.uri.queryParameters['parentContentType'],
          ),
        ),
      ),
      GoRoute(
        path: '/my-reviews',
        pageBuilder: (context, state) =>
            _calmPage(state, const MyReviewsScreen()),
      ),
      GoRoute(
        path: '/group-invites/:requestId',
        pageBuilder: (context, state) => _pushPage(
          state,
          GroupInvitationDetailScreen(
            groupId: state.uri.queryParameters['groupId'] ?? '',
            requestId: state.pathParameters['requestId'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: '/friends/activity/:ownerId/:type/:postId',
        pageBuilder: (context, state) => _pushPage(
            state,
            FriendActivityScreen(
                ownerId: state.pathParameters['ownerId']!,
                type: state.pathParameters['type']!,
                postId: state.pathParameters['postId']!)),
      ),
      GoRoute(
        path: '/friends/:id',
        pageBuilder: (context, state) => _calmPage(
          state,
          FriendProfileScreen(
            userId: state.pathParameters['id'] ?? '',
            previewMode: state.uri.queryParameters['preview'] == 'true',
          ),
        ),
      ),
      GoRoute(
        path: '/chat/:id',
        pageBuilder: (context, state) => _pushPage(
          state,
          DirectChatScreen(
            otherUserId: state.pathParameters['id'] ?? '',
            initialActivityReply: state.extra is ActivityReplyPayload
                ? state.extra as ActivityReplyPayload
                : null,
          ),
        ),
      ),
      GoRoute(
        path: '/notifications',
        pageBuilder: (context, state) =>
            _calmPage(state, const NotificationScreen()),
      ),
      GoRoute(
          path: '/profile/diary',
          pageBuilder: (context, state) => _pushPage(
              state,
              state.uri.queryParameters['checkIn'] == 'log'
                  ? const FilmCheckInScreen(savedOnly: false)
                  : const ProfileDiaryScreen())),
      GoRoute(
        path: '/watch-history',
        pageBuilder: (context, state) =>
            _calmPage(state, const WatchHistoryScreen()),
      ),
      GoRoute(
        path: '/movie-lists',
        pageBuilder: (context, state) => _calmPage(
            state,
            MovieListsScreen(
                createOnOpen: state.uri.queryParameters['create'] == 'true')),
      ),
      GoRoute(
        path: '/movie-lists/:id',
        pageBuilder: (context, state) => _calmPage(
          state,
          MovieListDetailScreen(
            listId: state.pathParameters['id'] ?? '',
            addOnOpen: state.uri.queryParameters['add'] == 'true',
            listName: state.uri.queryParameters['name'] ?? 'List',
            ownerUserId: state.uri.queryParameters['owner'],
            isOwnerOverride: state.uri.queryParameters['isOwner'] == null
                ? null
                : state.uri.queryParameters['isOwner'] == 'true',
            canEditOverride: state.uri.queryParameters['canEdit'] == null
                ? null
                : state.uri.queryParameters['canEdit'] == 'true',
          ),
        ),
      ),
      GoRoute(
        path: '/about-credits',
        pageBuilder: (context, state) =>
            _calmPage(state, const AboutCreditsScreen()),
      ),
      GoRoute(
        path: '/stats',
        pageBuilder: (context, state) => _calmPage(state, const StatsScreen()),
      ),
      GoRoute(
        path: '/wrapped',
        pageBuilder: (context, state) =>
            _pushPage(state, const UserWrappedScreen()),
      ),
      GoRoute(
        path: '/wrapped/:userId',
        pageBuilder: (context, state) => _pushPage(
          state,
          UserWrappedScreen(
            userId: state.pathParameters['userId'],
            initialYear: int.tryParse(
              state.uri.queryParameters['year'] ?? '',
            ),
          ),
        ),
      ),
      GoRoute(
          path: '/watch-requests',
          redirect: (_, state) => Uri(
                  path: '/plans',
                  queryParameters: state.uri.queryParameters.isEmpty
                      ? null
                      : state.uri.queryParameters)
              .toString()),
      GoRoute(
        path: '/watch-requests/:requestId',
        pageBuilder: (context, state) => _calmPage(
          state,
          WatchRequestDetailScreen(
            requestId: state.pathParameters['requestId'] ?? '',
            logOnOpen: state.uri.queryParameters['log'] == 'true',
          ),
        ),
      ),
      GoRoute(
        path: '/help-support',
        pageBuilder: (context, state) =>
            _calmPage(state, const HelpSupportScreen()),
      ),
      GoRoute(
        path: '/settings',
        pageBuilder: (context, state) =>
            _calmPage(state, const SettingsScreen()),
      ),
      GoRoute(
        path: '/whats-new',
        pageBuilder: (context, state) =>
            _pushPage(state, const WhatsNewScreen()),
      ),
      GoRoute(
        path: '/invite-friend',
        pageBuilder: (context, state) =>
            _calmPage(state, const InviteFriendScreen()),
      ),
      // Widget deep-link targets
      GoRoute(
        path: '/trending',
        // Redirect trending to home (home already shows trending content).
        redirect: (_, __) => '/',
      ),
      GoRoute(
        path: '/groups',
        // Redirect bare /groups to social screen (groups live there).
        redirect: (_, __) => '/social?tab=groups',
      ),

      GoRoute(
        path: '/terms-required',
        pageBuilder: (context, state) =>
            _calmPage(state, const TermsAcceptanceScreen()),
      ),

      // Old setup links use the current account/setup guard above.
      GoRoute(
        path: '/onboarding',
        redirect: (_, state) =>
            setupDestination(state.uri.queryParameters['next'] ?? '') ?? '/',
      ),

      GoRoute(
          path: '/watch-entry-saved/:requestId',
          builder: (context, state) {
            final details = state.extra is Map ? state.extra as Map : const {};
            return WatchInviteSavedScreen(
                requestId: state.pathParameters['requestId']!,
                movieTitle: details['movieTitle'] as String?,
                rating: details['rating'] as int?,
                watchState: details['watchState'] as WatchRequestState?);
          }),
      GoRoute(
          path: '/watch-invites/:token',
          builder: (context, state) =>
              ExternalWatchInviteScreen(token: state.pathParameters['token']!)),
      GoRoute(
        path: '/invite',
        redirect: (_, state) {
          final code = state.uri.queryParameters['code'];
          return Uri(
            path: '/auth/signup',
            queryParameters: code == null ? null : {'code': code},
          ).toString();
        },
      ),

      // Auth routes (unauthenticated)
      GoRoute(
        path: '/auth/login',
        pageBuilder: (context, state) => CinemaAuthPage(
            key: state.pageKey,
            name: _screenNameFor(state),
            child: const LoginScreen()),
      ),
      GoRoute(
        path: '/auth/signup',
        pageBuilder: (context, state) => CinemaAuthPage(
          key: state.pageKey,
          name: _screenNameFor(state),
          child: SignupScreen(
            referralCode: state.uri.queryParameters['code'] ??
                state.uri.queryParameters['referralCode'],
            referralStore: referralStore,
            entryPoint: state.uri.queryParameters['entry'],
          ),
        ),
      ),
      GoRoute(
        path: '/auth/forgot-password',
        pageBuilder: (context, state) =>
            _calmPage(state, const ForgotPasswordScreen()),
      ),
    ],
  );
}

/// Bottom-navigation shell shown when the user is authenticated.
class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  final _retapKey = GlobalKey<NavigationRetapRegionState>();
  final _glassScroll = GlassNavigationScrollController();

  @override
  void dispose() {
    _glassScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final navigationShell = widget.navigationShell;
    final selectedIndex = navigationShell.currentIndex;
    final guest = context.watch<AuthProvider>().dbUser == null;
    final branches = guest ? [0, 1, 4] : [0, 1, 2, 3, 4];

    void selectBranch(int index) {
      _glassScroll.reset();
      if (index == selectedIndex) {
        unawaited(_retapKey.currentState?.refresh());
      } else {
        navigationShell.goBranch(index);
      }
    }

    final layout = LayoutBuilder(builder: (context, constraints) {
      final tablet = constraints.maxWidth >= flixieTabletNavigationBreakpoint;
      final content =
          NavigationRetapRegion(key: _retapKey, child: navigationShell);
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              context.colors.surface,
              context.colors.background,
              context.colors.navy
            ],
          ),
        ),
        child: Scaffold(
          extendBody:
              !tablet && !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS,
          backgroundColor: Colors.transparent,
          body: SafeArea(
            top: false,
            bottom: false,
            child: tablet
                ? Row(children: [
                    FlixieTabletNavigation(
                      selectedIndex: selectedIndex,
                      guest: guest,
                      unreadMessages:
                          context.watch<ChatUnreadController?>()?.total ?? 0,
                      onSelected: selectBranch,
                      onWatchlist: () => selectBranch(2),
                    ),
                    Expanded(child: content),
                  ])
                : NotificationListener<ScrollNotification>(
                    onNotification: _glassScroll.handleNotification,
                    child: content),
          ),
          bottomNavigationBar: tablet
              ? null
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  ValueListenableBuilder<bool>(
                    valueListenable: _glassScroll,
                    builder: (context, compact, _) => IosGlassNavigation(
                        compact: compact,
                        guest: guest,
                        unread:
                            context.watch<ChatUnreadController?>()?.total ?? 0,
                        selectedIndex: branches.indexOf(selectedIndex),
                        onSelected: (visibleIndex) =>
                            selectBranch(branches[visibleIndex]),
                        fallback: _FlixieNavBar(
                          guest: guest,
                          selectedIndex: branches.indexOf(selectedIndex),
                          onDestinationSelected: (visibleIndex) =>
                              selectBranch(branches[visibleIndex]),
                        )),
                  ),
                ]),
        ),
      );
    });
    return AppReviewIdleGate(
        onIdleBeforeReview: maybeShowWhatsNew, child: layout);
  }
}

/// Premium animated bottom navigation bar.
class _FlixieNavBar extends StatelessWidget {
  const _FlixieNavBar({
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.guest = false,
  });

  final int selectedIndex;
  final bool guest;
  final ValueChanged<int> onDestinationSelected;

  static const _destinations = [
    _NavDest(
        icon: Icons.home_outlined,
        activeIcon: Icons.home_outlined,
        label: 'Home'),
    _NavDest(
      icon: Icons.search,
      activeIcon: Icons.search,
      label: 'Search',
    ),
    _NavDest(
      icon: Icons.bookmark_outline,
      activeIcon: Icons.bookmark,
      label: 'Watchlist',
    ),
    _NavDest(
      icon: Icons.people_outline,
      activeIcon: Icons.people_outline,
      label: 'Social',
    ),
    _NavDest(
      icon: Icons.person_outline,
      activeIcon: Icons.person_outline,
      label: 'Profile',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(12) > 18;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: context.colors.tabBarBackground.withValues(alpha: .98),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children:
                      List.generate(guest ? 3 : _destinations.length, (i) {
                    final dest = guest && i == 2
                        ? const _NavDest(
                            icon: Icons.person_outline,
                            activeIcon: Icons.person_outline,
                            label: 'You')
                        : _destinations[i];
                    final isSelected = i == selectedIndex;
                    return _NavItem(
                      dest: dest,
                      showLabel: !largeText,
                      isSelected: isSelected,
                      onTap: () => onDestinationSelected(i),
                    );
                  }),
                ),
                if (largeText && selectedIndex >= 0)
                  ExcludeSemantics(
                      child: Padding(
                          padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
                          child: Text(
                              guest && selectedIndex == 2
                                  ? 'You'
                                  : _destinations[selectedIndex].label,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: context.colors.textPrimary)))),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavDest {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _NavDest({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.dest,
    required this.isSelected,
    required this.onTap,
    this.showLabel = true,
  });

  final _NavDest dest;
  final bool isSelected;
  final VoidCallback onTap;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: dest.label == 'Social' &&
                (context.watch<ChatUnreadController?>()?.total ?? 0) > 0
            ? 'Social, ${context.watch<ChatUnreadController?>()!.total} unread messages'
            : dest.label,
        onTap: onTap,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: isSelected
                      ? BoxDecoration(
                          color: context.colors.surfaceElevated,
                          borderRadius: BorderRadius.circular(20),
                        )
                      : null,
                  child: Badge(
                    isLabelVisible: dest.label == 'Social' &&
                        (context.watch<ChatUnreadController?>()?.total ?? 0) >
                            0,
                    backgroundColor: const Color(0xFFFFAD66),
                    smallSize: 9,
                    offset: const Offset(3, -3),
                    child: Icon(
                      isSelected ? dest.activeIcon : dest.icon,
                      semanticLabel: dest.label == 'Social' &&
                              (context.watch<ChatUnreadController?>()?.total ??
                                      0) >
                                  0
                          ? 'Social, unread messages'
                          : null,
                      size: 22,
                      color: isSelected
                          ? context.colors.textPrimary
                          : context.colors.light,
                    ),
                  ),
                ),
                if (showLabel) ...[
                  const SizedBox(height: 3),
                  Text(dest.label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected
                              ? context.colors.textPrimary
                              : context.colors.light)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MessagesPage extends StatelessWidget {
  const _MessagesPage();
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
          title: const Text('Messages'),
          leading: BackButton(onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/social');
            }
          })),
      body: const ConversationsHub());
}
