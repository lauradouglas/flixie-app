import 'package:flixie_app/features/movies/presentation/widgets/show_watch_providers_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/features/movies/presentation/widgets/movie_watch_providers_section.dart';

WatchProvider offer(int id, String name, String type, int priority) =>
    WatchProvider(
        id: id,
        providerName: name,
        displayPriority: priority,
        logoPath: '',
        tvShows: true,
        movies: true,
        isVisible: true,
        supportsGb: true,
        supportsUs: true,
        availabilityTypes: {type});

void main() {
  testWidgets(
      'compact availability prioritises saved services and opens every unique offer across tabs',
      (tester) async {
    var changes = 0;
    final saved = offer(2, 'Saved stream', 'stream', 9);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: MovieWatchProvidersSection(
                compact: true,
                providers: [
                  offer(1, 'Other stream', 'stream', 1),
                  saved,
                  saved,
                  offer(3, 'Third stream', 'stream', 3),
                  offer(4, 'Fourth stream', 'stream', 4),
                  offer(5, 'Rental service', 'rent', 1),
                  offer(6, 'Purchase service', 'buy', 1),
                ],
                userProviderIds: const {},
                userProviderMatchKeys: {saved.matchKey},
                region: 'GB',
                onChangeRegion: () async {
                  changes++;
                }))));
    expect(find.text('Saved stream, Other stream'), findsOneWidget);
    expect(find.text('Stream'), findsNothing);
    await tester.tap(find.text('UK'));
    expect(changes, 1);
    await tester.tap(find.text('See all 4 streaming options'));
    await tester.pumpAndSettle();
    expect(find.text('Saved stream'), findsOneWidget);
    expect(find.text('Your subscription'), findsOneWidget);
    expect(find.text('Fourth stream'), findsOneWidget);
    await tester.tap(find.text('Rent'));
    await tester.pumpAndSettle();
    expect(find.text('Rental service'), findsOneWidget);
    await tester.tap(find.text('Buy'));
    await tester.pumpAndSettle();
    expect(find.text('Purchase service'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'rental-only preview opens Rent, scrolls above navigation and retains setup',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(bottom: 48);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    var setup = false;
    await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!),
        home: Scaffold(
            body: MovieWatchProvidersSection(
                compact: true,
                providers: List.generate(
                    8, (i) => offer(i, 'Rental service $i', 'rent', i)),
                userProviderIds: const {},
                userProviderMatchKeys: const {},
                region: 'US',
                onChangeRegion: () async {},
                onAddProviders: () => setup = true))));
    await tester.tap(find.text('See all 8 rental options'));
    await tester.pumpAndSettle();
    expect(find.text('Available to rent'), findsNWidgets(8));
    final add = find.text('Add watch providers');
    await tester.ensureVisible(add);
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(add).dy, lessThan(568 - 48));
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(setup, isTrue);
    expect(find.byType(BottomSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty rent and buy tabs only name available alternatives',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: MovieWatchProvidersSection(
                providers: [offer(1, 'Stream service', 'stream', 1)],
                userProviderIds: const {},
                userProviderMatchKeys: const {},
                region: 'GB',
                onChangeRegion: () async {}))));
    await tester.tap(find.text('Rent'));
    await tester.pump();
    expect(find.text('No rental options listed'), findsOneWidget);
    expect(find.text('You can still stream this film.'), findsOneWidget);
    await tester.tap(find.text('Buy'));
    await tester.pump();
    expect(find.text('No purchase options listed'), findsOneWidget);
    expect(find.text('You can still stream this film.'), findsOneWidget);
    expect(find.textContaining('Check the other'), findsNothing);
  });

  testWidgets('no offers has no rental or purchase subtext', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: MovieWatchProvidersSection(
                providers: const [],
                userProviderIds: const {},
                userProviderMatchKeys: const {},
                region: 'GB',
                onChangeRegion: () async {}))));
    expect(find.text('No streaming options listed'), findsOneWidget);
    expect(find.textContaining('You can still'), findsNothing);
  });

  testWidgets(
      'empty streaming explains available alternatives without extra buttons',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: MovieWatchProvidersSection(
                providers: [
          offer(3, 'Rental service', 'rent', 1),
          offer(4, 'Purchase service', 'buy', 1)
        ],
                userProviderIds: const {},
                userProviderMatchKeys: const {},
                region: 'GB',
                onChangeRegion: () async {}))));
    expect(find.text('No streaming options listed'), findsOneWidget);
    expect(find.text('You can still rent or buy this film.'), findsOneWidget);
    expect(find.byIcon(Icons.ondemand_video_outlined), findsOneWidget);
    expect(find.text('See rentals'), findsNothing);
    await tester.tap(find.text('Rent'));
    await tester.pump();
    expect(find.text('Rental service'), findsOneWidget);
    expect(find.text('No streaming options listed'), findsNothing);
  });

  for (final show in [false, true]) {
    testWidgets(
        '${show ? 'show' : 'movie'} invites provider setup only with no saved services',
        (tester) async {
      var opened = 0;
      Widget section(Set<int> ids) => show
          ? ShowWatchProvidersSection(
              providers: const [],
              userProviderIds: ids,
              userProviderMatchKeys: const {},
              region: 'GB',
              loading: false,
              loaded: true,
              failed: false,
              onRetry: () async {},
              onRegionChanged: () async {},
              onAddProviders: () => opened++)
          : MovieWatchProvidersSection(
              providers: const [],
              userProviderIds: ids,
              userProviderMatchKeys: const {},
              region: 'GB',
              onChangeRegion: () async {},
              onAddProviders: () => opened++);
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: section({}))));
      await tester.tap(find.text('Add watch providers'));
      expect(opened, 1);
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: section({8}))));
      expect(find.text('Add watch providers'), findsNothing);
    });
  }
  testWidgets('saved subscriptions lead streaming; tabs show the right offers',
      (tester) async {
    final providers = [
      offer(1, 'Other stream', 'stream', 1),
      offer(2, 'Saved stream', 'stream', 9),
      offer(3, 'Rental service', 'rent', 1),
      offer(4, 'Purchase service', 'buy', 1)
    ];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: MovieWatchProvidersSection(
                providers: providers,
                userProviderIds: const {2},
                userProviderMatchKeys: const {},
                region: 'GB',
                onChangeRegion: () async {}))));
    expect(tester.getTopLeft(find.text('Saved stream')).dy,
        lessThan(tester.getTopLeft(find.text('Other stream')).dy));
    expect(find.text('Your subscription'), findsOneWidget);
    await tester.tap(find.text('Rent'));
    await tester.pump();
    expect(find.text('Rental service'), findsOneWidget);
    expect(find.text('Saved stream'), findsNothing);
    await tester.tap(find.text('Buy'));
    await tester.pump();
    expect(find.text('Purchase service'), findsOneWidget);
  });

  testWidgets(
      'all options opens a scrollable sheet and duplicate IDs appear once',
      (tester) async {
    final providers =
        List.generate(5, (i) => offer(i, 'Stream $i', 'stream', i));
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: MovieWatchProvidersSection(
                providers: [...providers, providers.first],
                userProviderIds: const {},
                userProviderMatchKeys: const {},
                region: 'GB',
                onChangeRegion: () async {}))));
    expect(find.text('See all 5 stream options'), findsOneWidget);
    await tester.tap(find.text('See all 5 stream options'));
    await tester.pumpAndSettle();
    expect(find.text('Stream options'), findsOneWidget);
    expect(find.text('Stream 4'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
