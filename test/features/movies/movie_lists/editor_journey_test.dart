import 'package:flutter_test/flutter_test.dart';
import 'editor_journey.dart';

void main() {
  testWidgets('lists guide hands off to the list editor and saves the chosen list',
      (tester) => movieListsEditorJourney(tester, viaGuide: true));
  testWidgets(
      'lazy friends retry and failed save preserve draft before successful navigation',
      movieListsEditorJourney);
}
