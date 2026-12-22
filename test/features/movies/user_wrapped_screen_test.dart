import 'dart:convert';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/movies/presentation/pages/user_wrapped_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import '../../support/api_fixture.dart';
import '../../support/watchlist_auth.dart';

void main() {
  testWidgets(
      'switching Wrapped year reloads the report without fetching the same friend twice',
      (tester) async {
    final year = DateTime.now().year;
    final paths = <String>[];
    useApiFixture(MockClient((request) async {
      paths.add(request.url.path);
      return http.Response(
          jsonEncode(request.url.path == '/users/friend'
              ? {
                  'id': 'friend',
                  'username': 'Alex',
                  'createdAt': '${year - 2}-01-01'
                }
              : {
                  'year': int.parse(request.url.pathSegments.last),
                  'totalWatchCount': 4
                }),
          200);
    }));
    final auth = TestAuth();
    addTearDown(auth.dispose);
    await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const UserWrappedScreen(userId: 'friend'))));
    await tester.pumpAndSettle();
    expect(find.text("Alex's $year Wrapped"), findsOneWidget);
    await tester.tap(find.byType(PopupMenuButton<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('${year - 1}').last);
    await tester.pumpAndSettle();
    expect(find.text("Alex's ${year - 1} Wrapped"), findsOneWidget);
    expect(
        paths,
        unorderedEquals([
          '/users/friend',
          '/users/friend/movie/wrapped/$year',
          '/users/friend/movie/wrapped/${year - 1}'
        ]));
  });
}
