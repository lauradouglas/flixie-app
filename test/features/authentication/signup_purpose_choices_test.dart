import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/authentication/presentation/widgets/signup_purpose_choices.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final size in [
    const Size(320, 568),
    const Size(430, 932),
    const Size(1024, 768),
    const Size(844, 390)
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'purpose choices wrap and remain reachable at $size, scale $scale',
          (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final actions = <String>[];
        await tester.pumpWidget(MaterialApp(
            theme: AppTheme.darkTheme,
            home: MediaQuery(
              data: MediaQueryData(
                  size: size, textScaler: TextScaler.linear(scale)),
              child: Scaffold(
                  body: SafeArea(
                      child: Center(
                          child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 592),
                child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: SignupPurposeChoices(
                      onWatchlist: () => actions.add('watchlist'),
                      onFavourites: () => actions.add('favourites'),
                      onLog: () => actions.add('log'),
                      onAvatar: () => actions.add('avatar'),
                      onExplore: () => actions.add('explore'),
                    )),
              )))),
            )));
        final heading = tester.getRect(find.text('What brings you to Flixie?'));
        final pip =
            tester.getRect(find.byKey(const ValueKey('signup-purpose-pip')));
        expect(pip.left, greaterThan(heading.right));
        expect(pip.center.dy, inInclusiveRange(heading.top, heading.bottom),
            reason: 'Pip stays beside the wrapping heading at every text size');
        expect(find.textContaining('building your taste and profile'),
            findsOneWidget);
        final explore = find.widgetWithText(FilledButton, 'I’ll explore now');
        expect(explore, findsOneWidget);
        expect(
            Theme.of(tester.element(explore))
                .filledButtonTheme
                .style!
                .backgroundColor!
                .resolve({}),
            FlixieColors.primary);
        for (final label in [
          'Find something for my watchlist',
          'Add my favourites',
          'Log something I’ve watched',
          'Choose an avatar',
          'I’ll explore now'
        ]) {
          await tester.ensureVisible(find.text(label));
          await tester.tap(find.text(label));
          await tester.pump();
          expect(tester.takeException(), isNull);
        }
        expect(
            actions, ['watchlist', 'favourites', 'log', 'avatar', 'explore']);
      });
    }
  }
  testWidgets('finishing disables all purpose actions', (tester) async {
    var calls = 0;
    void act() => calls++;
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
            body: SingleChildScrollView(
                child: SignupPurposeChoices(
          busy: true,
          onWatchlist: act,
          onFavourites: act,
          onLog: act,
          onAvatar: act,
          onExplore: act,
        )))));
    expect(find.text('Finishing…'), findsOneWidget);
    expect(
        tester
            .widgetList<TextButton>(find.byType(TextButton))
            .every((button) => button.onPressed == null),
        isTrue);
    expect(calls, 0);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
  });

  testWidgets('completed choices show circled ticks and stay available',
      (tester) async {
    final semantics = tester.ensureSemantics();
    var calls = 0;
    void act() => calls++;
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
            body: SingleChildScrollView(
                child: SignupPurposeChoices(
          watchlistComplete: true,
          favouritesComplete: true,
          logComplete: true,
          avatarComplete: true,
          onWatchlist: act,
          onFavourites: act,
          onLog: act,
          onAvatar: act,
          onExplore: act,
        )))));
    expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(4));
    expect(find.byIcon(Icons.arrow_forward_rounded), findsNothing);
    expect(
        tester
            .widgetList<Semantics>(find.byType(Semantics))
            .where((widget) => widget.properties.value == 'Completed'),
        hasLength(4));
    for (final (id, label) in [
      ('watchlist', 'Find something for my watchlist'),
      ('favourites', 'Add my favourites'),
      ('log', 'Log something I’ve watched'),
      ('avatar', 'Choose an avatar')
    ]) {
      await tester.ensureVisible(find.text(label));
      expect(
          tester
              .getSemantics(find.byKey(ValueKey('signup-purpose-$id')))
              .getSemanticsData()
              .value,
          'Completed');
      await tester.tap(find.text(label));
      await tester.pump();
    }
    expect(calls, 4);
    semantics.dispose();
  });
}
