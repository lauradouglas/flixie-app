import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/features/saved_for_us/presentation/controllers/saved_for_us_controller.dart';
import 'package:flixie_app/features/saved_for_us/presentation/widgets/save_for_us_sheet.dart';
import 'package:flixie_app/l10n/localization.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/show.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/show_detail_controller.dart';
import '../show_detail_action_flow.dart';
import 'media_detail_action.dart';
import 'media_watch_buttons.dart';

/// The parent listens to the show controller and owns the current viewer.
class ShowWatchActions extends StatelessWidget {
  const ShowWatchActions({
    super.key,
    required this.show,
    required this.next,
    required this.data,
    required this.flow,
  });

  final TvShow show;
  final TvEpisode? next;
  final ShowDetailController data;
  final ShowDetailActionFlow flow;

  @override
  Widget build(BuildContext context) {
    final next = this.next;
    final signedIn = data.auth.dbUser != null;
    final canShare = context
        .select<SavedForUsController?, bool>((state) => state?.owner != null);
    final marking = next != null &&
        (data.updatingRange ||
            data.updatingEpisodeIds.contains(next.id) ||
            data.updatingSeasonNumbers.contains(next.seasonNumber));
    final enabled = data.updatingAction == null;
    final rating = data.userRating;
    final rate = _tracked(
        'rate', enabled && !data.isRatingLoading ? flow.showRatingSheet : null);
    final shortcuts = [
      if (next != null)
        MediaDetailAction(
          compact: true,
          mutedLabel: true,
          icon:
              rating == null ? Icons.star_outline_rounded : Icons.star_rounded,
          label: 'Rate show',
          badge: rating == null ? null : 'Your $rating/10',
          isActive: rating != null,
          isLoading: data.isRatingLoading,
          onTap: rate,
        ),
      if (signedIn) ...[
        MediaDetailAction(
          compact: true,
          mutedLabel: true,
          icon: data.isFavorite ? Icons.favorite : Icons.favorite_outline,
          label: context.l10n.favourite,
          isActive: data.isFavorite,
          isLoading: data.updatingAction == ShowDetailAction.favorite,
          onTap: _tracked('favourite', enabled ? flow.toggleFavorite : null),
        ),
        MediaDetailAction(
          compact: true,
          mutedLabel: true,
          icon: data.myListsContainingShow.isNotEmpty
              ? Icons.playlist_add_check_rounded
              : Icons.playlist_add_rounded,
          label: 'List',
          isActive: data.myListsContainingShow.isNotEmpty,
          isLoading: data.listsContainingShowLoading,
          onTap: _tracked('list', enabled ? flow.showAddToListSheet : null),
        ),
        if (canShare)
          MediaDetailAction(
            compact: true,
            mutedLabel: true,
            icon: Icons.people_alt_outlined,
            label: 'Save for us',
            isActive: false,
            isLoading: false,
            onTap: enabled
                ? () => showSaveForUs(
                        context,
                        MovieShort(
                            id: show.id,
                            name: show.name,
                            poster: show.posterPath,
                            mediaType: 'show'), ensureSaved: () async {
                      if (!data.inWatchlist) {
                        await flow.toggleWatchlist(forPair: true);
                      }
                      return flow.mounted && data.inWatchlist;
                    })
                : null,
          ),
      ],
    ];

    final saving = next == null ? data.isRatingLoading : marking;
    final primaryLabel = switch (next) {
      _ when saving => 'Saving…',
      null => rating == null ? 'Rate show' : 'Your $rating/10',
      _ => 'Mark E${next.episodeNumber} watched',
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      MediaWatchButtons(
        label: primaryLabel,
        semanticLabel: next == null || marking
            ? null
            : 'Mark season ${next.seasonNumber} episode ${next.episodeNumber} watched',
        icon: next == null ? Icons.star_rounded : Icons.check_rounded,
        episodeNumber: next?.episodeNumber,
        onPressed: next == null
            ? rate
            : marking
                ? null
                : () => flow.setEpisodeWatched(next, true),
        saved: data.inWatchlist,
        saving: data.updatingAction == ShowDetailAction.watchlist,
        onWatchlist:
            _tracked('watchlist', enabled ? flow.toggleWatchlist : null),
      ),
      if (shortcuts.isNotEmpty) ...[
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, constraints) {
          final twoRows = shortcuts.length > 2 &&
              constraints.maxWidth <
                  shortcuts.length *
                      MediaQuery.textScalerOf(context).scale(12) *
                      6;
          if (twoRows) {
            return Wrap(runSpacing: 8, children: [
              for (final item in shortcuts)
                SizedBox(width: constraints.maxWidth / 2, child: item),
            ]);
          }
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final item in shortcuts) Expanded(child: item),
          ]);
        }),
      ],
    ]);
  }

  VoidCallback? _tracked(String action, VoidCallback? callback) {
    if (callback == null) return null;
    return () {
      flow.context
          .read<AnalyticsController?>()
          ?.detailActionTapped(contentType: 'show', action: action);
      callback();
    };
  }
}
