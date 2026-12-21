// Debug-only writable list fixture; never uses a live API or a real account.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/core/api/api_client.dart';
import '../patrol_test/support/movie_list_detail_fixture.dart';

void main() {
  if (!kDebugMode) throw StateError('List visibility fixtures are debug-only.');
  WidgetsFlutterBinding.ensureInitialized();
  final fixture = MovieListDetailFixture();
  final auth = ListDetailAuth();
  final router = movieListFixtureRouter(startAtOverview: true);
  // Debug fixtures deliberately replace all transport with fictional data.
  // ignore: invalid_use_of_visible_for_testing_member
  ApiClient.useClientForTesting(fixture.client);
  runApp(movieListFixtureApp(auth, router));
}
