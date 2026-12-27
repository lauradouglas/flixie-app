import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol_finders/patrol_finders.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/features/movies/presentation/widgets/watch_request_sheet.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/models/user.dart';
import '../../test/support/watchlist_auth.dart';
import '../../test/support/unified_plan_fixture.dart';
import 'package:flixie_app/features/watch_plans/models/unified_watch_plan.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'runtime_database_fixture.dart';

class NativePlanFixture extends UnifiedPlanFixtureService {
  Completer<UnifiedWatchPlan>? writeGate;
  final searches = <String>[];
  final userReads = <String>[];
  @override
  Future<List<MovieShort>> searchMovies(String query) async {
    searches.add(query);
    return const [
      MovieShort(id: 348, name: 'Alien'),
      MovieShort(id: 1368337, name: 'The Odyssey')
    ];
  }

  @override
  Future<List<WatchProvider>> userProviders(String id) async {
    userReads.add(id);
    return [];
  }

  @override
  Future<UnifiedWatchPlan> create(Map<String, dynamic> draft) async {
    final saved = await super.create(draft);
    return writeGate == null ? saved : await writeGate!.future;
  }
}

class ComposerAuth extends TestAuth {
  String viewer = 'viewer';
  @override
  User get dbUser => super.dbUser.copyWith(id: viewer);
  void switchAccount() {
    viewer = 'new-viewer';
    notifyListeners();
  }
}

class FailingComposerAnalytics extends AnalyticsController {
  FailingComposerAnalytics()
      : super(
            backend: RuntimeAnalyticsBackend(),
            consentStore: RuntimeAnalyticsConsentStore());
  @override
  Future<void> logEvent(String name, [Map<String, Object>? parameters]) async {
    if (name == 'watch_plan_created') throw StateError('Tracking unavailable');
  }
}

Future<void> composerTap(PatrolTester $, String text) async {
  final label = find
      .byWidgetPredicate((widget) => widget is Text && widget.data == text)
      .first;
  final buttons = find.ancestor(
      of: label,
      matching: find.byWidgetPredicate((w) => w is ButtonStyleButton));
  final tiles = find.ancestor(of: label, matching: find.byType(InkWell));
  final target = buttons.evaluate().isNotEmpty
      ? buttons.first
      : tiles.evaluate().isNotEmpty
          ? tiles.first
          : label;
  await Scrollable.ensureVisible($.tester.element(target), alignment: .5);
  await $.pumpAndSettle();
  expect(target.hitTestable(), findsOneWidget,
      reason: '$text must accept input');
  await $.tester.tap(target);
  await $.pumpAndSettle();
}

Future<void> openComposer(PatrolTester $, NativePlanFixture fixture,
    {ComposerAuth? auth,
    bool group = false,
    double scale = 1,
    VoidCallback? success,
    VoidCallback? error,
    bool failingAnalytics = false,
    bool empty = false}) async {
  final viewer = auth ?? ComposerAuth();
  addTearDown(viewer.dispose);
  final analytics = FailingComposerAnalytics();
  addTearDown(analytics.dispose);
  final home = Scaffold(
      body: Builder(
          builder: (context) => Center(
                  child: FilledButton(
                child: const Text('Create plan'),
                onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    useRootNavigator: true,
                    useSafeArea: true,
                    isScrollControlled: true,
                    builder: (_) => MovieWatchRequestSheet(
                        movieId: empty ? null : 348,
                        movieTitle: empty ? null : 'Alien',
                        requesterId: 'viewer',
                        friends: const [],
                        service: fixture,
                        initialGroupMode: group,
                        initialGroupId: group ? 'club' : null,
                        onSuccess: success ?? () {},
                        onError: error ?? () {})),
              ))));
  await $.pumpWidgetAndSettle(MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: viewer),
        if (failingAnalytics)
          ChangeNotifierProvider<AnalyticsController>.value(value: analytics),
      ],
      child: MaterialApp(
          theme: AppTheme.darkTheme,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!),
          home: home)));
  await composerTap($, 'Create plan');
}

Future<void> chooseFriend(PatrolTester $, String name) async {
  await composerTap($, 'Just me');
  await composerTap($, 'Friends');
  await composerTap($, name);
  await composerTap($, 'Continue with $name');
}

Future<void> chooseSolo(PatrolTester $) async {
  await composerTap($, 'Just me');
  await composerTap($, 'Continue');
}

