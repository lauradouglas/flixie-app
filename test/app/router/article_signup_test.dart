import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/router/router.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/flixie_picks/data/pick_collection_store.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import '../../features/guest/guest_router_test.dart' show GuestReferrals;
import '../../features/movies/movie_detail_action_flow_test.dart'
    show ActionAnalytics;
import 'watch_invite_startup_test.dart' show InviteAuth;

void main() {
  testWidgets(
      'article selection survives auth and restart before optional setup without completing it',
      (tester) async {
    SharedPreferences.setMockInitialValues({'guest_welcome_seen_v1': true});
    GuestAccess.clear();
    final auth = InviteAuth()..current = AuthStatus.unauthenticated;
    final analytics = ActionAnalytics();
    var router = buildRouter(auth, analytics, GuestReferrals());
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      context = c;
      return const SizedBox();
    })));
    Future<String> parse(String path) async {
      router.go(path);
      return (await router.routeInformationParser
              .parseRouteInformationWithDependencies(
                  router.routeInformationProvider.value, context))
          .uri
          .path;
    }

    expect(await parse('/picks/fictional-film-night/choose'),
        '/picks/fictional-film-night/choose');
    await PickCollectionStore.instance.write({
      'slug': 'fictional-film-night',
      'title': 'Fictional film night',
      'pending': true,
      'rows': {},
      'expires':
          DateTime.now().add(const Duration(hours: 2)).millisecondsSinceEpoch
    });
    auth.current = AuthStatus.authenticated;
    auth.profileNeeded = true;
    expect(await parse('/auth/signup'), '/auth/signup',
        reason: 'required profile creation still precedes return');
    auth.profileNeeded = false;
    auth.acceptedTerms = false;
    expect(await parse('/auth/signup'), '/terms-required');
    auth.acceptedTerms = true;
    expect(
        await parse('/terms-required'), '/picks/fictional-film-night/choose');
    expect(auth.dbUser!.completedSetup, false);
    expect(await parse('/picks/fictional-film-night'),
        '/picks/fictional-film-night');
    router.dispose();
    GuestAccess.clear();
    router = buildRouter(auth, analytics, GuestReferrals());
    expect(await parse('/'), '/picks/fictional-film-night/choose',
        reason: 'durable selection survives OAuth restart');
    expect((await PickCollectionStore.instance.read())!['owner'], 'fixture');
    auth.setup = true;
    GuestAccess.action = 'article-selection';
    GuestAccess.awaitingAccount = true;
    GuestAccess.destination = '/picks/fictional-film-night/choose';
    expect(await parse('/auth/login'), '/picks/fictional-film-night/choose');
    expect(GuestAccess.awaitingAccount, false);
    expect(await parse('/picks'), '/picks',
        reason: 'completed members can keep browsing without a return loop');
    auth.current = AuthStatus.unauthenticated;
    expect(await parse('/'), '/');
    expect(await PickCollectionStore.instance.read(), isNull);
    router.dispose();
    auth.dispose();
    analytics.dispose();
    GuestAccess.clear();
  });
}
