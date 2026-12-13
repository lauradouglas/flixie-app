import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import '../../data/watchlist_opportunity_service.dart';
import '../../models/watchlist_opportunity.dart';
import '../controllers/watchlist_opportunity_controller.dart';
import 'watchlist_opportunity_shortcuts.dart';

class _PreviewService extends WatchlistOpportunityService {
  @override
  Future<WatchlistOpportunityBatch> load(List<int> ids) async =>
      WatchlistOpportunityBatch([
        for (final id in ids)
          WatchlistOpportunity(
              movieId: id,
              onServices: id != 3,
              recentProviders: id == 1 ? ['Disney+'] : [],
              cinemaDate: id == 2 ? '2026-11-01' : null,
              cinemaChecked: true),
      ], 'GB', true);
}

@Preview(name: 'Saved-film shortcuts', group: 'Watchlist', size: Size(390, 640))
@Preview(
    name: 'Saved-film shortcuts · large text',
    group: 'Watchlist',
    size: Size(320, 760),
    textScaleFactor: 2)
@Preview(
    name: 'Saved-film shortcuts · tablet',
    group: 'Watchlist',
    size: Size(820, 640))
Widget watchlistOpportunityPreview() => const _Preview();

class _Preview extends StatefulWidget {
  const _Preview();
  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  late final controller =
      WatchlistOpportunityController(service: _PreviewService())
        ..sync('fictional', [1, 2, 3], 'GB', [337]);
  WatchlistOpportunityKind? active;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Theme(
      data: AppTheme.darkTheme,
      child: Builder(
          builder: (context) => Scaffold(
                backgroundColor: context.colors.background,
                appBar: AppBar(title: const Text('Watchlist')),
                body: SingleChildScrollView(
                    child: ListenableBuilder(
                        listenable: controller,
                        builder: (context, _) => WatchlistOpportunityShortcuts(
                            controller: controller,
                            active: active,
                            onSelected: (value) =>
                                setState(() => active = value),
                            onSetup: () {}))),
              )));
}
