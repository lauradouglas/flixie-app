import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/authentication/models/signup_journey.dart';
import 'package:flixie_app/features/movies/presentation/widgets/guest_movie_conversion.dart';

void main() {
  test('watch options handoff retains a valid title route after signup', () {
    const journey = SignupJourney(
        userId: 'fixture', action: 'watch-options', path: '/movies/348');
    expect(SignupJourney.supports(journey.action, journey.path), isTrue);
    expect(journey.handoff, isTrue);
    expect(journey.mediaId, 348);
    expect(SignupJourney.supports('watch-options', '/auth/signup'), isFalse);
  });

  for (final config in [(320.0, 2.0), (390.0, 1.0), (768.0, 1.5)]) {
    testWidgets('guest movie conversion actions and TV gate fit $config',
        (tester) async {
      tester.view.physicalSize = Size(config.$1, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var logs = 0, saves = 0, shares = 0, signups = 0, signins = 0;
      await tester.pumpWidget(MaterialApp(
          theme: AppTheme.darkTheme,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(config.$2)),
              child: child!),
          home: Scaffold(
              body: SingleChildScrollView(
                  child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(children: [
                        GuestMovieActions(
                            saved: false,
                            onLog: () => logs++,
                            onSave: () => saves++,
                            onShare: () => shares++,
                            onSignup: () => signups++),
                        GuestMovieWatchOptions(
                            onSignup: () => signups++,
                            onSignin: () => signins++),
                      ]))))));
      for (final label in [
        'Rate & log',
        'Save for later',
        'Share',
        'Join Flixie →',
        'Join free to see watch options',
        'Already a member? Sign in'
      ]) {
        final target = find.text(label);
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pump();
      }
      expect([logs, saves, shares, signups, signins], [1, 1, 1, 2, 1]);
      expect(find.byIcon(Icons.ondemand_video_outlined), findsOneWidget);
      expect(find.text('No watch options listed yet.'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
