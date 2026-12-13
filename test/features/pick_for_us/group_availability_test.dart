import 'package:cached_network_image/cached_network_image.dart';
import 'package:flixie_app/features/pick_for_us/widgets/pick_group_viewer_row.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/features/pick_for_us/widgets/pick_services_card.dart';
import 'package:flixie_app/models/watch_provider.dart';
import '../../pick_for_us_test.dart' show FakePickService;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/group_member.dart';
import 'package:flixie_app/features/pick_for_us/models/pick_for_us_result.dart';
import 'package:flixie_app/features/pick_for_us/domain/group_availability.dart';
import 'package:flixie_app/features/pick_for_us/widgets/pick_group_availability.dart';

final viewers = List.generate(
    12,
    (i) => PickViewerAvailability(
            'person-$i', i < 9 ? 'GB' : 'US', 'checked', const [
          'Netflix'
        ], providerOffers: const [
          PickProviderOption(8, 'Netflix', 'subscription')
        ]));
final members = List.generate(
    12,
    (i) => GroupMember(
        groupId: 'fixture',
        memberId: 'person-$i',
        role: 'MEMBER',
        inviteStatus: 'ACCEPTED',
        username: 'Member $i',
        profileBadges: i == 1 ? ['FOUNDER'] : []));

Future<void> groupAvailabilityJourney(WidgetTester tester) async {
  int reads = 0;
  await tester.pumpWidget(MaterialApp(
      theme: AppTheme.darkTheme,
      home: Scaffold(
          body: PickGroupAvailability(
              viewers: viewers,
              groupName: 'Weekend group',
              userId: 'person-0',
              rule: 'common_provider',
              loadMembers: () async {
                reads++;
                return members;
              }))));
  expect(reads, 0);
  expect(find.text('All 12 checked'), findsOneWidget);
  expect(find.text('Member 1'), findsNothing);
  await tester.tap(find.text('View everyone (12)'));
  await tester.pumpAndSettle();
  expect(reads, 1);
  expect(
      tester
          .widgetList<ProfileAvatarView>(find.byType(ProfileAvatarView))
          .any((avatar) => avatar.profileBadges.contains('FOUNDER')),
      isTrue);
  expect(find.text('Member 1'), findsOneWidget);
  await tester.tap(find.text('US 3'));
  await tester.pumpAndSettle();
  expect(find.text('Member 1'), findsNothing);
  expect(find.text('Member 10'), findsOneWidget);
  await tester.enterText(find.byType(TextField), 'Member 11');
  await tester.pumpAndSettle();
  expect(find.text('Member 10'), findsNothing);
  expect(
      find
          .text('Member 11', skipOffstage: true)
          .evaluate()
          .where((e) => e.widget is Text)
          .length,
      1);
  await tester.tap(find.text('Done'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('View everyone (12)'));
  await tester.pumpAndSettle();
  expect(reads, 1);
  expect(find.text('Member 1'), findsOneWidget);
  expect(tester.takeException(), isNull);
}

class ProviderReads extends FakePickService {
  int reads = 0;
  @override
  Future<List<WatchProvider>> providers(String id) async {
    reads++;
    return [];
  }
}

void main() {
  testWidgets(
      'existing offer IDs resolve icons and access sits below country on the right',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SizedBox(
                width: 420,
                child: PickGroupViewerRow(
                  viewer: viewers.first,
                  name: 'You',
                  avatar: const SizedBox(width: 36, height: 36),
                  providerLogos: Future.value({8: '/netflix-fixture.png'}),
                )))));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<CachedNetworkImage>(find.byType(CachedNetworkImage))
            .imageUrl,
        'https://image.tmdb.org/t/p/w92/netflix-fixture.png');
    final country = tester.getRect(find.text('UK'));
    final access = tester.getRect(find.text('Can watch'));
    expect(access.top, greaterThan(country.bottom));
    expect(access.right, closeTo(country.right, 3));
  });

  testWidgets(
      'provider Change refreshes saved services without an async setState',
      (tester) async {
    final service = ProviderReads();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: PickServicesCard(
                userId: 'fixture', service: service, onChange: () async {}))));
    await tester.pumpAndSettle();
    expect(service.reads, 1);
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    expect(service.reads, 2);
    expect(tester.takeException(), isNull);
  });

  test('grouping deduplicates viewers and preserves access type and countries',
      () {
    final groups = groupPickOffers([
      ...viewers,
      viewers.first,
      const PickViewerAvailability('rent', 'GB', 'checked', ['Netflix rental'],
          providerOffers: [PickProviderOption(8, 'Netflix', 'rent')]),
      const PickViewerAvailability(
          'failed', 'GB', 'unavailable', ['stale offer'],
          providerOffers: [PickProviderOption(8, 'Netflix', 'subscription')]),
    ]);
    expect(groups.length, 2);
    expect(groups.first.viewers.length, 12);
    expect(groups.first.regions, {'UK', 'US'});
    expect(groups.last.offer.type, 'rent');
    expect(
        pickGroupCheckLabel([
          viewers.first,
          const PickViewerAvailability('bad', 'GB', 'unavailable', [])
        ]),
        '1 checked · 1 unavailable');
    expect(
        pickViewerStatus(
            const PickViewerAvailability('empty', 'GB', 'checked', [])),
        'No eligible offer');
  });
  testWidgets(
      'summary is compact; names load once on open, filter and search work',
      groupAvailabilityJourney);
  testWidgets(
      'failed names can retry; availability remains honest and failures lead',
      (tester) async {
    var reads = 0;
    final mixed = [
      viewers.first,
      const PickViewerAvailability('person-1', 'US', 'unavailable', [])
    ];
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
            body: PickGroupAvailability(
                viewers: mixed,
                groupName: 'Group',
                userId: 'person-0',
                rule: 'any_participant',
                loadMembers: () async {
                  reads++;
                  if (reads == 1) throw Exception('offline');
                  return members;
                }))));
    expect(find.text('1 checked · 1 unavailable'), findsOneWidget);
    expect(
        find.text('A shared service in every viewer’s country.'), findsNothing);
    await tester.tap(find.text('View everyone (2)'));
    await tester.pumpAndSettle();
    expect(find.text('Retry names'), findsOneWidget);
    await tester.tap(find.text('Retry names'));
    await tester.pumpAndSettle();
    expect(find.text('Member 1'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Member 1')).dy,
        lessThan(tester.getTopLeft(find.text('You')).dy));
    expect(find.text('Check unavailable'), findsOneWidget);
    expect(reads, 2);
    expect(tester.takeException(), isNull);
  });
  for (final size in [
    const Size(320, 640),
    const Size(844, 390),
    const Size(1024, 1366)
  ]) {
    testWidgets('group sheet is scrollable at $size with 2x text',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
          theme: AppTheme.darkTheme,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!),
          home: Scaffold(
              body: PickGroupAvailabilitySheet(
                  viewers: viewers,
                  groupName: 'Weekend group',
                  userId: 'person-0',
                  members: Future.value(members),
                  onRetry: () async => members))));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Member 9'));
      await tester.pumpAndSettle();
      expect(find.text('Done'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
