import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import '../../support/api_fixture.dart';
import 'package:flixie_app/features/movies/models/regional_title_info.dart';
import 'package:flixie_app/features/movies/data/regional_title_info_service.dart';
import 'package:flixie_app/features/movies/presentation/widgets/regional_title_info.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class FixtureService extends RegionalTitleInfoService {
  bool fail = false;
  final calls = <String>[];
  @override
  Future<Map<String, dynamic>> load(int id, bool isShow, String region) async {
    calls.add('$id:$isShow:$region');
    if (fail) throw Exception('offline');
    return {
      'region': region,
      'certifications': region == 'GB' ? ['15'] : [],
      'releases': region == 'GB' && !isShow
          ? [
              {'type': 3, 'date': '2026-10-02', 'certification': '15'},
              {'type': 4, 'date': '2026-11-01', 'certification': null},
            ]
          : []
    };
  }
}

class DelayedRegionalService extends RegionalTitleInfoService {
  final responses = <String, Completer<Map<String, dynamic>>>{};
  @override
  Future<Map<String, dynamic>> load(int id, bool isShow, String region) =>
      (responses[region] ??= Completer<Map<String, dynamic>>()).future;
}

void main() {
  test('cinema and home ratings remain distinct; hero prefers cinema', () {
    final data = RegionalTitleData.fromJson({
      'region': 'GB',
      'certifications': ['12', '12A'],
      'releases': [
        {'type': 3, 'date': '2014-11-07', 'certification': '12A'},
        {'type': 4, 'date': '2015-03-16', 'certification': '12'},
      ]
    }, 'GB');
    expect(data.heroRatings, ['12A']);
    expect(data.ratingsFor({4, 5, 6}), ['12']);
    expect(
        () => RegionalTitleData.fromJson({
              'region': 'US',
              'certifications': ['R'],
              'releases': []
            }, 'GB'),
        throwsFormatException);
  });

  testWidgets(
      'late previous-country response cannot restore the old hero badge',
      (tester) async {
    final service = DelayedRegionalService();
    Future<void> open(String region) => tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: RegionalTitleInfo(
                id: 348,
                region: region,
                compact: true,
                metadata: const ['1979', '1h 57m'],
                service: service))));
    await open('GB');
    expect(find.text('1979  ·  1h 57m'), findsOneWidget);
    await open('US');
    service.responses['US']!.complete({
      'region': 'US',
      'certifications': ['R'],
      'releases': []
    });
    await tester.pumpAndSettle();
    expect(find.text('R'), findsOneWidget);
    service.responses['GB']!.complete({
      'region': 'GB',
      'certifications': ['18'],
      'releases': []
    });
    await tester.pumpAndSettle();
    expect(find.text('R'), findsOneWidget);
    expect(find.text('18'), findsNothing);
  });

  testWidgets(
      'hero and detail share one public request; malformed responses can retry',
      (tester) async {
    var calls = 0;
    var valid = false;
    useApiFixture(MockClient((request) async {
      calls++;
      return http.Response(
          jsonEncode({
            'region': valid ? 'GB' : 'US',
            'certifications': ['15'],
            'releases': []
          }),
          200,
          headers: {'content-type': 'application/json'});
    }));
    const service = RegionalTitleInfoService();
    final first = service.load(990001, false, 'GB');
    final second = service.load(990001, false, 'GB');
    expect(identical(first, second), isTrue);
    await expectLater(first, throwsFormatException);
    valid = true;
    final data = await service.load(990001, false, 'GB');
    expect(data['region'], 'GB');
    expect(calls, 2);
    await service.load(990001, false, 'GB');
    expect(calls, 2);
  });

  testWidgets(
      'country change never retains another region’s rating; retry recovers',
      (tester) async {
    final service = FixtureService();
    Future<void> open(String region) async {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: RegionalTitleInfo(
                      id: 348, region: region, service: service)))));
      await tester.pumpAndSettle();
    }

    await open('GB');
    expect(find.byType(AgeRatingBadge), findsNWidgets(2));
    expect(find.text('Cinema'), findsNWidgets(2));
    await open('US');
    expect(find.byType(AgeRatingBadge), findsNothing);
    expect(find.text('Age rating not listed for US.'), findsOneWidget);
    service.fail = true;
    await open('AU');
    expect(find.text('Couldn’t load regional information.'), findsOneWidget);
    service.fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Age rating not listed for AU.'), findsOneWidget);
    expect(service.calls.where((call) => call.endsWith(':AU')).length, 2);
  });
  for (final size in [
    const Size(320, 568),
    const Size(844, 390),
    const Size(1024, 1366)
  ]) {
    testWidgets('regional metadata wraps at $size with large text',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!),
          home: Scaffold(
              body: SingleChildScrollView(
                  child: Column(children: [
            RegionalTitleInfo(
                id: 348,
                region: 'GB',
                compact: true,
                isShow: true,
                metadata: const ['2012', '3 seasons'],
                service: FixtureService()),
            RegionalTitleInfo(id: 348, region: 'GB', service: FixtureService()),
          ])))));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Digital'), findsOneWidget);
    });
  }
}
