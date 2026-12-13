import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:flixie_app/features/settings/presentation/pages/about_credits_screen.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/startup_wordmark.dart';

class RecordingLauncher extends UrlLauncherPlatform {
  @override
  Null get linkDelegate => null;
  final opened = <String>[];
  bool succeeds = true;
  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    opened.add(url);
    expect(options.mode, PreferredLaunchMode.externalApplication);
    return succeeds;
  }
}

void main() {
  for (final theme in [AppTheme.darkTheme, AppTheme.lightTheme]) {
    testWidgets('About uses aligned ${theme.brightness.name} branding',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
          theme: theme,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!),
          home: const AboutCreditsScreen()));
      await tester.pumpAndSettle();
      expect(
          find.image(AssetImage(theme.brightness == Brightness.dark
              ? StartupWordmark.darkAsset
              : StartupWordmark.lightAsset)),
          findsOneWidget);
      expect(tester.getSize(find.byType(StartupWordmark)).height,
          closeTo(82, .001));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('About opens official Instagram externally and handles failure',
      (tester) async {
    final previous = UrlLauncherPlatform.instance;
    final launcher = RecordingLauncher();
    UrlLauncherPlatform.instance = launcher;
    addTearDown(() => UrlLauncherPlatform.instance = previous);
    await tester.pumpWidget(const MaterialApp(home: AboutCreditsScreen()));
    final link = find.text('Follow Flixie on Instagram · @flixie_co');
    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(launcher.opened, ['https://www.instagram.com/flixie_co/']);
    launcher.succeeds = false;
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(find.text('Unable to open this link.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
