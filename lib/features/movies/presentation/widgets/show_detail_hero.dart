import 'regional_title_info.dart';
import 'media_hero_icon_button.dart';
import '../../domain/release_status.dart';
import 'unreleased_status_label.dart';
import 'media_backdrop_inset.dart';
import 'show_status_badge.dart';
import 'movie_header_backdrop.dart';
import 'movie_detail_hero_tokens.dart';
import 'package:flixie_app/features/movies/presentation/widgets/show_detail_images.dart';
import 'package:flixie_app/core/widgets/flixie_back_button.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'rating_score_info_sheet.dart';
import 'package:flutter/material.dart';

import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/app/theme/app_theme.dart';

class ShowDetailHero extends StatefulWidget {
  const ShowDetailHero(
      {super.key,
      required this.show,
      this.onShare,
      this.region,
      this.animateBackdropInset = false});
  final bool animateBackdropInset;
  final TvShow show;
  final String? region;
  final VoidCallback? onShare;
  @override
  State<ShowDetailHero> createState() => _ShowDetailHeroState();
}

class _ShowDetailHeroState extends State<ShowDetailHero> {
  @override
  Widget build(BuildContext context) {
    final show = widget.show;
    return SliverToBoxAdapter(
      child: LayoutBuilder(builder: (context, constraints) {
        final safeTop = MediaQuery.paddingOf(context).top;
        final hasBackdrop = show.backdropPath?.trim().isNotEmpty == true;
        final stacked = constraints.maxWidth < 330 ||
            MediaQuery.textScalerOf(context).scale(1) > 1.3;
        final posterWidth = (constraints.maxWidth *
                (constraints.maxWidth < 500
                    ? MovieDetailHeroTokens.posterCompactWidthFactor
                    : MovieDetailHeroTokens.posterRegularWidthFactor))
            .clamp(MovieDetailHeroTokens.posterMinWidth,
                MovieDetailHeroTokens.posterMaxWidth);
        final poster = SizedBox(
          width: posterWidth,
          child: AspectRatio(
            aspectRatio: 2 / 3,
            child: InkWell(
              onTap: () => _showPosterViewer(show),
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.horizontal(right: Radius.circular(12)),
                child: ShowPoster(path: show.posterPath, hero: true),
              ),
            ),
          ),
        );
        final info = Padding(
          // Without backdrop space a wrapping title can reach the share button.
          padding: EdgeInsets.only(
              right: 16,
              top: !stacked && !hasBackdrop && widget.onShare != null
                  ? MovieDetailHeroTokens.heroSurfaceTopPadding
                  : 0),
          child: _buildHeroInformation(show, compact: true),
        );
        return Stack(children: [
          if (hasBackdrop)
            Positioned.fill(
                child: MovieHeaderBackdrop(path: show.backdropPath!.trim())),
          MediaBackdropInset(
            animate: widget.animateBackdropInset,
            hasBackdrop: hasBackdrop,
            width: constraints.maxWidth,
            top: safeTop,
            bottom: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (stacked)
                  Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        poster,
                        const SizedBox(height: 16),
                        Padding(
                            padding: const EdgeInsets.only(left: 16),
                            child: info)
                      ])
                else
                  Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    poster,
                    const SizedBox(width: 12),
                    Expanded(child: info)
                  ]),
              ],
            ),
          ),
          Positioned(
            top: safeTop + MovieDetailHeroTokens.heroControlsTopInset,
            left: MovieDetailHeroTokens.pageHorizontalPadding,
            child: _heroIconButton(
              icon: flixieBackIcon(context,
                  backIcon: Icons.arrow_back_ios_new_rounded),
              onTap: () => flixieBackOrHome(context),
            ),
          ),
          if (widget.onShare != null)
            Positioned(
              top: safeTop + MovieDetailHeroTokens.heroControlsTopInset,
              right: MovieDetailHeroTokens.pageHorizontalPadding,
              child: _heroIconButton(
                  icon: Icons.ios_share_rounded, onTap: widget.onShare!),
            ),
        ]);
      }),
    );
  }

  Widget _buildHeroInformation(TvShow show, {required bool compact}) {
    final unreleased = isShowNotReleasedYet(show);
    final years = unreleased ? null : showYearRange(show);
    final seasons = show.numberOfSeasons ?? show.seasons.length;
    final metadata = [
      if (years != null) years,
      if (seasons > 0) '$seasons ${seasons == 1 ? 'season' : 'seasons'}'
    ];
    final metadataStyle =
        TextStyle(color: context.colors.light, fontSize: 14, height: 1.4);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(show.name,
            style: TextStyle(
                color: context.colors.textPrimary,
                fontSize: compact ? 24 : 28,
                height: 1.02,
                fontWeight: FontWeight.w900)),
        if (unreleased)
          UnreleasedStatusLabel(date: show.firstAirDate, status: show.status),
        const SizedBox(height: 4),
        _ShowScoreBadge(
          show: show,
          alignBottom: metadata.isEmpty,
          onTap: () => _showFlixScoreInfo(context),
        ),
        if (widget.region != null)
          RegionalTitleInfo(
              id: show.id,
              region: widget.region!,
              isShow: true,
              compact: true,
              metadata: metadata,
              metadataStyle: metadataStyle)
        else if (metadata.isNotEmpty)
          Text(metadata.join('  ·  '), style: metadataStyle),
      ],
    );
  }

  void _showPosterViewer(TvShow show) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 260),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (context, animation, secondaryAnimation) =>
            FullScreenShowPoster(show: show),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  Widget _heroIconButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return MediaHeroIconButton(
      icon: icon,
      onPressed: onTap,
      label: icon == Icons.ios_share_rounded
          ? 'Share show'
          : icon == Icons.home_outlined
              ? 'Home'
              : 'Back',
      color: icon == Icons.ios_share_rounded
          ? const Color(0xFF5599FF)
          : Colors.white,
    );
  }

  void _showFlixScoreInfo(BuildContext context) {
    showRatingScoreInfoSheet(context,
        isShow: true,
        usesFlixScore: widget.show.usesFlixScore,
        hasScore: widget.show.displayScore != null);
  }
}

