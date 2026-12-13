import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import '../patrol_test/support/person_detail_fixture.dart';
import '../test/support/api_fixture.dart';
import '../test/features/movies/person_previously_watched_test.dart' show HistoryAuth;

void main() {
  testWidgets('render actual person page recognition with isolated history', (tester) async {
    await (FontLoader('Manrope')..addFont(rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf'))).load();
    await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
    await tester.binding.setSurfaceSize(const Size(390,844));
    final fixture=PersonDetailFixture()..photos=false;
    useApiFixture(fixture.client);
    final auth=HistoryAuth();final router=personFixtureRouter();final key=GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key:key,child:personFixtureApp(auth,router)));
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(tester.element(find.text('You’ve watched them in…')),alignment:.2);
    await tester.pumpAndSettle();expect(tester.takeException(),isNull);
    await tester.runAsync(() async {
      final image=await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio:2);
      final bytes=await image.toByteData(format:ui.ImageByteFormat.png);
      await File('output/person-recognition/person-page.png').writeAsBytes(bytes!.buffer.asUint8List());image.dispose();
    });
    await tester.pumpWidget(const SizedBox());auth.dispose();router.dispose();
    tester.view.resetPhysicalSize();tester.view.resetDevicePixelRatio();await tester.binding.setSurfaceSize(null);
  });
}
