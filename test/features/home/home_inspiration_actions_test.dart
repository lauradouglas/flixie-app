import 'package:flutter_test/flutter_test.dart';
import 'support/home_inspiration_actions_journey.dart';

void main() {
  testWidgets(
      'each Home recommendation opens Already seen and supports Not interested/Undo',
      runHomeInspirationActionsJourney);
}
