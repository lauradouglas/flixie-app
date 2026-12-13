import 'regional_title_info.dart';
import '../../domain/release_status.dart';
import 'unreleased_status_label.dart';
import 'package:flixie_app/features/movies/presentation/trailers/trailer_player_sheet.dart';
import 'media_backdrop_inset.dart';
import 'movie_header_backdrop.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'media_hero_icon_button.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_back_button.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flixie_app/models/movie.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'full_screen_movie_poster.dart';
import 'movie_detail_hero_tokens.dart';

class MovieDetailHero extends StatefulWidget {
  const MovieDetailHero(
      {super.key,
      required this.movie,
      required this.onShowScoreInfo,
      this.onShare,
      this.region,
      this.animateBackdropInset = false});
  final bool animateBackdropInset;
  final Movie movie;
  final String? region;
  final VoidCallback onShowScoreInfo;
  final VoidCallback? onShare;
  @override
  State<MovieDetailHero> createState() => _MovieDetailHeroState();
}

class _MovieDetailHeroState extends State<MovieDetailHero> {
  /// Formats the hero release date as year-only, or full date when released this year.
  String _formatHeroReleaseDate(String? iso) {
    final dt = DateTime.tryParse(iso ?? '');
    if (dt == null) return '';

    if (dt.year == DateTime.now().year) {
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
    }

    return '${dt.year}';
  }

  /// Formats runtime in minutes to "Xh Ym".
  String _formatRuntime(int? minutes) {
    if (minutes == null || minutes <= 0) return '';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0) return '${m}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }

  Widget _heroIconButton({
    required IconData icon,
    required VoidCallback onTap,
    String? label,
    Color? color,
  }) {
    return MediaHeroIconButton(
        icon: icon,
        label: label ?? (icon == Icons.home_outlined ? 'Home' : 'Back'),
        color: color ?? Colors.white,
        onPressed: onTap);
  }

