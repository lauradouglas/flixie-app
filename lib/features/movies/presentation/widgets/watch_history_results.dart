import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/skeleton.dart';
import 'package:flixie_app/core/widgets/load_failure_notice.dart';
import '../controllers/watch_history_controller.dart';

/// Both the compact Watched tab and standalone grid page on demand.
class WatchHistoryResults extends StatelessWidget {
  const WatchHistoryResults(
      {super.key,
      required this.history,
      required this.compact,
      required this.searching,
      required this.buildEntry});
  final WatchHistoryController history;
  final bool compact, searching;
  final IndexedWidgetBuilder buildEntry;

  @override
  Widget build(BuildContext context) {
    if (history.loading) return const ContentListSkeleton();
    final error = history.error;
    final items = history.items;
    final notice = error == null
        ? null
        : LoadFailureNotice(
            message: error,
            onRetry: history.refresh,
            retrying: history.refreshing);
    if (items.isEmpty && notice != null) {
      return Center(child: SingleChildScrollView(child: notice));
    }
    return Column(children: [
      if (notice != null) notice,
      Expanded(
          child: RefreshIndicator(
        onRefresh: history.refresh,
        child: items.isEmpty ? _empty(context) : _list(context),
      )),
      if (history.pageFailed)
        LoadFailureNotice(
            message: 'Couldn’t load more titles.',
            onRetry: history.loadMore,
            retrying: history.loadingMore),
      if (history.loadingMore) const LinearProgressIndicator(),
    ]);
  }

  Widget _list(BuildContext context) {
    final count = history.items.length;
    final key = PageStorageKey(
        history.shows ? 'watched-shows-list' : 'watched-films-list');
    const padding = EdgeInsets.fromLTRB(16, 0, 16, 24);
    final child = compact
        ? ListView.separated(
            key: key,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: padding,
            itemCount: count,
            separatorBuilder: (context, _) =>
                Divider(color: context.colors.tabBarBorder, height: 25),
            itemBuilder: buildEntry,
          )
        : GridView.builder(
            key: key,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: .48,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12),
            itemCount: count,
            itemBuilder: buildEntry,
          );
    return NotificationListener<ScrollNotification>(
        onNotification: (event) {
          if (event.depth == 0 &&
              event.metrics.extentAfter < 300 &&
              history.hasMore &&
              !history.pageFailed &&
              !history.loadingMore) {
            history.loadMore();
          }
          return false;
        },
        child: child);
  }

  Widget _empty(BuildContext context) {
    return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          if (!history.shows) ...[
            Icon(Icons.history, size: 64, color: context.colors.medium),
            const SizedBox(height: 16),
          ],
          Text(
              history.shows
                  ? (searching ? 'No matching shows.' : 'No watched shows yet.')
                  : (searching ? 'No films found' : 'No watch history yet'),
              textAlign: TextAlign.center,
              style: TextStyle(color: context.colors.medium, fontSize: 14))
        ]);
  }
}