void watchComposerJourneys(
    void Function(String, Future<void> Function(PatrolTester)) register) {
  for (final group in [false, true]) {
    register(
        'unified composer ${group ? 'group' : 'friend'} retains a failed dated draft and retries once',
        ($) async {
      final api = NativePlanFixture()..failSave = true;
      var successes = 0, errors = 0;
      await openComposer($, api,
          group: group, success: () => successes++, error: () => errors++);
      if (!group) await chooseFriend($, 'Robin');
      await composerTap($, 'Date to decide');
      await composerTap($, 'A date');
      await composerTap($, 'Done');
      final send = group ? 'Send 3 invitations' : 'Invite Robin';
      await composerTap($, send);
      expect(successes, 0);
      expect(find.textContaining('Fixture save unavailable'), findsOneWidget);
      expect(find.byType(MovieWatchRequestSheet), findsOneWidget);
      api.failSave = false;
      await composerTap($, send);
      expect(successes, 1);
      expect(errors, 0);
      expect(find.byType(MovieWatchRequestSheet), findsNothing);
      expect(api.creates.length, 2);
      expect(api.creates.first['id'], api.creates.last['id']);
      expect(api.creates.last['friendIds'], group ? [] : ['robin']);
      expect(api.creates.last['groupId'], group ? 'club' : null);
      expect(api.creates.last['movies'], [348]);
      expect((api.creates.last['schedule'] as Map)['dateOnly'], true);
    });
  }
  register('empty composer searches and saves the chosen cinema film',
      ($) async {
    final api = NativePlanFixture();
    await openComposer($, api, empty: true);
    await composerTap($, 'Just me');
    await composerTap($, 'Choose a film');
    await $.tester.enterText(find.byType(TextField).last, 'Odyssey');
    FocusManager.instance.primaryFocus?.unfocus();
    await $.pumpAndSettle();
    await composerTap($, 'The Odyssey');
    await composerTap($, 'Save my plan');
    expect(api.searches, ['Odyssey']);
    expect(api.creates.single['movies'], [1368337]);
    expect(find.byType(MovieWatchRequestSheet), findsNothing);
  });
  register('composer excludes an existing film and saves multiple film options',
      ($) async {
    final api = NativePlanFixture();
    await openComposer($, api);
    await chooseSolo($);
    await composerTap($, 'Add film option');
    await $.tester.enterText(find.byType(TextField).last, 'Odyssey');
    FocusManager.instance.primaryFocus?.unfocus();
    await $.pumpAndSettle();
    await composerTap($, 'The Odyssey');
    await composerTap($, 'Save my plan');
    expect(api.creates.single['movies'], [348, 1368337]);
  });
  register(
      'account change removes composer and nested schedule without a write',
      ($) async {
    final api = NativePlanFixture(), auth = ComposerAuth();
    await openComposer($, api, auth: auth);
    await chooseSolo($);
    await composerTap($, 'Date to decide');
    expect(find.byType(BottomSheet), findsNWidgets(2));
    auth.switchAccount();
    await $.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(api.creates, isEmpty);
    expect($.tester.takeException(), isNull);
  });
  register('confirmed save survives analytics failure', ($) async {
    final api = NativePlanFixture();
    var successes = 0, errors = 0;
    await openComposer($, api,
        failingAnalytics: true,
        success: () => successes++,
        error: () => errors++);
    await chooseSolo($);
    await composerTap($, 'Save my plan');
    expect(successes, 1);
    expect(errors, 0);
    expect(api.creates.length, 1);
    expect(find.byType(MovieWatchRequestSheet), findsNothing);
  });
  register(
      'people search preserves personal borders and never reads friends private providers',
      ($) async {
    final api = NativePlanFixture();
    await openComposer($, api);
    await composerTap($, 'Just me');
    await composerTap($, 'Friends');
    expect(
        $.tester
            .widgetList<ProfileAvatarView>(find.byType(ProfileAvatarView))
            .any((v) => v.profileBadges.contains('EARLY_ADOPTER')),
        true);
    await $.tester.enterText(find.byType(TextField).last, 'Ellis');
    FocusManager.instance.primaryFocus?.unfocus();
    await $.pumpAndSettle();
    expect(find.text('Robin'), findsNothing);
    await composerTap($, 'Ellis');
    await composerTap($, 'Continue with Ellis');
    await composerTap($, 'Ellis');
    await composerTap($, 'A group');
    await composerTap($, 'Film Club');
    await composerTap($, 'Done');
    expect(find.text('Film Club'), findsOneWidget);
    expect(api.userReads, isEmpty);
    expect(api.creates, isEmpty);
  });
  register('late save after account change cannot call old callbacks',
      ($) async {
    final api = NativePlanFixture()..writeGate = Completer<UnifiedWatchPlan>();
    final auth = ComposerAuth();
    var callbacks = 0;
    await openComposer($, api,
        auth: auth, success: () => callbacks++, error: () => callbacks++);
    await chooseSolo($);
    await $.tester.tap(find.text('Save my plan'));
    await $.pump();
    auth.switchAccount();
    await $.pumpAndSettle();
    api.writeGate!.complete(api.value);
    await $.pumpAndSettle();
    expect(callbacks, 0);
    expect(api.creates.length, 1);
    expect(find.byType(BottomSheet), findsNothing);
  });
}
