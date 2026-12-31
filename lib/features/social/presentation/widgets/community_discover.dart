import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import 'community_media.dart';
import 'community_watchlist_button.dart';

class DiscoveryRankingButton extends StatelessWidget {
  const DiscoveryRankingButton({super.key, required this.seriesOnly});
  final bool seriesOnly;

  @override
  Widget build(BuildContext context) => TextButton.icon(
      style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          foregroundColor: context.colors.light),
      onPressed: () => showFlixiePromptSheet<void>(
          context: context,
          builder: (sheet) => FlixiePromptSheetContent(
                  title: const Text('How Discover works'),
                  content: Text(
                      '${seriesOnly ? 'Popular Korean drama series' : 'Popular films and shows'} get a boost from recent high ratings by community members.\n\n'
                      'The score is the average of each member’s latest public rating. The count shows how many members contributed.'
                      '${seriesOnly ? '' : '\n\nIf you’ve chosen to rate films first, scores stay hidden until you rate the film.'}',
                      style: const TextStyle(fontSize: 14, height: 1.5)),
                  actions: [
                    FilledButton(
                        onPressed: () => Navigator.pop(sheet),
                        child: const Text('Got it'))
                  ])),
      icon: const Icon(Icons.info_outline, size: 17),
      label: const Text('Ranking',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)));
}

/// Keep the server's ranking across pages. Build one row at a time so that
/// long titles and text scaling can set each row's height independently.
class CommunityDiscover extends StatelessWidget {
  const CommunityDiscover(
      {super.key, required this.items, required this.communityName});
  final List<Map<String, dynamic>> items;
  final String communityName;

  @override
  Widget build(BuildContext context) =>
      SliverLayoutBuilder(builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final columns =
            (constraints.crossAxisExtent / (106 * scale.clamp(1.0, 2.5)))
                .floor()
                .clamp(1, 5);
        final moreRows = ((items.length - 1) / columns).ceil();
        return SliverList.builder(
            itemCount: 1 + moreRows,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _DiscoveryTitle(
                          row: items.first,
                          communityName: communityName,
                          featured: true),
                      if (moreRows > 0)
                        Padding(
                            padding: const EdgeInsets.only(top: 20, bottom: 10),
                            child: Text('More from $communityName',
                                style: const TextStyle(
                                    fontSize: 18,
                                    height: 1.3,
                                    fontWeight: FontWeight.w800))),
                    ]);
              }
              final start = 1 + (index - 1) * columns;
              return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (int column = 0; column < columns; column++) ...[
                          if (column > 0) const SizedBox(width: 12),
                          Expanded(
                              child: start + column < items.length
                                  ? _DiscoveryTitle(
                                      row: items[start + column],
                                      communityName: communityName)
                                  : const SizedBox.shrink()),
                        ]
                      ]));
            });
      });
}

class _DiscoveryTitle extends StatelessWidget {
  const _DiscoveryTitle(
      {required this.row, required this.communityName, this.featured = false});
  final Map<String, dynamic> row;
  final String communityName;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final show = row['kind'] == 'show';
    final id = row['id'] as int;
    final title = row['title'] as String;
    final path = row['posterPath'] as String?;
    final type = show ? 'Show' : 'Film';
    final year = row['year']?.toString();
    final yearAndType = [
      if (featured && year != null) year,
      type,
      if (!featured && year != null) year
    ].join(' · ');
    final count = row['count'] as int? ?? 0;
    final average = row['average'] as num?;
    final hidden = hideMovieRatings(context, id, isShow: show);
    final item = ActivityListItem(
        id: 'discover:${row['kind']}:$id',
        userId: '',
        username: '',
        firstName: '',
        removed: false,
        createdAt: '',
        updatedAt: '',
        type: show ? ActivityListType.showReview : ActivityListType.movieReview,
        movieId: show ? null : id,
        showId: show ? id : null,
        mediaTitle: title,
        mediaPosterPath: path);
    void open() => context.push('/${show ? 'shows' : 'movies'}/$id');
    final meta = TextStyle(
        fontSize: featured ? 14 : 12, height: 1.4, color: context.colors.light);
    final info =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      InkWell(
          onTap: open,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: TextStyle(
                    fontSize: featured ? 23 : 14,
                    height: 1.3,
                    fontWeight: FontWeight.w800,
                    color: context.colors.textPrimary)),
            const SizedBox(height: 3),
            Text(yearAndType, style: meta),
          ])),
      SizedBox(height: featured ? 13 : 6),
      if (hidden || average == null)
        Text(
            hidden
                ? 'Rate first to reveal community scores'
                : 'No community ratings yet',
            style: TextStyle(
                color: context.colors.light, height: 1.5, fontSize: 14))
      else
        Row(children: [
          Icon(Icons.star_rounded,
              color: context.colors.secondaryTint, size: featured ? 21 : 16),
          const SizedBox(width: 3),
          Flexible(
              child: Text('${average.toStringAsFixed(1)}/10',
                  style: TextStyle(
                      color: context.colors.secondaryTint,
                      fontSize: featured ? 18 : 14,
                      fontWeight: FontWeight.w800))),
        ]),
      if (count > 0)
        Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
                '$count ${featured ? '$communityName ' : ''}${count == 1 ? 'member' : 'members'}',
                style: meta)),
      if (featured) const SizedBox(height: 12),
      CommunityWatchlistButton(
          key: ValueKey(item.id),
          item: item,
          featured: featured,
          compact: !featured),
    ]);
    return LayoutBuilder(
        key: ValueKey('discovery-card:${row['kind']}:$id'),
        builder: (context, box) {
          final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final side = featured && box.maxWidth >= 155 * scale + 106;
          final width = featured
              ? (box.maxWidth * .34).clamp(104.0, 156.0)
              : box.maxWidth.clamp(0.0, 176.0);
          final poster = Semantics(
              button: true,
              label: 'Open $title',
              child: InkWell(
                  borderRadius: BorderRadius.circular(9),
                  onTap: open,
                  child: CommunityPoster(path: path, width: width)));
          if (side) {
            return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  poster,
                  const SizedBox(width: 16),
                  Expanded(child: info)
                ]);
          }
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [poster, const SizedBox(height: 8), info]);
        });
  }
}
