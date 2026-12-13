import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/movies/data/season_rating_reminder_store.dart';
import 'package:flixie_app/features/movies/presentation/widgets/home_season_rating_reminder.dart';
import 'package:flixie_app/features/movies/presentation/widgets/season_rating_sheet.dart';
import 'package:flixie_app/features/movies/presentation/widgets/season_rating_reminder_card.dart';
import 'season_rating_reminder_fixture.dart';

Widget reminderApp(ReminderAuth auth, SeasonRatingReminderStore store,
        ReminderService service,
        {ReminderOverallService? overallService, double scale = 1}) =>
    ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
            theme: AppTheme.darkTheme,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!),
            home: Scaffold(
                body: SafeArea(
                    child: SingleChildScrollView(
                        child: Column(children: [
              const Text('Home'),
              HomeSeasonRatingReminder(
                  store: store,
                  service: service,
                  overallService: overallService ?? ReminderOverallService()),
            ]))))));

/// Fictional local progress only; no live account, episode or overall-score write.
Future<void> seasonRatingReminderJourney(WidgetTester t) async {
  SharedPreferences.setMockInitialValues({});
  final auth = ReminderAuth();
  final store =
      SeasonRatingReminderStore(scope: 'http://season-fixture.invalid');
  final service = ReminderService()..failSave = true;
  final overall = ReminderOverallService()..failSave = true;
  Future<void> tap(String label) async {
    final target = find.text(label).first;
    await t.ensureVisible(target);
    await t.tap(target);
    await t.pumpAndSettle();
  }

  try {
    await store.observe(
        auth.dbUser!.id, reminderShow(complete: false), reminderShow(),
        isCurrent: () => true);
    await t
        .pumpWidget(reminderApp(auth, store, service, overallService: overall));
    await t.pumpAndSettle();
    expect(find.text('You finished Season 1'), findsOneWidget);
    expect(find.byType(SeasonRatingSheet), findsNothing,
        reason:
            'The Home invitation must not interrupt with an automatic sheet');
    expect(overall.reads, 0,
        reason: 'Load the optional score only when the sheet opens');
    await tap('Rate Season 1');
    expect(find.text('Not rated yet'), findsNothing,
        reason: 'An unloaded overall score must not be described as unrated');
    final route = ModalRoute.of(t.element(find.byType(SeasonRatingSheet)))!;
    expect((route as ModalBottomSheetRoute).useSafeArea, isTrue);
    expect(
        route.navigator,
        Navigator.of(t.element(find.byType(SeasonRatingSheet)),
            rootNavigator: true));
    final slider = find.byType(Slider);
    await t.ensureVisible(slider);
    await t.drag(slider, const Offset(70, 0));
    await t.pump();
    final selected = t.widget<Slider>(slider).value;
    expect(selected, inInclusiveRange(1, 10));
    expect(selected * 2, (selected * 2).roundToDouble());
    await tap('Update overall rating');
    await tap('9');
    expect(t.widget<Slider>(slider).value, selected,
        reason: 'Editing overall must preserve the separate season draft');
    await tap('Save overall rating');
    expect(
        find.text('Your rating couldn’t be saved. Try again.'), findsOneWidget);
    expect(service.saves, isEmpty);
    overall.failSave = false;
    await tap('Save overall rating');
    expect(overall.saves.single, (95396, auth.dbUser!.id, 9, 'recommend'));
    expect(service.saves, isEmpty,
        reason: 'Saving overall never writes the season');
    expect(t.widget<Slider>(slider).value, selected);
    await tap('Save season rating');
    expect(find.text('Your season rating couldn’t be saved. Please try again.'),
        findsOneWidget);
    expect(service.saves, isEmpty);
    expect(await store.pending(auth.dbUser!.id), isNotNull);
    service.failSave = false;
    await tap('Save season rating');
    expect(service.saves.single, (auth.dbUser!.id, 95396, 1, selected));
    expect(auth.changes, 2);
    expect(find.byType(SeasonRatingSheet), findsNothing);
    expect(find.byType(SeasonRatingReminderCard), findsNothing);
    expect(await store.pending(auth.dbUser!.id), isNull);
    final reads = service.showReads + service.ratingReads;
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(reminderApp(auth, store, service));
    await t.pumpAndSettle();
    expect(find.byType(SeasonRatingReminderCard), findsNothing);
    expect(service.showReads + service.ratingReads, reads,
        reason:
            'Retired invitations must not create background catalogue reads');
    service.current = reminderShow(number: 2);
    service.rating = null;
    await store.observe(auth.dbUser!.id,
        reminderShow(complete: false, number: 2), service.current,
        isCurrent: () => true);
    await t.pumpAndSettle();
    expect(find.text('You finished Season 2'), findsOneWidget);
    await tap('Not now');
    expect(find.byType(SeasonRatingReminderCard), findsNothing);
    await store.observe(auth.dbUser!.id,
        reminderShow(complete: false, number: 2), service.current,
        isCurrent: () => true);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(reminderApp(auth, store, service));
    await t.pumpAndSettle();
    expect(find.byType(SeasonRatingReminderCard), findsNothing);
    expect(t.takeException(), isNull);
  } finally {
    await t.pumpWidget(const SizedBox());
    store.dispose();
    auth.dispose();
  }
}
