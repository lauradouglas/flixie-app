import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:flixie_app/core/api/api_client.dart';

/// Install isolated networking for native callbacks that escape test zones.
void useApiFixture(http.Client client) {
  ApiClient.useClientForTesting(client);
  addTearDown(() {
    ApiClient.useClientForTesting(null);
    client.close();
  });
}

/// Large API responses decode on a real isolate. Yield to its reply between
/// frames without advancing fake time past pending requests or retry timers.
Future<void> pumpUntilDecoded(WidgetTester tester, Finder target) async {
  for (var i = 0; i < 200 && target.evaluate().isEmpty; i++) {
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pump();
  }
  expect(target, findsWidgets);
}
