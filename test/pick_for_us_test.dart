import 'package:flixie_app/models/watch_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/pick_for_us/pick_for_us_screen.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/models/group.dart';
import 'package:flixie_app/models/movie_short.dart';

class FakePickService extends PickForUsService {
  @override
  Future<List<WatchProvider>> providers(String id) async => [];
  String? venue, friendId, watching;
  bool? openToRent, allowRewatches;
  String? request;
  int? minutes;
  bool fail = false;
  @override
  Future<FriendsData> friends(String id) async =>
      const FriendsData(friendships: [
        Friendship(
            id: 'edge',
            friend:
                FriendshipUser(id: 'friend', username: 'Alex', initials: 'A'),
            createdAt: '',
            updatedAt: '')
      ], pendingFriends: [], requestedFriends: []);
  @override
  Future<List<Group>> groups(String id) async => [];
  @override
  Future<PickForUsResponse> pick(
      {String? friendId,
      String? groupId,
      String? originalLanguage,
      List<String> originalLanguages = const [],
      String request = '',
      bool allowRewatches = false,
      Set<String> avoid = const {},
      Set<int> excludeMovieIds = const {},
      List<int> genreIds = const [],
      String genreMatch = 'all',
      bool includePossible = true,
      bool includeUnknownContent = false,
      required int? maxMinutes,
      required String mood,
      required String venue,
      required String watching,
      required bool openToRent}) async {
    this.request = request;
    this.allowRewatches = allowRewatches;
    this.watching = watching;
    this.openToRent = openToRent;
    this.venue = venue;
    this.friendId = friendId;
    minutes = maxMinutes;
    if (fail) throw Exception('offline');
    return const PickForUsResponse([
      PickForUsResult(
          MovieShort(
              id: 1,
              name: 'A movie for the whole group',
              overview:
                  'A surprising adventure brings old friends together for one unforgettable evening.',
              recommendationReasons: [
                'On both your watchlists',
                '110 minutes — fits your time',
                'In cinemas in GB — check your local cinema for showtimes'
              ]),
          110),
    ], 'Fewer than three current cinema releases fit. Try more time or another mood.');
  }
}

