// Debug-only sharing fixture; all conversations and sends stay in memory.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:convert';

import 'package:flixie_app/core/api/api_client.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/features/sharing/fixture.dart';
import '../test/features/sharing/journey.dart';

void main() {
  if (!kDebugMode) throw StateError('Sharing fixtures are debug-only.');
  WidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  ApiClient.useClientForTesting(MockClient((request) async {
    final path = request.url.path;
    final Object data;
    if (path.startsWith('/friends')) {
      data = friendsPayload(3);
    } else if (path.startsWith('/groups/user')) {
      data = groupsPayload(3);
    } else if (path.endsWith('/members')) {
      data = <Object>[];
    } else if (request.method == 'POST') {
      data = {'id': 'local-share-fixture'};
    } else {
      return http.Response('{"error":"Not in the sharing fixture"}', 404);
    }
    return http.Response(jsonEncode(data), 200,
        headers: {'content-type': 'application/json'});
  }));
  runApp(shareHost(ShareAuth()));
}
