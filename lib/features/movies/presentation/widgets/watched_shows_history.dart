import 'watch_history_card.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'write_review_sheet.dart';
import 'package:flixie_app/models/review.dart';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/load_failure_notice.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';

class WatchedShowsHistory extends StatefulWidget {
  const WatchedShowsHistory(
      {super.key,
      required this.query,
      required this.sortBy,
      this.onCountChanged,
      this.compact = false,
      this.active = true});
  final String query, sortBy;
  final bool compact, active;
  final ValueChanged<int>? onCountChanged;
  @override
  State<WatchedShowsHistory> createState() => _WatchedShowsHistoryState();
}

class _WatchedShowsHistoryState extends State<WatchedShowsHistory> {
  List<Map<String, dynamic>> shows = [];
  bool loading = true, failed = false;
  int generation = 0;
  String? viewer;
  bool initialized = false;
  int activityVersion = -1;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.watch<AuthProvider>();
    final id = auth.dbUser?.id;
    if (!initialized || id != viewer) {
      initialized = true;
      viewer = id;
      shows = [];
      generation++;
      activityVersion = -1;
      loading = true;
    }
    if (widget.active && activityVersion != auth.activityVersion) load();
  }

  @override
  void didUpdateWidget(covariant WatchedShowsHistory oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active &&
        !oldWidget.active &&
        activityVersion != context.read<AuthProvider>().activityVersion) {
      load();
    }
  }

  Future<void> load() async {
    final id = viewer, request = ++generation;
    activityVersion = context.read<AuthProvider>().activityVersion;
    if (id == null) {
      setState(() {
        loading = false;
        failed = true;
      });
      return;
    }
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      final result = await UserService.getUserWatchedShows(id);
      if (!mounted || request != generation) return;
      setState(
          () => shows = result.where((s) => s['removed'] != true).toList());
      widget.onCountChanged?.call(shows.length);
    } catch (_) {
      if (mounted && request == generation) setState(() => failed = true);
    } finally {
      if (mounted && request == generation) setState(() => loading = false);
    }
  }

  String title(Map s) =>
      ((s['show'] as Map?)?['title'] ?? s['title'] ?? 'Untitled show')
          .toString();
  String date(Map s) => (s['watchedAt'] ?? s['createdAt'] ?? '').toString();
  @override
  Widget build(BuildContext context) {
    final visible = shows
        .where(
            (s) => title(s).toLowerCase().contains(widget.query.toLowerCase()))
        .toList()
      ..sort((a, b) => switch (widget.sortBy) {
            'titleAsc' => title(a).compareTo(title(b)),
            'titleDesc' => title(b).compareTo(title(a)),
            'dateAsc' => date(a).compareTo(date(b)),
            _ => date(b).compareTo(date(a)),
          });
    return Column(children: [
      if (loading) const LinearProgressIndicator(),
      if (failed)
        LoadFailureNotice(
            message: 'Couldn’t load your watched shows.',
            onRetry: load,
            retrying: loading),
      Expanded(
          child: RefreshIndicator(
              onRefresh: load,
              child: visible.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(24),
                      children: [
                          if (!loading && !failed)
                            Text(widget.query.isEmpty
                                ? 'No watched shows yet.'
                                : 'No matching shows.')
                        ])
                  : _buildList(visible))),
    ]);
  }

  Widget _buildList(List<Map<String, dynamic>> visible) {
    Widget buildEntry(BuildContext context, int index) {
      final show = visible[index];
      final details = show['show'] as Map? ?? show;
      final id = show['showId'] ?? details['id'];
      final watched = DateTime.tryParse(date(show));
      return WatchHistoryCard(
        compact: widget.compact,
        dateLabel: 'Added to watched',
        title: title(show),
        posterPath:
            (details['posterPath'] ?? details['posterImgUrl'])?.toString(),
        rating: (show['rating'] as num?)?.toDouble(),
        formattedDate:
            watched == null ? '' : DateFormat('d MMM yyyy').format(watched),
        onTap: () {
          if (id is int) context.push('/shows/$id');
        },
        onWriteReview: id is int && viewer != null
            ? () => writeReview(
                id, title(show), (show['rating'] as num?)?.toDouble())
            : null,
      );
    }

    if (widget.compact) {
      return ListView.separated(
          key: const PageStorageKey('watched-shows-list'),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          itemCount: visible.length,
          separatorBuilder: (context, _) =>
              Divider(color: context.colors.tabBarBorder, height: 25),
          itemBuilder: buildEntry);
    }
    return GridView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: .48,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12),
        itemCount: visible.length,
        itemBuilder: buildEntry);
  }

  Future<void> writeReview(int id, String name, double? rating) async {
    final userId = viewer;
    if (userId == null) return;
    await showModalBottomSheet<Review>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => WriteReviewSheet(
            showId: id,
            mediaTitle: name,
            initialRating: rating,
            userId: userId,
            onSubmitted: (_) {
              if (mounted && viewer == userId) {
                final auth = context.read<AuthProvider>();
                auth.invalidateCachedReviews();
                auth.markActivityChanged();
              }
            }));
    if (mounted && viewer == userId) await load();
  }
}