class _ShowScoreBadge extends StatelessWidget {
  const _ShowScoreBadge(
      {required this.show, required this.alignBottom, required this.onTap});

  final TvShow show;
  final bool alignBottom;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final score = show.displayScore;
    final hasScore = score != null;
    final alignment = alignBottom ? Alignment.bottomLeft : Alignment.centerLeft;
    final color = !hasScore
        ? context.colors.medium
        : score >= 8
            ? context.colors.success
            : score >= 7
                ? context.colors.tertiary
                : score >= 6
                    ? context.colors.warning
                    : context.colors.danger;

    if (!hasScore) {
      return TextButton.icon(
        onPressed: onTap,
        style: TextButton.styleFrom(
            minimumSize: const Size(0, 48),
            padding: EdgeInsets.zero,
            alignment: alignment),
        icon: Icon(Icons.info_outline_rounded, size: 20, color: color),
        label: Text('No ratings yet',
            style: TextStyle(fontSize: 12, height: 20 / 12, color: color)),
      );
    }
    return Wrap(
      crossAxisAlignment:
          alignBottom ? WrapCrossAlignment.end : WrapCrossAlignment.center,
      children: [
        FlixiePill.label(
            compact: false,
            avatar: Icon(Icons.star_rounded, color: color),
            label: Text('${score.toStringAsFixed(1)}/10')),
        IconButton(
            tooltip: 'About show ratings',
            onPressed: onTap,
            padding: EdgeInsets.only(left: 4, bottom: alignBottom ? 6 : 0),
            alignment: alignment,
            constraints: const BoxConstraints.tightFor(width: 44, height: 48),
            icon: Icon(Icons.info_outline_rounded,
                size: 20, color: context.colors.light)),
      ],
    );
  }
}
