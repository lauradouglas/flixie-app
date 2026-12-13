import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/features/guest/presentation/widgets/bookmark_signup_context.dart';

void main() {
  setUp(GuestAccess.clear);
  tearDown(GuestAccess.clear);
  testWidgets(
      'watch-options signup shows the selected film poster and relevant copy',
      (tester) async {
    GuestAccess.destination = '/movies/348';
    GuestAccess.action = 'watch-options';
    GuestAccess.bookmarkTitle = 'Alien';
    GuestAccess.poster = '/alien-poster.jpg';
    await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: BookmarkSignupContext())));
    expect(find.text('Where to watch: Alien'), findsOneWidget);
    expect(find.text('Your first watch: Alien'), findsNothing);
    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as NetworkImage).url,
        'https://image.tmdb.org/t/p/w154/alien-poster.jpg');
    expect(image.fit, BoxFit.contain);
  });
  for (final width in [320.0, 844.0, 1024.0]) {
    testWidgets('bookmark context wraps at $width with large text',
        (tester) async {
      tester.view.physicalSize = Size(width, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      GuestAccess.destination = '/movies/348';
      GuestAccess.action = 'watchlist';
      GuestAccess.bookmarkTitle = 'Alien';
      await tester.pumpWidget(const MaterialApp(
          home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(2)),
        child: Scaffold(
            body: SingleChildScrollView(child: BookmarkSignupContext())),
      )));
      expect(find.text('Your first save: Alien'), findsOneWidget);
      expect(tester.takeException(), isNull);
      GuestAccess.clear();
      await tester.pumpWidget(const MaterialApp(home: BookmarkSignupContext()));
      expect(find.text('Your first save: Alien'), findsNothing);
    });
  }
}
