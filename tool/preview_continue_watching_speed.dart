// Debug-only fictional fixture. No account, database or network writes.
import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/flixie_wordmark.dart';
import 'package:flixie_app/features/home/data/home_continue_watching_data_service.dart';
import 'package:flixie_app/features/home/models/home_episode_progress.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_personal_section.dart';
import 'package:flixie_app/models/continue_watching_show.dart';
import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/models/user.dart';

void main() {
  if (!kDebugMode) throw StateError('Local fixture only');
  WidgetsFlutterBinding.ensureInitialized();
  WidgetsBinding.instance.ensureSemantics();
  // Prevent accidental backend traffic from this isolated fixture.
  // ignore: invalid_use_of_visible_for_testing_member
  ApiClient.useClientForTesting(
      MockClient((_) async => http.Response('{}', 503)));
  runApp(const ContinueSpeedPreview());
}

class _PreviewAuth extends ChangeNotifier implements AuthProvider {
  @override
  final dbUser = const User(
      id: 'fictional-casey',
      username: 'Casey',
      email: 'casey@example.invalid',
      iconColorId: 0,
      darkMode: true,
      completedSetup: true);
  @override
  int activityVersion = 0;
  @override
  void markActivityChanged() {
    activityVersion++;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _PreviewEpisodes extends HomeContinueWatchingDataService {
  bool checking = false;
  final reads = ValueNotifier(0);
  final watched = <int>{1, 2};
  TvShow get show => TvShow(id: 15621, name: 'The Newsroom', episodes: [
        for (var i = 1; i <= 10; i++)
          TvEpisode(
              id: i,
              seasonNumber: 1,
              episodeNumber: i,
              name: 'Episode $i',
              airDate: '2020-01-01',
              watched: watched.contains(i))
      ]);
  @override
  Future<HomeEpisodeSnapshot> load(String owner, int showId) async {
    reads.value++;
    await Future<void>.delayed(
        checking ? const Duration(days: 1) : const Duration(milliseconds: 250));
    return HomeEpisodeSnapshot(show, supportsQuickActions: true);
  }

  @override
  Future<String> log(String owner, int showId, int episodeId,
      {DateTime? watchedAt}) async {
    watched.add(episodeId);
    return '2026-11-14T12:00:00.000Z';
  }

  @override
  Future<int> undo(HomeEpisodeUndo change,
      {required bool Function() isCurrent}) async {
    if (!isCurrent()) return 0;
    watched.removeAll(change.revisions.keys);
    return change.revisions.length;
  }

  ContinueWatchingShow summary(bool cached) {
    final next = HomeEpisodeProgress(show).next;
    return ContinueWatchingShow(
        showId: 15621,
        name: show.name,
        watchedEpisodes: watched.length,
        totalEpisodes: 10,
        completionPercent: watched.length * 10,
        isCached: cached,
        quickProgress: checking || next == null
            ? null
            : ContinueWatchingQuickProgress(
                episodeId: next.id,
                seasonNumber: 1,
                episodeNumber: next.episodeNumber,
                airDate: '2020-01-01',
                seasonWatchedEpisodes: watched.length,
                seasonTotalEpisodes: 10,
                supportsQuickActions: true));
  }
}

class ContinueSpeedPreview extends StatefulWidget {
  const ContinueSpeedPreview({super.key});
  @override
  State<ContinueSpeedPreview> createState() => _ContinueSpeedPreviewState();
}

class _ContinueSpeedPreviewState extends State<ContinueSpeedPreview> {
  final auth = _PreviewAuth(), service = _PreviewEpisodes();
  bool cached = false;
  bool large = false, light = false;
  @override
  void initState() {
    super.initState();
    registerExtension('ext.flixie.previewConfigure', (_, parameters) async {
      setState(() {
        service.checking = parameters['state'] == 'checking';
        large = parameters['large'] == 'true';
        light = parameters['light'] == 'true';
      });
      await WidgetsBinding.instance.endOfFrame;
      return ServiceExtensionResponse.result(jsonEncode({
        'checking': service.checking,
        'large': large,
        'light': light,
      }));
    });
  }

  @override
  void dispose() {
    auth.dispose();
    service.reads.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            Provider<HomeContinueWatchingDataService>.value(value: service),
          ],
          child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(large ? 2 : 1)),
                  child: child!),
              home: Scaffold(
                  backgroundColor:
                      light ? AppTheme.lightTheme.colorScheme.surface : null,
                  appBar: AppBar(title: const FlixieWordmark(fontSize: 29)),
                  body: SingleChildScrollView(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                        const Padding(
                            padding: EdgeInsets.all(16),
                            child:
                                Text('LOCAL DEMO · Continue Watching actions')),
                        Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Wrap(spacing: 8, children: [
                              TextButton(
                                  onPressed: () => setState(() =>
                                      service.checking = !service.checking),
                                  child: const Text('Check progress')),
                              TextButton(
                                  onPressed: () =>
                                      setState(() => cached = !cached),
                                  child: Text(cached
                                      ? 'Fresh progress'
                                      : 'Saved copy')),
                              TextButton(
                                  onPressed: () =>
                                      setState(() => large = !large),
                                  child: const Text('Text size')),
                              TextButton(
                                  onPressed: () =>
                                      setState(() => light = !light),
                                  child: const Text('Theme')),
                            ])),
                        Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: ValueListenableBuilder(
                                valueListenable: service.reads,
                                builder: (_, reads, __) =>
                                    Text('Episode detail reads: $reads'))),
                        ListenableBuilder(
                            listenable: auth,
                            builder: (_, __) => HomePersonalSection(
                                key: ValueKey(service.checking),
                                loading: true,
                                latestDiary: null,
                                continueWatching: [service.summary(cached)],
                                onContinue: (_) {},
                                onLog: (_) {})),
                      ])))));
}
