import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'compatibility/build_148/pick_for_us_result.dart' as released;

void main() {
  test('build 148 decodes current backend picks and ignores additive metadata', () {
    final responsePath = Platform.environment['PICKER_COMPAT_RESPONSE'] ??
        'test/features/pick_for_us/compatibility/build_148/backend_response.json';
    final response = jsonDecode(File(responsePath).readAsStringSync())
        as Map<String, dynamic>;
    final picks = (response['choices'] as List)
        .map((row) => released.PickForUsResult.fromJson(
              row as Map<String, dynamic>,
            ))
        .toList();
    expect(picks.map((pick) => pick.movie.name),
        ['Alien', 'Obsession', 'Spider-Man']);
    expect(picks.map((pick) => pick.movie.id), [1, 2, 3]);
    expect(picks.every((pick) => pick.runtime == 110), isTrue);
    expect(picks.every((pick) => pick.movie.recommendationReasons.isNotEmpty),
        isTrue);
    expect(released.PickForUsResponse(picks, response['message'] as String?)
        .choices.length, 3);
  });

  test('build 148 accepts an empty current response with its message', () {
    final response = jsonDecode(
      '{"choices":[],"message":"No matches in the checked catalogue",'
      '"search":{"outcome":"no_matches"}}',
    ) as Map<String, dynamic>;
    final result = released.PickForUsResponse(
      (response['choices'] as List)
          .map((row) => released.PickForUsResult.fromJson(
                row as Map<String, dynamic>,
              ))
          .toList(),
      response['message'] as String?,
    );
    expect(result.choices, isEmpty);
    expect(result.message, 'No matches in the checked catalogue');
  });
}