  @override
  Widget build(BuildContext context) {
    final movie = widget.movie;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 500;
        final tablet = constraints.maxWidth >= 560;
        final safeTop = MediaQuery.paddingOf(context).top;
        final hasBackdrop = movie.backdropPath?.trim().isNotEmpty == true;
        final heroScrimHeight =
            safeTop + MovieDetailHeroTokens.heroTopScrimHeight;
        final posterWidth = (constraints.maxWidth *
                (compact
                    ? MovieDetailHeroTokens.posterCompactWidthFactor
                    : MovieDetailHeroTokens.posterRegularWidthFactor))
            .clamp(MovieDetailHeroTokens.posterMinWidth,
                tablet ? 220.0 : MovieDetailHeroTokens.posterMaxWidth);

        final stacked = constraints.maxWidth < 330 ||
            (MediaQuery.textScalerOf(context).scale(1) > 1.3 &&
                constraints.maxWidth < 700);
        return Stack(
          children: [
            if (hasBackdrop)
              Positioned.fill(
                  child: MovieHeaderBackdrop(path: movie.backdropPath!.trim())),
            Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: constraints.maxWidth >= 700 ? 24 : 0),
              child: MediaBackdropInset(
                animate: widget.animateBackdropInset,
                hasBackdrop: hasBackdrop,
                width: constraints.maxWidth,
                top: safeTop + MovieDetailHeroTokens.heroSurfaceTopPadding,
                bottom: MovieDetailHeroTokens.heroSurfaceBottomPadding,
                child: Flex(
                  direction: stacked ? Axis.vertical : Axis.horizontal,
                  crossAxisAlignment: stacked
                      ? CrossAxisAlignment.start
                      : CrossAxisAlignment.end,
                  children: [
                    SizedBox(
                      width: posterWidth.toDouble(),
                      child: AspectRatio(
                        aspectRatio: MovieDetailHeroTokens.posterAspectRatio,
                        child: ClipRRect(
                          borderRadius: tablet
                              ? BorderRadius.circular(12)
                              : const BorderRadius.only(
                                  topLeft: Radius.circular(
                                      MovieDetailHeroTokens.posterCornerRadius),
                                  topRight: Radius.circular(
                                      MovieDetailHeroTokens.posterRightRadius),
                                  bottomLeft: Radius.circular(
                                      MovieDetailHeroTokens.posterCornerRadius),
                                  bottomRight: Radius.circular(
                                      MovieDetailHeroTokens.posterRightRadius),
                                ),
                          child: Hero(
                            tag: 'movie-poster-${movie.id}',
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: movie.posterPath == null
                                    ? null
                                    : () => _showPosterViewer(movie),
                                child: movie.posterPath == null
                                    ? Container(
                                        color: context
                                            .colors.tabBarBackgroundFocused,
                                        child: Icon(Icons.movie_outlined,
                                            color: context.colors.medium,
                                            size: 42),
                                      )
                                    : CachedNetworkImage(
                                        imageUrl:
                                            'https://image.tmdb.org/t/p/w780${movie.posterPath}',
                                        fit: BoxFit.cover,
                                        alignment: Alignment.center,
                                        errorWidget: (_, __, ___) => Center(
                                          child: Icon(Icons.movie_outlined,
                                              color: context.colors.medium,
                                              size: 42),
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: MovieDetailHeroTokens.heroColumnGap),
                    Expanded(
                      flex: stacked ? 0 : 1,
                      child: Padding(
                        padding: const EdgeInsets.only(
                          right: MovieDetailHeroTokens.heroContentRightInset,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: EdgeInsets.only(
                                top: compact ? 4 : 6,
                              ),
                              child: _buildTitleBlock(context, movie,
                                  compact: compact),
                            ),
                            SizedBox(
                              height: compact
                                  ? MovieDetailHeroTokens.textBlockGapCompact
                                  : MovieDetailHeroTokens.textBlockGapRegular,
                            ),
                            _buildHeroTmdbScoreBadge(context, movie),
                            SizedBox(
                              height: compact
                                  ? MovieDetailHeroTokens.textBlockGapCompact
                                  : MovieDetailHeroTokens.textBlockGapRegular,
                            ),
                            _buildHeroMetadataRow(movie, compact: compact),
                            if ((movie.tagline ?? '').isNotEmpty) ...[
                              SizedBox(
                                height: compact
                                    ? MovieDetailHeroTokens.textBlockGapCompact
                                    : MovieDetailHeroTokens.textBlockGapRegular,
                              ),
                              Text(
                                movie.tagline!,
                                style: TextStyle(
                                  color: context.colors.light,
                                  fontSize: compact
                                      ? MovieDetailHeroTokens.taglineCompact
                                      : MovieDetailHeroTokens.taglineRegular,
                                  fontWeight: FontWeight.w700,
                                  height:
                                      MovieDetailHeroTokens.taglineLineHeight,
                                ),
                              ),
                            ],
                            if (movie.videos?.any((video) =>
                                    video.videoTypeName.trim().toLowerCase() ==
                                        'trailer' &&
                                    video.key.trim().isNotEmpty) ==
                                true) ...[
                              SizedBox(
                                height: compact
                                    ? MovieDetailHeroTokens.textBlockGapCompact
                                    : MovieDetailHeroTokens.textBlockGapRegular,
                              ),
                              _buildHeroLinks(movie, compact: true),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Container(
                  height: heroScrimHeight,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.3),
                        Colors.black.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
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
                  icon: Icons.ios_share_rounded,
                  label: 'Share',
                  color: const Color(0xFF5599FF),
                  onTap: widget.onShare!,
                ),
              ),
          ],
        );
      },
    );
  }

  void _showPosterViewer(Movie movie) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 260),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (context, animation, secondaryAnimation) =>
            FullScreenMoviePoster(movie: movie),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  // ---- Title + meta --------------------------------------------------------

  Widget _buildTitleBlock(BuildContext context, Movie movie,
      {bool compact = false}) {
    final width = MediaQuery.sizeOf(context).width;
    final titleSize = compact
        ? MovieDetailHeroTokens.titleCompact
        : (width < 700
            ? MovieDetailHeroTokens.titleRegular
            : MovieDetailHeroTokens.titleWide);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(
        movie.title,
        style: TextStyle(
          color: context.colors.white,
          fontSize: titleSize,
          fontWeight: FontWeight.w900,
          height: MovieDetailHeroTokens.titleLineHeight,
          letterSpacing: MovieDetailHeroTokens.titleLetterSpacing,
        ),
      ),
      UnreleasedStatusLabel(date: movie.releaseDate, status: movie.status)
    ]);
  }

  Widget _buildHeroMetadataRow(Movie movie, {required bool compact}) {
    final year = isNotReleasedYet(date: movie.releaseDate, status: movie.status)
        ? ''
        : _formatHeroReleaseDate(movie.releaseDate);
    final runtime = _formatRuntime(movie.runtime);
    final metadata = [year, runtime].where((item) => item.isNotEmpty).toList();

    if (metadata.isEmpty && widget.region == null) {
      return const SizedBox.shrink();
    }

    final style = TextStyle(
      color: context.colors.light
          .withValues(alpha: MovieDetailHeroTokens.metadataAlpha),
      fontSize: compact
          ? MovieDetailHeroTokens.metadataCompact
          : MovieDetailHeroTokens.metadataRegular,
      fontWeight: FontWeight.w700,
      height: MovieDetailHeroTokens.metadataLineHeight,
    );
    if (widget.region != null) {
      return RegionalTitleInfo(
          id: movie.id,
          region: widget.region!,
          compact: true,
          metadata: metadata,
          metadataStyle: style);
    }
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (var index = 0; index < metadata.length; index++) ...[
          if (index > 0) Text('•', style: style),
          Text(metadata[index], style: style),
        ],
      ],
    );
  }

  Widget _buildHeroTmdbScoreBadge(BuildContext context, Movie movie) {
    final scoresHidden = hideMovieRatings(context, movie.id);
    final score = scoresHidden ? null : movie.displayScore;
    final voteCount =
        movie.usesFlixScore ? movie.voteCount : movie.tmdbVoteCount;
    final hasScore = score != null &&
        score.isFinite &&
        score > 0 &&
        score <= 10 &&
        voteCount != 0;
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
          onPressed: widget.onShowScoreInfo,
          icon: const Icon(Icons.info_outline_rounded, size: 20),
          style: TextButton.styleFrom(
              padding: EdgeInsets.zero, alignment: Alignment.centerLeft),
          label: Text(scoresHidden
              ? 'Rate to see scores'
              : voteCount == 0
                  ? 'No ratings yet'
                  : 'Score unavailable'));
    }
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 0,
      children: [
        FlixiePill.label(
          compact: false,
          avatar: Icon(Icons.star_rounded, color: color),
          label: Text('${score.toStringAsFixed(1)}/10'),
        ),
        IconButton(
          tooltip: 'About film ratings',
          padding: const EdgeInsets.only(left: 4),
          alignment: Alignment.centerLeft,
          onPressed: widget.onShowScoreInfo,
          constraints: const BoxConstraints.tightFor(width: 44, height: 48),
          icon: Icon(Icons.info_outline_rounded,
              size: 20, color: context.colors.light),
        ),
      ],
    );
  }

  Widget _buildHeroLinks(Movie movie, {required bool compact}) {
    final videos = movie.videos ?? const [];
    final trailer = videos
        .where((video) =>
            video.videoTypeName.trim().toLowerCase() == 'trailer' &&
            video.key.trim().isNotEmpty)
        .firstOrNull;

    if (trailer == null) return const SizedBox.shrink();

    return _heroTextAction(
      icon: Icons.play_circle_outline_rounded,
      label: 'Watch trailer',
      iconColor: context.colors.danger,
      compact: compact,
      onTap: () => _openTrailer(trailer.key),
    );
  }

  Widget _heroTextAction({
    required IconData icon,
    required String label,
    Color iconColor = FlixieColors.light,
    required bool compact,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius:
          BorderRadius.circular(MovieDetailHeroTokens.textActionRadius),
      child: Padding(
        padding: const EdgeInsets.symmetric(
            vertical: MovieDetailHeroTokens.textActionVerticalPadding),
        child: SizedBox(
          height: compact
              ? MovieDetailHeroTokens.textActionIconCompact
              : MovieDetailHeroTokens.textActionIconRegular,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: iconColor,
                size: compact
                    ? MovieDetailHeroTokens.textActionIconCompact
                    : MovieDetailHeroTokens.textActionIconRegular,
              ),
              const SizedBox(width: 6),
              Center(
                child: Text(
                  label,
                  style: TextStyle(
                    color: context.colors.light,
                    fontSize: compact
                        ? MovieDetailHeroTokens.textActionLabelCompact
                        : MovieDetailHeroTokens.textActionLabelRegular,
                    fontWeight: FontWeight.w600,
                    height: 1,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openTrailer(String trailerUrl) =>
      showTrailerPlayerSheet(context,
          source: trailerUrl, title: '${widget.movie.title} trailer');
}
