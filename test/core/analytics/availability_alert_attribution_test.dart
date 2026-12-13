import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/core/analytics/availability_alert_attribution.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'acquisition_attribution_test.dart' show Backend, Consent;
import 'package:flixie_app/core/analytics/analytics_consent.dart';

Map<String, dynamic> alert(
        {String id = 'alien',
        String event = 'SUBSCRIPTION_AVAILABLE',
        String type = 'movie',
        int mediaId = 348,
        String owner = 'fixture-ellie'}) =>
    {
      'type': 'AVAILABILITY_ALERT',
      'event': event,
      'notificationId': id,
      'recipientId': owner,
      'mediaType': type,
      'mediaId': '$mediaId',
      'mediaTitle': 'Alien',
      'providerNames': 'Netflix',
      'route': '/movies/$mediaId',
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DateTime now;
  late AvailabilityAlertAttribution attribution;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    now = DateTime.utc(2026, 11, 3, 12);
    attribution = AvailabilityAlertAttribution(now: () => now);
    attribution.configure('fixture-ellie', true);
  });

  test(
      'alert tap then matching film save emits only aggregate attribution once',
      () async {
    expect(await attribution.opened(alert(), surface: 'push'), {
      'alert_kind': 'subscription_available',
      'alert_scope': 'single',
      'open_surface': 'push'
    });
    expect(await attribution.opened(alert(), surface: 'push'), isNull);
    expect(await attribution.watched('show', 348), isNull);
    expect(await attribution.watched('movie', 100), isNull);
    final event = await attribution.watched('movie', 348);
    expect(event, containsPair('watch_kind', 'film_log'));
    expect(event, containsPair('time_to_watch', 'within_24h'));
    expect(jsonEncode(event), isNot(contains('Alien')));
    expect(jsonEncode(event), isNot(contains('348')));
    expect(jsonEncode(event), isNot(contains('fixture-ellie')));
    expect(await attribution.watched('movie', 348), isNull);
  });

  test('seven-day window survives restart without resetting on repeated opens',
      () async {
    await attribution.opened(alert(), surface: 'push');
    now = now.add(const Duration(days: 6));
    attribution = AvailabilityAlertAttribution(now: () => now)
      ..configure('fixture-ellie', true);
    expect(await attribution.opened(alert(), surface: 'push'), isNull);
    expect(await attribution.watched('movie', 348),
        containsPair('time_to_watch', 'days_1_to_7'));
  });

  test('expired and future-dated entries never convert', () async {
    await attribution.opened(alert(), surface: 'push');
    now = now.add(const Duration(days: 7, seconds: 1));
    expect(await attribution.watched('movie', 348), isNull);
    await attribution.opened(alert(id: 'odyssey', mediaId: 100),
        surface: 'push');
    now = now.subtract(const Duration(hours: 1));
    expect(await attribution.watched('movie', 100), isNull);
  });

  test('consent decline, sign out and switching users erase attribution',
      () async {
    await attribution.opened(alert(), surface: 'push');
    attribution.configure('fixture-ellie', false);
    expect(await attribution.watched('movie', 348), isNull);
    attribution.configure('fixture-ellie', true);
    expect(await attribution.watched('movie', 348), isNull);
    await attribution.opened(alert(), surface: 'push');
    attribution.configure(null, true);
    attribution.configure('fixture-ellie', true);
    expect(await attribution.watched('movie', 348), isNull);
    await attribution.opened(alert(), surface: 'push');
    attribution.configure('fixture-sam', true);
    expect(await attribution.opened(alert(), surface: 'push'), isNull);
    expect(await attribution.watched('movie', 348), isNull);
  });

  test(
      'TV episode alerts only convert for that episode; season alerts match that season',
      () async {
    await attribution.opened({
      ...alert(type: 'tv', event: 'NEW_EPISODE_RELEASE'),
      'episodeId': '10',
      'seasonNumber': '2'
    }, surface: 'push');
    expect(
        await attribution.watched('show', 348, episodeId: 11, seasonNumber: 2),
        isNull);
    expect(
        await attribution.watched('show', 348, episodeId: 10, seasonNumber: 1),
        isNull);
    expect(
        await attribution.watched('show', 348, episodeId: 10, seasonNumber: 2),
        containsPair('watch_kind', 'episode_progress'));
    await attribution.opened({
      ...alert(id: 'season', type: 'tv', event: 'NEW_SEASON_RELEASE'),
      'seasonNumber': '3'
    }, surface: 'inbox');
    expect(
        await attribution.watched('show', 348, episodeId: 20, seasonNumber: 2),
        isNull);
    expect(
        await attribution.watched('show', 348, episodeId: 21, seasonNumber: 3),
        containsPair('alert_kind', 'new_season_release'));
  });

  test('grouped episode push inherits attribution only for selected member',
      () async {
    await attribution.opened({
      'type': 'AVAILABILITY_ALERT',
      'event': 'WATCHLIST_DIGEST',
      'recipientId': 'fixture-ellie',
      'attributionTokens': '["token-1","token-2"]'
    }, surface: 'push');
    expect(
        await attribution.watched('show', 101, episodeId: 10, seasonNumber: 1),
        isNull);
    final selection = await attribution.opened({
      ...alert(type: 'tv', mediaId: 101, event: 'NEW_EPISODE_RELEASE'),
      'attributionToken': 'token-1',
      'episodeId': '10',
      'seasonNumber': '1'
    }, surface: 'inbox');
    expect(selection, containsPair('alert_scope', 'grouped'));
    final outcome =
        await attribution.watched('show', 101, episodeId: 10, seasonNumber: 1);
    expect(outcome, containsPair('open_surface', 'push'));
    expect(outcome, containsPair('alert_kind', 'watchlist_digest'));
  });

  test(
      'grouped films link push, dated inbox digest, filtered selection and log',
      () async {
    await attribution.opened({
      'type': 'AVAILABILITY_ALERT',
      'event': 'WATCHLIST_DIGEST',
      'recipientId': 'fixture-ellie',
      'attributionTokens': '["token-1","token-2"]'
    }, surface: 'push');
    await attribution.opened({
      ...alert(event: 'WATCHLIST_MOVIE_DIGEST'),
      'notificationId': 'daily',
      'attributionMovieTokens': '{"348":"token-1","100":"later-film"}',
      'attributionTokens': '["token-1","token-2"]',
      'mediaId': null,
      'route': '/watchlist?availableOn=2026-11-03'
    }, surface: 'inbox');
    expect(await attribution.selectMovie(348, '2026-11-02'), isNull);
    expect(await attribution.watched('movie', 348), isNull);
    expect(await attribution.selectMovie(348, '2026-11-03'),
        containsPair('alert_scope', 'grouped'));
    expect(await attribution.watched('movie', 348),
        containsPair('open_surface', 'push'));
    await attribution.selectMovie(100, '2026-11-03');
    expect(await attribution.watched('movie', 100),
        containsPair('open_surface', 'inbox'));
  });

  test('standalone inbox alert remains distinguishable from a push open',
      () async {
    await attribution.opened(alert(), surface: 'inbox');
    expect(await attribution.watched('movie', 348),
        containsPair('open_surface', 'inbox'));
  });

  test('nonavailability, wrong-recipient and malformed alerts are ignored',
      () async {
    expect(
        await attribution
            .opened({...alert(), 'type': 'DIRECT_MESSAGE'}, surface: 'push'),
        isNull);
    expect(await attribution.opened(alert(owner: 'other'), surface: 'push'),
        isNull);
    expect(
        await attribution.opened(
            {...alert(), 'event': 'arbitrary private text'},
            surface: 'push'),
        isNull);
    expect(
        await attribution.opened({
          'type': 'AVAILABILITY_ALERT',
          'event': 'WATCHLIST_DIGEST',
          'recipientId': 'fixture-ellie',
          'attributionTokens': 'bad'
        }, surface: 'push'),
        isNull);
  });

  test(
      'successful film log and TV progress use consent-gated controller events',
      () async {
    final backend = Backend();
    final controller = AnalyticsController(
        backend: backend,
        consentStore: Consent(AnalyticsConsent.accepted),
        availabilityAlerts: attribution);
    await controller.initialize();
    controller.bindAvailabilityAccount('fixture-ellie');
    await controller.availabilityAlertOpened(alert());
    await controller.watchLogged(
        contentType: 'movie', contentId: 348, source: 'movie_detail');
    expect(backend.events.map((e) => e.name), [
      'availability_alert_opened',
      'watch_logged',
      'availability_alert_watch_logged'
    ]);
    expect(backend.events[1].properties!.containsKey('content_id'), false);
    await controller.availabilityAlertOpened({
      ...alert(
          id: 'tv', type: 'tv', mediaId: 101, event: 'NEW_EPISODE_RELEASE'),
      'episodeId': '20',
      'seasonNumber': '1'
    });
    await controller.episodeWatched(
        showId: 101, episodeId: 20, seasonNumber: 1);
    expect(backend.events.last.name, 'availability_alert_watch_logged');
    expect(backend.events.last.properties,
        containsPair('watch_kind', 'episode_progress'));
    await controller.decline();
    final count = backend.events.length;
    await controller.availabilityAlertOpened(alert());
    await controller.watchLogged(contentType: 'movie', contentId: 348);
    expect(backend.events.length, count);
    expect(
        (await SharedPreferences.getInstance())
            .getString(AvailabilityAlertAttribution.storageKey),
        isNull);
  });
}
