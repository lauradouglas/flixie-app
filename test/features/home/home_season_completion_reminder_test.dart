import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/home_season_completion_journey.dart';

void main() {
  for (final view in [
    ('personal-phone', const Size(390, 844), 1.0, false),
    ('lower-phone', const Size(390, 844), 1.0, true),
    ('small-large-text', const Size(320, 568), 2.0, false),
    ('landscape', const Size(844, 390), 1.5, false),
    ('tablet', const Size(834, 1194), 1.3, false),
  ]) {
    testWidgets(
        'completed Home show keeps a reachable rating invitation: ${view.$1}',
        (t) => homeSeasonCompletionJourney(t,
            size: view.$2, scale: view.$3, lowerSection: view.$4));
  }
}