Future<void> scroll(WidgetTester tester, Finder finder, double delta) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(finder, delta,
        scrollable: find.byType(Scrollable).first);
  }
  await Scrollable.ensureVisible(tester.element(finder), alignment: .5);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });
  Future<void> show(
      WidgetTester tester, FakePickService service, Size size, double scale,
      {bool solo = false}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!),
        home: PickForUsScreen(userId: 'me', service: service)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    if (!solo) {
      await scroll(tester, find.text('Friend'), 180);
      await tester.tap(find.text('Friend'));
      await tester.pumpAndSettle();
    }
  }

  testWidgets(
      'cinema and viewer selection reach service; results can be revised',
      (tester) async {
    final service = FakePickService();
    await show(tester, service, const Size(390, 844), 1);
    await scroll(tester, find.text('Alex'), 200);
    await tester.ensureVisible(
        find.ancestor(of: find.text('Alex'), matching: find.byType(ListTile)));
    await tester.pumpAndSettle();
    await scroll(tester, find.text('Alex'), 200);
    await tester.tap(find.text('Alex'));
    await scroll(tester, find.text('Cinema'), 150);
    await tester.tap(find.text('Cinema'));
    await tester.pumpAndSettle();
    if (const bool.fromEnvironment('PICK_VISUAL_REVIEW')) {
      await expectLater(find.byType(Scaffold).first,
          matchesGoldenFile('../.impeccable/review/pick-controls.png'));
    }
    await scroll(tester, find.text('Find our film'), 250);
    await tester.ensureVisible(find.ancestor(
        of: find.text('Find our film'),
        matching: find.byWidgetPredicate((w) => w is FilledButton)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find our film'));
    await tester.pumpAndSettle();
    expect(service.venue, 'cinema');
    expect(service.friendId, 'friend');
    expect(service.minutes, isNull);
    expect(find.text('A movie for the whole group'), findsOneWidget);
    if (const bool.fromEnvironment('PICK_VISUAL_REVIEW')) {
      await expectLater(find.byType(Scaffold).first,
          matchesGoldenFile('../.impeccable/review/pick-phone.png'));
    }
    expect(find.text('Make a Watch Plan'), findsOneWidget);
    await scroll(tester, find.text('Change preferences'), 250);
    await tester.tap(find.text('Change preferences'));
    await tester.pumpAndSettle();
    expect(find.text('Who’s watching?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('rental opt-in is sent only for watching together',
      (tester) async {
    final service = FakePickService();
    await show(tester, service, const Size(1024, 1366), 1);
    await scroll(tester, find.text('Alex'), 200);
    await tester.tap(find.text('Alex'));
    await scroll(tester, find.text('Include paid rentals'), 200);
    await tester.tap(find.text('Include paid rentals'));
    await tester.pumpAndSettle();
    await scroll(tester, find.text('Find our film'), 200);
    await tester.tap(find.text('Find our film'));
    await tester.pumpAndSettle();
    expect(service.openToRent, isTrue);
    expect(service.watching, 'together');
    await scroll(tester, find.text('Change preferences'), 200);
    await tester.tap(find.text('Change preferences'));
    await tester.pumpAndSettle();
    await scroll(tester, find.text('Separately'), -200);
    await tester.tap(find.text('Separately'));
    await tester.pumpAndSettle();
    expect(find.text('Include paid rentals'), findsNothing);
    await scroll(tester, find.text('Find our film'), 200);
    await tester.tap(find.text('Find our film'));
    await tester.pumpAndSettle();
    expect(service.openToRent, isFalse);
    expect(service.watching, 'separately');
  });
  testWidgets('solo sends mood and rewatch preference without a friend',
      (tester) async {
    final service = FakePickService();
    await show(tester, service, const Size(390, 844), 1, solo: true);
    expect(find.text('Just me'), findsOneWidget);
    expect(find.text('Together or separately?'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    await scroll(tester, find.textContaining('Any mood ·'), -200);
    await tester.tap(find.textContaining('Any mood ·'));
    await tester.pumpAndSettle();
    await scroll(tester, find.text('Genre'), 200);
    await tester.tap(find.text('Genre'));
    await tester.pumpAndSettle();
    await scroll(tester, find.text('Try a romantic comedy'), 200);
    await tester.tap(find.text('Try a romantic comedy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply 2 genres'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await scroll(tester, find.text('2 hours'), -200);
    await tester.tap(find.text('2 hours'));
    await scroll(tester, find.text('Include films I’ve seen'), 200);
    await tester.tap(find.text('Include films I’ve seen'));
    await scroll(tester, find.text('Find my film'), 200);
    await tester.ensureVisible(find.text('Find my film'));
    await tester.tap(find.text('Find my film'));
    await tester.pumpAndSettle();
    expect(service.friendId, isNull);
    expect(service.request, '');
    expect(service.allowRewatches, isTrue);
    expect(service.minutes, 120);
    expect(service.watching, 'together');
    expect(find.text('View film'), findsOneWidget);
    expect(find.text('Make a Watch Plan'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  for (final size in [
    const Size(320, 640),
    const Size(430, 932),
    const Size(844, 390),
    const Size(1024, 1366)
  ]) {
    testWidgets('picker reflows at $size with large text', (tester) async {
      final service = FakePickService();
      await show(tester, service, size, 1.8);
      if (const bool.fromEnvironment('PICK_VISUAL_REVIEW')) {
        await expectLater(
            find.byType(Scaffold).first,
            matchesGoldenFile(
                '../.impeccable/review/pick-${size.width.toInt()}.png'));
      }
      await scroll(tester, find.text('Alex'), 200);
      await tester.ensureVisible(find.ancestor(
          of: find.text('Alex'), matching: find.byType(ListTile)));
      await tester.pumpAndSettle();
      await scroll(tester, find.text('Alex'), 200);
      await tester.tap(find.text('Alex'));
      await scroll(tester, find.text('Find our film'), 200);
      await tester.ensureVisible(find.ancestor(
          of: find.text('Find our film'),
          matching: find.byWidgetPredicate((w) => w is FilledButton)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Find our film'));
      await tester.pumpAndSettle();
      await scroll(tester, find.text('Make a Watch Plan'), 200);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('failed lookup preserves selections and supports retry',
      (tester) async {
    final service = FakePickService()..fail = true;
    await show(tester, service, const Size(390, 844), 1);
    await tester.ensureVisible(
        find.ancestor(of: find.text('Alex'), matching: find.byType(ListTile)));
    await tester.pumpAndSettle();
    await scroll(tester, find.text('Alex'), 200);
    await tester.tap(find.text('Alex'));
    await scroll(tester, find.text('Find our film'), 250);
    await tester.ensureVisible(find.ancestor(
        of: find.text('Find our film'),
        matching: find.byWidgetPredicate((w) => w is FilledButton)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find our film'));
    await tester.pumpAndSettle();
    expect(
        find.text(
            'Couldn’t find your picks. Your choices are saved—please try again.'),
        findsOneWidget);
    service.fail = false;
    await tester.ensureVisible(find.ancestor(
        of: find.text('Find our film'),
        matching: find.byWidgetPredicate((w) => w is FilledButton)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find our film'));
    await tester.pumpAndSettle();
    expect(find.text('Your pick together'), findsOneWidget);
  });
}
