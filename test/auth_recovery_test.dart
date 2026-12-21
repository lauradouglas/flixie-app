import 'package:flixie_app/features/profile/data/notification_service.dart';
import 'package:flixie_app/core/widgets/watchlist_widget_sync.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'support/api_fixture.dart';
import 'package:flixie_app/models/notification.dart';
import 'package:flixie_app/models/friendship.dart';
import 'dart:async';
import 'package:provider/provider.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/core/widgets/library_readiness_gate.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/auth/auth_service.dart';
import 'package:flixie_app/core/auth/auth_prefetch_coordinator.dart';
import 'package:flixie_app/core/auth/auth_prefetch_snapshot.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/watchlist_movie.dart';

class Identity implements fb.User {
  Identity(this.uid);
  @override
  final String uid;
  @override
  String get email => '$uid@example.invalid';
  final calls = <bool>[];
  Future<String?> Function(bool)? token;
  @override
  Future<String?> getIdToken([bool forceRefresh = false]) {
    calls.add(forceRefresh);
    return token?.call(forceRefresh) ?? Future.value('token-$uid');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class Auth extends AuthService {
  // Avoid constructing Firebase in a fixture.
  Auth._() : super(firebaseAuth: Firebase());
  final changes = StreamController<fb.User?>.broadcast(sync: true);
  fb.User? user;
  @override
  Stream<fb.User?> get authStateChanges => changes.stream;
  @override
  fb.User? get currentUser => user;
  void emit(fb.User? value) {
    user = value;
    changes.add(value);
  }

  @override
  Future<void> signOut() async => emit(null);
  @override
  Future<fb.UserCredential> signIn(String email, String password) async {
    emit(user);
    return Credential();
  }
}

class Firebase implements fb.FirebaseAuth {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class Credential implements fb.UserCredential {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class WidgetSyncSpy extends WatchlistWidgetSync {
  final accounts = <String?>[];
  @override
  void sync(User? user) => accounts.add(user?.id);
}

class Prefetch implements AuthPrefetchCoordinator {
  Future<NotificationPage?> Function(String?)? check;
  int calls = 0;
  Future<AuthPrefetchSnapshot> Function(String)? load;
  @override
  Future<AuthPrefetchSnapshot> prefetch(String userId,
      {String region = 'GB',
      Iterable<int> watchlistMovieIds = const [],
      bool includeNotifications = true}) async {
    calls++;
    if (load != null) return load!(userId);
    return const AuthPrefetchSnapshot();
  }

  @override
  Future<int?> fetchUnreadCount(String userId) async => 0;
  @override
  Future<NotificationPage?> fetchNotificationPage(String userId,
      {String? ifNoneMatch}) async {
    if (check != null) return check!(ifNoneMatch);
    return const NotificationPage([], unreadCount: 0);
  }

  @override
  Future<List<FlixieNotification>?> fetchNotifications(String userId) async =>
      [];
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

User profile(String id) => User(
    id: id,
    externalId: id,
    username: id,
    email: '$id@example.invalid',
    iconColorId: 0,
    completedSetup: true,
    darkMode: true);
User libraryProfile(String id) => profile(id).copyWith(
    watchedMovies: [],
    watchedShows: [],
    movieWatchlist: [],
    showWatchlist: [],
    favoriteMovies: [],
    favoriteShows: [],
    favoritePeople: [],
    favoriteGenres: []);

void main() {
  testWidgets(
      'unchanged conditional and full reads skip rebuilds, badges and widget work',
      (tester) async {
    final auth = Auth._();
    final widget = WidgetSyncSpy();
    final badges = <int>[];
    final validators = <String?>[];
    var sender = 'Alice';
    useApiFixture(MockClient((request) async {
      validators.add(request.headers['if-none-match']);
      if (validators.length == 2) return http.Response('', 304);
      return http.Response(
          '{"items":[{"id":"one","userId":"A","type":"FRIEND_REQUEST","message":"Alien","senderUser":{"username":"$sender","profileBadges":["FOUNDER"]}}],"unreadCount":1}',
          200,
          headers: validators.length == 1 ? {'etag': '"first"'} : {});
    }));
    final provider = AuthProvider(auth, MovieService(),
        watchlistWidget: widget,
        badgeWriter: (n) async => badges.add(n),
        prefetchAfterAuth: false,
        profileLoader: (id) async => libraryProfile(id),
        termsStatusLoader: () async => true);
    auth.emit(Identity('A'));
    await tester.pumpAndSettle();
    widget.accounts.clear();
    var changes = 0;
    provider.addListener(() => changes++);
    await provider.refreshNotificationCount(announce: false);
    final original = provider.cachedNotifications;
    await provider.refreshNotificationCount(announce: false);
    await provider.refreshNotificationCount(announce: false);
    await provider.refreshNotificationCount(announce: false);
    expect(validators, [null, '"first"', '"first"', null]);
    expect(provider.cachedNotifications, same(original));
    expect(badges, [1]);
    expect(changes, 1);
    sender = 'Bob';
    await provider.refreshNotificationCount(announce: false);
    expect(provider.cachedNotifications!.single.senderName, 'Bob');
    expect(changes, 2);
    expect(badges, [1]);
    provider.setUnreadNotificationCount(1);
    expect(changes, 2);
    provider.updateCachedNotifications(
        [provider.cachedNotifications!.single.copyWith(read: true)],
        unreadCount: 0);
    expect(changes, 3);
    expect(badges, [1, 0]);
    provider.updateUserList(favoriteMovies: []);
    provider.updateCachedUser(profile('A'));
    expect(widget.accounts, isEmpty);
    provider.updateUserList(showWatchlist: [
      {'showId': 1}
    ]);
    WatchlistMovie save() => WatchlistMovie.fromJson({
          'id': 'save',
          'userId': 'A',
          'movieId': 1,
          'movie': {'id': 1, 'title': 'Alien', 'posterPath': '/alien.jpg'}
        });
    provider.updateUserList(movieWatchlist: [save()]);
    expect(widget.accounts, ['A', 'A']);
    provider.updateDbUser(libraryProfile('A').copyWith(movieWatchlist: [
      save()
    ], showWatchlist: [
      {'showId': 1}
    ]));
    expect(widget.accounts, ['A', 'A']);
    auth.emit(Identity('B'));
    await tester.pumpAndSettle();
    expect(widget.accounts.last, 'B');
    auth.emit(null);
    await tester.pumpAndSettle();
    expect(widget.accounts.last, isNull);
    provider.dispose();
    await auth.changes.close();
  });

  testWidgets(
      'startup defers to the active inbox and discards late prefetch after a read',
      (tester) async {
    final auth = Auth._();
    final pending = Completer<http.Response>();
    var requests = 0;
    useApiFixture(MockClient((request) async {
      if (request.url.path.startsWith('/notifications/user/')) {
        requests++;
        return pending.future;
      }
      return http.Response('[]', 200);
    }));
    final provider = AuthProvider(auth, MovieService(),
        profileLoader: (id) async => profile(id),
        termsStatusLoader: () async => false);
    auth.emit(Identity('A'));
    await tester.pump();
    final inbox = Object();
    provider.setNotificationInboxVisible(inbox, true);
    provider.releaseStartupWarmup('A');
    await tester.pumpAndSettle();
    expect(requests, 0);
    provider.setNotificationInboxVisible(inbox, false);
    auth.emit(Identity('B'));
    await tester.pump();
    provider.releaseStartupWarmup('B');
    await tester.pump();
    expect(requests, 1);
    provider.updateCachedNotifications(const [], unreadCount: 0);
    pending.complete(http.Response('{"items":[],"unreadCount":9}', 200));
    await tester.pumpAndSettle();
    expect(provider.unreadNotificationCount, 0);
    expect(provider.isPrefetching, isFalse);
    provider.dispose();
    await auth.changes.close();
  });

  testWidgets(
      'prefetch validator, 30 second fallback, error backoff and inbox ownership',
      (tester) async {
    final auth = Auth._();
    final validators = <String?>[];
    final latePage = Completer<NotificationPage>();
    final prefetch = Prefetch()
      ..load = (_) async => const AuthPrefetchSnapshot(
          notifications: [],
          notificationETag: '"initial"',
          unreadNotificationCount: 0);
    prefetch.check = (tag) async {
      validators.add(tag);
      if (validators.length <= 2) throw StateError('offline');
      if (validators.length == 4) return latePage.future;
      return null;
    };
    final provider = AuthProvider(auth, MovieService(),
        prefetchCoordinator: prefetch,
        profileLoader: (id) async => profile(id),
        termsStatusLoader: () async => false);
    auth.emit(Identity('A'));
    await tester.pump();
    provider.releaseStartupWarmup('A');
    await tester.pumpAndSettle();
    Future<void> wait(int seconds) => tester.pump(Duration(seconds: seconds));
    await wait(29);
    expect(validators, isEmpty);
    await wait(1);
    expect(validators, ['"initial"']);
    await wait(59);
    expect(validators, hasLength(1));
    await wait(1);
    expect(validators, hasLength(2));
    await wait(119);
    expect(validators, hasLength(2));
    await wait(1);
    expect(validators, hasLength(3));
    await wait(30);
    expect(validators, hasLength(4));
    await wait(60);
    expect(validators, hasLength(4));
    final inbox = Object(), second = Object();
    provider.setNotificationInboxVisible(inbox, true);
    provider.setNotificationInboxVisible(second, true);
    provider.setNotificationInboxVisible(inbox, false);
    latePage.complete(const NotificationPage([], unreadCount: 9));
    await provider.refreshNotificationCount();
    await wait(121);
    expect(validators, hasLength(4));
    expect(provider.unreadNotificationCount, 0);
    provider.setNotificationInboxVisible(second, false);
    await wait(30);
    expect(validators, hasLength(5));
    expect(validators.last, isNull);
    provider.didChangeAppLifecycleState(AppLifecycleState.paused);
    await wait(120);
    expect(validators, hasLength(5));
    provider.dispose();
    await auth.changes.close();
  });

  testWidgets(
      'journey completion refreshes an already-loaded library after a save',
      (tester) async {
    final auth = Auth._();
    var reads = 0;
    final provider = AuthProvider(auth, MovieService(),
        prefetchAfterAuth: false,
        startupProfileLoader: (id) async => profile(id),
        profileLoader: (id) async {
          reads++;
          return libraryProfile(id);
        },
        termsStatusLoader: () async => true);
    addTearDown(() {
      provider.dispose();
      auth.changes.close();
    });
    auth.emit(Identity('one'));
    await tester.pumpAndSettle();
    expect(await provider.ensureLibraryLoaded(), true);
    expect(await provider.ensureLibraryLoaded(), true);
    expect(reads, 1);
    provider.markActivityChanged();
    expect(await provider.refreshLibrary(), true);
    expect(reads, 2);
  });

  testWidgets(
      'startup opens before library; concurrent callers share hydration',
      (tester) async {
    final auth = Auth._();
    final library = Completer<User>();
    var reads = 0;
    final provider = AuthProvider(auth, MovieService(),
        prefetchAfterAuth: false,
        startupProfileLoader: (id) async => profile(id),
        profileLoader: (_) {
          reads++;
          return library.future;
        },
        termsStatusLoader: () async => true);
    addTearDown(() {
      provider.dispose();
      auth.changes.close();
    });
    auth.emit(Identity('one'));
    await tester.pumpAndSettle();
    expect(provider.status, AuthStatus.authenticated);
    expect(provider.libraryReady, false);
    expect(provider.dbUser?.movieWatchlist, isNull);
    expect(reads, 0);
    final first = provider.ensureLibraryLoaded();
    final second = provider.ensureLibraryLoaded();
    expect(reads, 1);
    library.complete(libraryProfile('one'));
    expect(await first, true);
    expect(await second, true);
    expect(provider.libraryReady, true);
    expect(provider.dbUser?.movieWatchlist, isEmpty);
  });

  testWidgets(
      'late library response cannot overwrite another account or an edit',
      (tester) async {
    final auth = Auth._();
    final library = Completer<User>();
    final provider = AuthProvider(auth, MovieService(),
        prefetchAfterAuth: false,
        startupProfileLoader: (id) async => profile(id),
        profileLoader: (_) => library.future,
        termsStatusLoader: () async => true);
    addTearDown(() {
      provider.dispose();
      auth.changes.close();
    });
    auth.emit(Identity('one'));
    await tester.pumpAndSettle();
    final loading = provider.ensureLibraryLoaded();
    auth.emit(Identity('two'));
    await tester.pumpAndSettle();
    library.complete(libraryProfile('one'));
    expect(await loading, false);
    expect(provider.dbUser?.id, 'two');
    expect(provider.libraryReady, false);
  });

  testWidgets(
      'an edit discards the old library and completes background hydration with a fresh read',
      (tester) async {
    final auth = Auth._();
    final library = Completer<User>();
    var reads = 0;
    final provider = AuthProvider(auth, MovieService(),
        prefetchAfterAuth: false,
        startupProfileLoader: (id) async => profile(id),
        profileLoader: (_) {
          reads++;
          return reads == 1
              ? library.future
              : Future.value(libraryProfile('one'));
        },
        termsStatusLoader: () async => true);
    addTearDown(() {
      provider.dispose();
      auth.changes.close();
    });
    auth.emit(Identity('one'));
    await tester.pumpAndSettle();
    final loading = provider.ensureLibraryLoaded();
    provider.updateUserList(movieWatchlist: []);
    library.complete(libraryProfile('one').copyWith(movieWatchlist: [
      const WatchlistMovie(
          id: 'old-alien',
          userId: 'one',
          movieId: 348,
          movie: WatchlistMovieDetails(id: 348, title: 'Alien'))
    ]));
    expect(await loading, true);
    expect(reads, 2);
    expect(provider.libraryReady, true);
    expect(provider.dbUser!.movieWatchlist, isEmpty,
        reason: 'The held response must not restore the removed Alien entry');
    expect(await provider.ensureLibraryLoaded(), true);
  });

  testWidgets(
      'library-dependent screen waits and retries instead of showing empty data',
      (tester) async {
    final auth = Auth._();
    final library = Completer<User>();
    var reads = 0;
    final provider = AuthProvider(auth, MovieService(),
        prefetchAfterAuth: false,
        startupProfileLoader: (id) async => profile(id),
        profileLoader: (_) {
          reads++;
          return reads == 1
              ? Future.error(StateError('offline'))
              : library.future;
        },
        termsStatusLoader: () async => true);
    addTearDown(() {
      provider.dispose();
      auth.changes.close();
    });
    auth.emit(Identity('one'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: provider,
        child: MaterialApp(
            home: LibraryReadinessGate(
                requiredForRoute: true,
                onHome: () {},
                child: const Text('Library screen')))));
    await tester.pump();
    await tester.pump();
    expect(find.text('Library screen'), findsNothing);
    expect(find.text('Couldn’t load your library.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pump();
    library.complete(libraryProfile('one'));
    await tester.pumpAndSettle();
    expect(find.text('Library screen'), findsOneWidget);
    expect(reads, 2);
  });

  testWidgets('profile and consent start together but routing waits for both',
      (tester) async {
    final auth = Auth._();
    final profileGate = Completer<User>();
    final termsGate = Completer<bool>();
    var profileStarted = false, termsStarted = false;
    final provider = AuthProvider(auth, MovieService(),
        prefetchAfterAuth: false,
        prefetchCoordinator: Prefetch(), profileLoader: (_) {
      profileStarted = true;
      return profileGate.future;
    }, termsStatusLoader: () {
      termsStarted = true;
      return termsGate.future;
    });
    addTearDown(() {
      provider.dispose();
      auth.changes.close();
    });
    auth.emit(Identity('one'));
    await tester.pump();
    expect(profileStarted, true);
    expect(termsStarted, true);
    profileGate.complete(profile('one'));
    await tester.pump();
    expect(provider.status, AuthStatus.unknown);
    expect(provider.termsVerified, false);
    termsGate.complete(true);
    await tester.pumpAndSettle();
    expect(provider.status, AuthStatus.authenticated);
    expect(provider.termsVerified, true);
  });

  testWidgets(
      'initial foreground and inactive interruptions reuse the startup profile without invalidating Home',
      (tester) async {
    final auth = Auth._();
    final identity = Identity('one');
    var profiles = 0;
    final provider = AuthProvider(auth, MovieService(),
        prefetchAfterAuth: false,
        prefetchCoordinator: Prefetch(),
        termsStatusLoader: () async => true,
        profileLoader: (id) async {
          profiles++;
          return profile(id);
        });
    addTearDown(() {
      provider.dispose();
      auth.changes.close();
    });
    auth.emit(identity);
    await tester.pumpAndSettle();
    final version = provider.activityVersion;
    provider.didChangeAppLifecycleState(AppLifecycleState.resumed);
    provider.didChangeAppLifecycleState(AppLifecycleState.inactive);
    provider.didChangeAppLifecycleState(AppLifecycleState.resumed);
    provider.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(profiles, 1);
    expect(identity.calls, [false]);
    expect(provider.activityVersion, version);
    expect(provider.dbUser?.id, 'one');
    await provider.retrySession();
    expect(profiles, 2, reason: 'explicit retry still forces a fresh profile');
    provider.didChangeAppLifecycleState(AppLifecycleState.paused);
  });

  for (final background in [
    AppLifecycleState.hidden,
    AppLifecycleState.paused
  ]) {
    testWidgets('real $background return refreshes profile and Home once',
        (tester) async {
      final auth = Auth._();
      var profiles = 0;
      final provider = AuthProvider(auth, MovieService(),
          prefetchAfterAuth: false,
          prefetchCoordinator: Prefetch(),
          termsStatusLoader: () async => true,
          profileLoader: (id) async {
            profiles++;
            return profile(id);
          });
      addTearDown(() {
        provider.dispose();
        auth.changes.close();
      });
      auth.emit(Identity('one'));
      await tester.pumpAndSettle();
      final version = provider.activityVersion;
      provider.didChangeAppLifecycleState(AppLifecycleState.resumed);
      provider.didChangeAppLifecycleState(AppLifecycleState.inactive);
      provider.didChangeAppLifecycleState(background);
      provider.didChangeAppLifecycleState(AppLifecycleState.inactive);
      provider.didChangeAppLifecycleState(AppLifecycleState.resumed);
      provider.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(profiles, 2);
      expect(provider.activityVersion, version + 1);
      expect(provider.activityIncludesRefreshedProfile, isTrue);
      provider.didChangeAppLifecycleState(AppLifecycleState.paused);
    });
  }

  testWidgets(
      'background return during startup terms resolution shares restoration',
      (tester) async {
    final auth = Auth._();
    final identity = Identity('one');
    final terms = Completer<bool>();
    var profiles = 0;
    final provider = AuthProvider(auth, MovieService(),
        prefetchAfterAuth: false,
        prefetchCoordinator: Prefetch(),
        termsStatusLoader: () => terms.future,
        profileLoader: (id) async {
          profiles++;
          return profile(id);
        });
    addTearDown(() {
      provider.dispose();
      auth.changes.close();
    });
    auth.emit(identity);
    await tester.pump();
    expect(provider.dbUser?.id, 'one');
    expect(provider.status, AuthStatus.unknown);
    provider.didChangeAppLifecycleState(AppLifecycleState.paused);
    provider.didChangeAppLifecycleState(AppLifecycleState.resumed);
    final joining = provider.handleAppResumed();
    terms.complete(true);
    await tester.pumpAndSettle();
    await joining;
    expect(profiles, 1);
    expect(identity.calls, [false]);
    expect(provider.status, AuthStatus.authenticated);
    expect(provider.termsVerified, isTrue);
  });

  testWidgets('first foreground still retries a failed startup profile',
      (tester) async {
    final auth = Auth._();
    var offline = true;
    var profiles = 0;
    final provider = AuthProvider(auth, MovieService(),
        prefetchAfterAuth: false,
        prefetchCoordinator: Prefetch(),
        termsStatusLoader: () async => true,
        profileLoader: (id) async {
          profiles++;
          if (offline) throw StateError('offline');
          return profile(id);
        });
    addTearDown(() {
      provider.dispose();
      auth.changes.close();
    });
    auth.emit(Identity('one'));
    await tester.pump();
    expect(provider.recoveryError, isNotNull);
    offline = false;
    provider.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(profiles, 2);
    expect(provider.recoveryError, isNull);
    expect(provider.status, AuthStatus.authenticated);
  });

  testWidgets('idle logout schedules navigation without a user gesture',
      (tester) async {
    final auth = Auth._();
    final provider = AuthProvider(auth, MovieService(),
        prefetchAfterAuth: false,
        profileLoader: (_) async => profile('one'),
        termsStatusLoader: () async => true);
    addTearDown(() {
      provider.dispose();
      auth.changes.close();
    });
    auth.emit(Identity('one'));
    await tester.pumpAndSettle();
    expect(provider.status, AuthStatus.authenticated);
    expect(provider.activityIncludesRefreshedProfile, isTrue);
    provider.markActivityChanged();
    expect(provider.activityIncludesRefreshedProfile, isFalse);
    expect(tester.binding.hasScheduledFrame, isFalse);

    final routedStatuses = <AuthStatus>[];
    provider.authStatusListenable.addListener(() {
      routedStatuses.add(provider.status);
    });
    await provider.signOut();
    expect(provider.status, AuthStatus.unauthenticated);
    expect(provider.dbUser, isNull);
    expect(provider.termsVerified, isFalse);
    expect(tester.binding.hasScheduledFrame, isTrue,
        reason: 'logout must request its own frame on an idle screen');
    await tester.pumpAndSettle();
    expect(routedStatuses, contains(AuthStatus.unauthenticated));
  });

  for (final accepted in [true, false]) {
    testWidgets('login resolves terms before routing: accepted=$accepted',
        (tester) async {
      final auth = Auth._();
      final terms = Completer<bool>();
      final provider = AuthProvider(auth, MovieService(),
          prefetchAfterAuth: false,
          profileLoader: (_) async => profile('one'),
          termsStatusLoader: () => terms.future);
      addTearDown(() {
        provider.dispose();
        auth.changes.close();
      });
      auth.emit(Identity('one'));
      await tester.pump();
      expect(provider.dbUser, isNotNull);
      expect(provider.status, AuthStatus.unknown);
      terms.complete(accepted);
      await tester.pump();
      expect(provider.status, AuthStatus.authenticated);
      expect(provider.termsVerified, accepted);
    });
  }

  testWidgets('sign-in/restoration share profile work and reuse a valid token',
      (tester) async {
    final auth = Auth._();
    final identity = Identity('one');
    auth.user = identity;
    var profiles = 0;
    final held = Completer<User?>();
    final prefetch = Prefetch();
    final provider = AuthProvider(auth, MovieService(),
        prefetchAfterAuth: false,
        prefetchCoordinator: prefetch, profileLoader: (_) {
      profiles++;
      return held.future;
    });
    addTearDown(() {
      provider.dispose();
      auth.changes.close();
    });
    final signingIn = provider.signIn('one@example.invalid', 'password');
    await tester.pump();
    expect(identity.calls, [false]);
    expect(profiles, 1);
    expect(provider.status, AuthStatus.unknown);
    held.complete(profile('one'));
    await tester.pump();
    await signingIn;
    expect(provider.status, AuthStatus.authenticated);
    auth.emit(identity);
    await tester.pump();
    expect(profiles, 1);
    expect(identity.calls, [false]);
  });
  testWidgets(
      'hung resume is bounded, keeps data, retries offline failure and recovers',
      (tester) async {
    final auth = Auth._();
    final identity = Identity('one');
    final prefetch = Prefetch();
    var failProfile = false;
    var profiles = 0;
    final provider = AuthProvider(auth, MovieService(),
        prefetchAfterAuth: false,
        prefetchCoordinator: prefetch, profileLoader: (_) async {
      profiles++;
      if (failProfile) throw StateError('offline');
      return profile('one');
    });
    addTearDown(() {
      provider.dispose();
      auth.changes.close();
    });
    auth.emit(identity);
    await tester.pump();
    final held = Completer<String?>();
    identity.token = (_) => held.future;
    provider.didChangeAppLifecycleState(AppLifecycleState.paused);
    provider.didChangeAppLifecycleState(AppLifecycleState.resumed);
    final overlapping = provider.handleAppResumed(force: true);
    await tester.pump();
    expect(identity.calls.length, 2);
    await tester.pump(const Duration(seconds: 8));
    await tester.pump();
    await overlapping;
    expect(provider.recoveryError, isNull,
        reason: 'background recovery stays quiet while retrying saved content');
    expect(provider.dbUser?.id, 'one');
    expect(provider.status, AuthStatus.authenticated);
    identity.token = (_) async => 'reconnected';
    failProfile = true;
    for (final delay in [5, 15]) {
      await tester.pump(Duration(seconds: delay));
      expect(provider.recoveryError, isNull);
    }
    await tester.pump(const Duration(seconds: 30));
    expect(provider.recoveryError, isNotNull,
        reason: 'exhausted recovery offers an explicit retry');
    failProfile = false;
    await provider.retrySession();
    expect(provider.recoveryError, isNull);
    expect(ApiClient.getToken(), 'reconnected');
    final count = profiles;
    await provider.handleAppResumed();
    expect(profiles, count);
    held.complete('late-token');
    await tester.pump();
    expect(ApiClient.getToken(), 'reconnected');
    expect(prefetch.calls, 0, reason: 'resume does not restart broad prefetch');
    provider.didChangeAppLifecycleState(AppLifecycleState.paused);
  });
  testWidgets(
      'temporary startup failure remains recoverable and scheduled retry works',
      (tester) async {
    final auth = Auth._();
    final identity = Identity('one');
    var fail = true;
    final provider = AuthProvider(auth, MovieService(),
        prefetchAfterAuth: false, profileLoader: (_) async {
      if (fail) throw StateError('offline');
      return profile('one');
    });
    addTearDown(() {
      provider.dispose();
      auth.changes.close();
    });
    auth.emit(identity);
    await tester.pump();
    expect(provider.status, AuthStatus.unknown);
    expect(provider.recoveryError, isNotNull);
    fail = false;
    await tester.pump(const Duration(seconds: 5));
    expect(provider.status, AuthStatus.authenticated);
    expect(provider.recoveryError, isNull);
  });
  testWidgets(
      'account changes and logout invalidate pending token/profile loads',
      (tester) async {
    final auth = Auth._();
    final first = Identity('first');
    final second = Identity('second');
    final held = Completer<User?>();
    final provider = AuthProvider(auth, MovieService(),
        prefetchAfterAuth: false,
        profileLoader: (id) =>
            id == 'first' ? held.future : Future.value(profile(id)));
    addTearDown(() {
      provider.dispose();
      auth.changes.close();
    });
    auth.emit(first);
    await tester.pump();
    auth.emit(second);
    await tester.pump();
    expect(provider.dbUser?.id, 'second');
    held.complete(profile('first'));
    await tester.pump();
    expect(provider.dbUser?.id, 'second');
    final token = Completer<String?>();
    second.token = (_) => token.future;
    final resume = provider.handleAppResumed();
    await tester.pump();
    await provider.signOut();
    token.complete('obsolete');
    await tester.pump();
    await resume;
    expect(provider.status, AuthStatus.unauthenticated);
    expect(provider.dbUser, isNull);
    expect(ApiClient.getToken(), isNull);
  });

  testWidgets(
      'known invalid Firebase session signs out instead of retrying forever',
      (tester) async {
    final auth = Auth._();
    final identity = Identity('invalid');
    final provider = AuthProvider(auth, MovieService(),
        prefetchAfterAuth: false, profileLoader: (id) async => profile(id));
    auth.emit(identity);
    await tester.pump();
    identity.token =
        (_) async => throw fb.FirebaseAuthException(code: 'user-disabled');
    await provider.handleAppResumed();
    expect(provider.status, AuthStatus.unauthenticated);
    expect(ApiClient.getToken(), isNull);
    provider.dispose();
    await auth.changes.close();
    await tester.pump();
  });
  testWidgets(
      'restored-session token and profile phases match controlled baseline',
      (tester) async {
    // Original restored-session token/profile sequence, with a valid cached
    // token available. Times are virtual mock delays, not Flutter performance.
    final baselineIdentity = Identity('baseline');
    baselineIdentity.token = (force) =>
        Future.delayed(Duration(milliseconds: force ? 300 : 10), () => 'token');
    var beforeReady = false;
    final before = () async {
      await baselineIdentity
          .getIdToken(true)
          .timeout(const Duration(seconds: 8));
      await Future<void>.delayed(const Duration(milliseconds: 200));
      beforeReady = true;
    }();
    final auth = Auth._();
    final identity = Identity('measured');
    identity.token = baselineIdentity.token;
    var profileCalls = 0;
    final provider = AuthProvider(auth, MovieService(),
        prefetchAfterAuth: false, profileLoader: (id) async {
      profileCalls++;
      await Future<void>.delayed(const Duration(milliseconds: 200));
      return profile(id);
    });
    auth.emit(identity);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 10));
    expect(profileCalls, 1);
    await tester.pump(const Duration(milliseconds: 200));
    expect(provider.status, AuthStatus.authenticated);
    expect(beforeReady, false);
    await tester.pump(const Duration(milliseconds: 90));
    await tester.pump(const Duration(milliseconds: 200));
    await before;
    expect(beforeReady, true);
    expect(identity.calls, [false]);
    expect(baselineIdentity.calls, [true]);
    provider.dispose();
    await auth.changes.close();
    await tester.pump();
  });
  testWidgets(
      'nonessential prefetch waits for foreground data and ignores another account',
      (tester) async {
    final auth = Auth._();
    final prefetch = Prefetch();
    final provider = AuthProvider(auth, MovieService(),
        prefetchCoordinator: prefetch,
        profileLoader: (id) async => profile(id),
        termsStatusLoader: () async => true);
    auth.emit(Identity('warmup'));
    await tester.pump();
    expect(prefetch.calls, 0);
    provider.releaseStartupWarmup('other-account');
    expect(prefetch.calls, 0);
    provider.releaseStartupWarmup('warmup');
    await tester.pump();
    expect(prefetch.calls, 1);
    provider.dispose();
    await auth.changes.close();
  });

  testWidgets(
      'a direct link without Home eventually starts background prefetch',
      (tester) async {
    final auth = Auth._();
    final prefetch = Prefetch();
    final provider = AuthProvider(auth, MovieService(),
        prefetchCoordinator: prefetch,
        profileLoader: (id) async => profile(id),
        termsStatusLoader: () async => true);
    auth.emit(Identity('direct-link'));
    await tester.pump();
    expect(prefetch.calls, 0);
    await tester.pump(const Duration(seconds: 12));
    expect(prefetch.calls, 1);
    provider.dispose();
    await auth.changes.close();
  });

  testWidgets('late prefetch cannot restore another account’s data',
      (tester) async {
    final auth = Auth._();
    final old = Completer<AuthPrefetchSnapshot>();
    final prefetch = Prefetch()
      ..load = (id) => id == 'A'
          ? old.future
          : Future.value(const AuthPrefetchSnapshot(
              trending: [MovieShort(id: 2, name: 'B')]));
    final provider = AuthProvider(auth, MovieService(),
        prefetchCoordinator: prefetch,
        profileLoader: (id) async => profile(id));
    auth.emit(Identity('A'));
    await tester.pump();
    provider.releaseStartupWarmup('A');
    auth.emit(Identity('B'));
    await tester.pump();
    provider.releaseStartupWarmup('B');
    await tester.pump();
    expect(provider.cachedTrending?.single.id, 2);
    old.complete(
        const AuthPrefetchSnapshot(trending: [MovieShort(id: 1, name: 'A')]));
    await tester.pump();
    expect(provider.cachedTrending?.single.id, 2);
    expect(provider.isPrefetching, false);
    provider.dispose();
    await auth.changes.close();
    await tester.pump();
  });
  testWidgets(
      'saved activity invalidates prefetched profile ratings before notifying',
      (tester) async {
    final auth = Auth._();
    final prefetch = Prefetch()
      ..load = (_) async => const AuthPrefetchSnapshot(ratings: []);
    final provider = AuthProvider(auth, MovieService(),
        prefetchCoordinator: prefetch,
        profileLoader: (id) async => profile(id));
    auth.emit(Identity('ratings-user'));
    await tester.pump();
    provider.releaseStartupWarmup('ratings-user');
    await tester.pump();
    expect(provider.cachedRatings, isNotNull);
    final before = provider.activityVersion;
    var notified = false;
    provider.addListener(() {
      notified = true;
      expect(provider.cachedRatings, isNull);
    });
    provider.markActivityChanged();
    expect(notified, isTrue);
    expect(provider.activityVersion, before + 1);
    provider.dispose();
    await auth.changes.close();
    await tester.pump();
  });
  testWidgets(
      'background cancels offline startup retry; foreground restores it',
      (tester) async {
    final auth = Auth._();
    final identity = Identity('one');
    var offline = true;
    var profiles = 0;
    final provider = AuthProvider(auth, MovieService(),
        prefetchAfterAuth: false,
        termsStatusLoader: () async => true,
        profileLoader: (id) async {
          profiles++;
          if (offline) throw StateError('offline');
          return profile(id);
        });
    auth.emit(identity);
    await tester.pump();
    expect(provider.status, AuthStatus.unknown);
    expect(provider.recoveryError, isNotNull);
    provider.didChangeAppLifecycleState(AppLifecycleState.paused);
    offline = false;
    await tester.pump(const Duration(seconds: 60));
    expect(profiles, 1);
    provider.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(profiles, 2);
    expect(provider.status, AuthStatus.authenticated);
    expect(provider.recoveryError, isNull);
    provider.dispose();
    await auth.changes.close();
  });

  testWidgets(
      'manual retry bypasses resume throttle and publishes refreshed profile',
      (tester) async {
    final auth = Auth._();
    var profiles = 0;
    final provider = AuthProvider(auth, MovieService(),
        prefetchAfterAuth: false,
        prefetchCoordinator: Prefetch(),
        termsStatusLoader: () async => true,
        profileLoader: (id) async {
          profiles++;
          return profile(id);
        });
    auth.emit(Identity('one'));
    await tester.pumpAndSettle();
    await provider.handleAppResumed();
    final version = provider.activityVersion;
    expect(provider.activityIncludesRefreshedProfile, isTrue);
    expect(profiles, 2);
    await provider.handleAppResumed();
    expect(profiles, 2);
    await provider.retrySession();
    expect(profiles, 3);
    expect(provider.activityVersion, version + 1);
    expect(provider.activityIncludesRefreshedProfile, isTrue);
    expect(provider.status, AuthStatus.authenticated);
    provider.dispose();
    await auth.changes.close();
    await tester.pump();
  });

  testWidgets('missing initial auth event reaches a retry state',
      (tester) async {
    final auth = Auth._();
    final provider =
        AuthProvider(auth, MovieService(), prefetchAfterAuth: false);
    await tester.pump(const Duration(seconds: 8));
    expect(provider.status, AuthStatus.unknown);
    expect(provider.recoveryError, isNotNull);
    provider.dispose();
    await auth.changes.close();
    await tester.pump();
  });
  for (final transition in ['switch', 'logout', 'dispose']) {
    testWidgets('account cache facade clears all sections on $transition',
        (tester) async {
      final auth = Auth._();
      final provider = AuthProvider(auth, MovieService(),
          prefetchAfterAuth: false,
          profileLoader: (id) async => profile(id),
          termsStatusLoader: () async => true);
      auth.emit(Identity('robin'));
      await tester.pumpAndSettle();
      provider.updateCachedReviews([]);
      provider.updateCachedSocialData(
          friends: const FriendsData(
              friendships: [], pendingFriends: [], requestedFriends: []),
          activity: [],
          groups: []);
      provider.updateCachedMovieLists([]);
      provider.updateCachedWatchRequests([]);
      provider.updateCachedUserWatchProviderIds([8]);
      provider.updateCachedNotifications(const [
        FlixieNotification(
            id: 'same-id',
            userId: 'robin',
            type: FlixieNotification.friendRequest,
            message: 'Fixture',
            read: false)
      ]);
      expect(provider.unreadNotificationCount, 1);
      provider.removeCachedNotification('same-id');
      if (transition == 'switch') {
        auth.emit(Identity('sam'));
        await tester.pumpAndSettle();
      } else if (transition == 'logout') {
        await provider.signOut();
        await tester.pumpAndSettle();
      } else {
        provider.dispose();
      }
      expect([
        provider.cachedFriendsActivity,
        provider.cachedFriends,
        provider.cachedGroups,
        provider.cachedReviews,
        provider.cachedMovieLists,
        provider.cachedNotifications,
        provider.cachedWatchRequests,
        provider.cachedUserWatchProviderIds
      ], everyElement(isNull));
      expect(provider.cachedWatchProvidersByMovieId, isEmpty);
      expect(provider.unreadNotificationCount, 0);
      if (transition == 'switch') {
        provider.updateCachedNotifications(const [
          FlixieNotification(
              id: 'same-id',
              userId: 'sam',
              type: FlixieNotification.friendRequest,
              message: 'Fixture',
              read: false)
        ]);
        expect(provider.cachedNotifications!.single.userId, 'sam');
        expect(provider.unreadNotificationCount, 1);
      }
      if (transition != 'dispose') provider.dispose();
      await auth.changes.close();
      await tester.pump();
    });
  }
}
