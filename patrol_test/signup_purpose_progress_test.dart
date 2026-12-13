// Native UI journey with fictional in-memory account/content/avatar responses.
// This target never creates a Firebase identity or writes to a real account.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/authentication/presentation/widgets/signup_purpose_choices.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:patrol/patrol.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/features/authentication/signup_journey_test.dart'
    show JourneyAuth, JourneyData, pumpJourney;

class _Auth extends JourneyAuth {
  @override
  void updateCachedUser(User user) {
    account = user;
    notifyListeners();
  }
}

void main() {
  patrolTest('signup choices tick only after saved content and avatar',
      ($) async {
    SharedPreferences.setMockInitialValues({});
    ApiClient.setToken('isolated-purpose-fixture');
    var avatarSaves = 0;
    final avatar = {
      'id': 1,
      'key': 'cat',
      'displayName': 'Black cat',
      'storagePath': 'fixture/cat.png',
      // Local refusal exercises the established initials fallback, offline.
      'imageUrl': 'http://127.0.0.1:1/fixture-cat.png',
    };
    ApiClient.useClientForTesting(MockClient((request) async {
      if (request.method == 'GET' && request.url.path == '/avatars') {
        return http.Response(
            jsonEncode({
              'avatars': [avatar]
            }),
            200);
      }
      if (request.method == 'PATCH' && request.url.path == '/users/me/avatar') {
        avatarSaves++;
        return http.Response(jsonEncode({'avatar': avatar}), 200);
      }
      throw StateError('Unexpected fixture request ${request.url.path}');
    }));
    final auth = _Auth();
    final data = JourneyData();
    final boundary = GlobalKey();
    final router =
        await pumpJourney($.tester, 'home', data, auth, boundary: boundary);
    Future<void> tap(Finder finder) async {
      await $.tester.ensureVisible(finder);
      await $.tester.tap(finder);
      await $.pumpAndSettle();
    }

    SignupPurposeChoices choices() => $.tester
        .widget<SignupPurposeChoices>(find.byType(SignupPurposeChoices));
    Future<void> capture(String name) async {
      await $.tester.runAsync(() => precacheImage(
          ResizeImage.resizeIfNeeded(312, null,
              const AssetImage('assets/splash/pip/ticket.png')),
          $.tester.element(find.byType(Scaffold).first)));
      await $.pumpAndSettle();
      await $.tester.runAsync(() async {
        final pixels = await (boundary.currentContext!.findRenderObject()
                as RenderRepaintBoundary)
            .toImage(pixelRatio: 2);
        final bytes = await pixels.toByteData(format: ui.ImageByteFormat.png);
        final directory = Directory.systemTemp;
        await File('${directory.path}/signup-purpose-$name.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
        pixels.dispose();
      });
    }

    try {
      await $.pumpAndSettle();
      expect(choices().watchlistComplete, isFalse);
      expect(choices().favouritesComplete, isFalse);
      expect(choices().logComplete, isFalse);
      expect(choices().avatarComplete, isFalse);
      await capture('initial');
      await tap(find.text('Find something for my watchlist'));
      await tap(find.byTooltip('Save Interstellar'));
      await tap(find.byTooltip('Back'));
      expect(choices().watchlistComplete, isTrue);
      expect(choices().favouritesComplete, isFalse);
      await tap(find.text('Add my favourites'));
      await tap(find.byTooltip('Add Interstellar to favourites'));
      await tap(find.byTooltip('Back'));
      expect(choices().favouritesComplete, isTrue);
      await tap(find.text('Log something I’ve watched'));
      await tap(find.byTooltip('Log Interstellar'));
      await tap(find.text('Save watch'));
      await capture('saved-watch');
      await tap(find.text('Back to setup'));
      expect(choices().logComplete, isTrue);
      expect(auth.finishes, 0);
      await capture('returned-after-watch');
      await tap(find.text('Choose an avatar'));
      await tap(find.bySemanticsLabel('Black cat'));
      await tap(find.text('Save changes'));
      expect(choices().avatarComplete, isTrue);
      expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(4));
      expect(avatarSaves, 1);
      expect(data.saves, hasLength(1));
      expect(data.favourites, hasLength(1));
      expect(data.logs, hasLength(1));
      expect(auth.finishes, 0);
      await capture('complete');
      expect($.tester.takeException(), isNull);
    } finally {
      await $.pumpWidget(const SizedBox());
      router.dispose();
      auth.dispose();
      ApiClient.useClientForTesting(null);
      ApiClient.setToken(null);
    }
  });
}
