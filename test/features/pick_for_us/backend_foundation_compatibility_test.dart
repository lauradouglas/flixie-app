import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/pick_for_us/models/pick_for_us_result.dart';

void main() {
  test('released picker decoder accepts additive backend foundation fields',
      () {
    final json = jsonDecode(File(
      'test/features/pick_for_us/fixtures/backend_foundation_response.json',
    ).readAsStringSync()) as Map<String, dynamic>;
    // Captured from the real controller with fictional users and mocked I/O.
    final choices = (json['choices'] as List)
        .map((item) => PickForUsResult.fromJson(item as Map<String, dynamic>))
        .toList();
    final response = PickForUsResponse(choices, json['message'] as String?);
    expect(response.choices.length, 3);
    expect(response.choices.first.movie.name, 'Alien');
    expect(response.choices.first.runtime, 110);
    expect(response.message, isNull);
    expect(json['search']['outcome'], 'matches');
    expect(json['choices'][0]['reasonDetails'], isNotEmpty);
    expect(json['choices'][0]['availability']['venue'], 'streaming');
  });
}
