import 'regional_title_info.dart';
import '../../domain/release_status.dart';
import 'unreleased_status_label.dart';
import 'package:flixie_app/features/movies/presentation/trailers/trailer_player_sheet.dart';
import 'media_backdrop_inset.dart';
import 'movie_header_backdrop.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/core/widgets/tmdb_thumbnail.dart';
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
    final trailer = movie.videos
        ?.where((video) =>
            video.videoTypeName.trim().toLowerCase() == 'trailer' &&
            video.key.trim().isNotEmpty)
        .firstOrNull
        ?.key;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 500;
        final tablet = constraints.maxWidth >= 560;
        final safeTop = MediaQuery.paddingOf(context).top;
        final hasBackdrop = movie.backdropPath?.trim().isNotEmpty == true;
        final heroScrimHeight =
            safeTop + MovieDetailHeroTokens.heroTopScrimHeight;
        final height = MediaQuery.sizeOf(context).height;
        final maxPosterWidth = tablet
            ? (height * .30).clamp(128.0, 220.0)
            : MovieDetailHeroTokens.posterMaxWidth;
        final posterWidth =
            (constraints.maxWidth * .32).clamp(96.0, maxPosterWidth);
        final stacked = constraints.maxWidth < 320 ||
            (MediaQuery.textScalerOf(context).scale(14) > 19 &&
                constraints.maxWidth < 560);
        // Let the trailer tap area extend into the space below the artwork.
        // Its visible label and the poster finish on the same line.
        final trailerInset = !stacked && trailer != null ? 18.0 : 0.0;
        final gap = compact
            ? MovieDetailHeroTokens.textBlockGapCompact
            : MovieDetailHeroTokens.textBlockGapRegular;
        return Stack(
          children: [
            if (hasBackdrop)
              Positioned.fill(
                  child: MovieHeaderBackdrop(path: movie.backdropPath!.trim())),
            Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: constraints.maxWidth >= 700
                      ? 24
                      : MovieDetailHeroTokens.movieContentInset),
              child: MediaBackdropInset(
                animate: widget.animateBackdropInset,
                hasBackdrop: hasBackdrop,
                width: constraints.maxWidth,
                artworkHeight: compact || height < 500
                    ? (constraints.maxWidth * .07).clamp(20.0, 34.0)
                    : null,
                top: safeTop + MovieDetailHeroTokens.heroSurfaceTopPadding,
                bottom:
                    MovieDetailHeroTokens.heroToWatchSectionGap - trailerInset,
                child: Flex(
                  direction: stacked ? Axis.vertical : Axis.horizontal,
                  crossAxisAlignment: stacked
                      ? CrossAxisAlignment.start
                      : CrossAxisAlignment.end,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(bottom: trailerInset),
                      child: SizedBox(
                        width: posterWidth.toDouble(),
                        child: AspectRatio(
                          aspectRatio: MovieDetailHeroTokens.posterAspectRatio,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(
                                MovieDetailHeroTokens.posterCornerRadius),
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
                                      : TmdbThumbnail(
                                          image:
                                              TmdbImage.hero(movie.posterPath!),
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
                    ),
                    const SizedBox(
                        width: MovieDetailHeroTokens.heroColumnGap, height: 12),
                    Expanded(
                      flex: stacked ? 0 : 1,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildTitleBlock(context, movie, compact: compact),
                          SizedBox(height: gap),
                          _buildHeroMetadataRow(movie, compact: compact),
                          _buildHeroTmdbScoreBadge(context, movie,
                              last: !stacked && trailer == null),
                          if (trailer != null)
                            _buildTrailer(trailer, trailerInset),
                        ],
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

  Widget _buildHeroTmdbScoreBadge(BuildContext context, Movie movie,
      {required bool last}) {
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
              padding: EdgeInsets.zero,
              alignment: last ? Alignment.bottomLeft : Alignment.centerLeft),
          label: Text(scoresHidden
              ? 'Rate to see scores'
              : voteCount == 0
                  ? 'No ratings yet'
                  : 'Score unavailable'));
    }
    return Wrap(
      crossAxisAlignment:
          last ? WrapCrossAlignment.end : WrapCrossAlignment.center,
      spacing: 0,
      children: [
        FlixiePill.label(
          compact: false,
          avatar: Icon(Icons.star_rounded, color: color),
          label: Text('${score.toStringAsFixed(1)}/10'),
        ),
        IconButton(
          tooltip: 'About film ratings',
          padding: EdgeInsets.only(left: 4, bottom: last ? 6 : 0),
          alignment: last ? Alignment.bottomLeft : Alignment.centerLeft,
          onPressed: widget.onShowScoreInfo,
          constraints: const BoxConstraints.tightFor(width: 44, height: 48),
          icon: Icon(Icons.info_outline_rounded,
              size: 20, color: context.colors.light),
        ),
      ],
    );
  }

  Widget _buildTrailer(String key, double bottomInset) {
    return TextButton.icon(
      onPressed: () => _openTrailer(key),
      style: TextButton.styleFrom(
        foregroundColor: context.colors.light,
        minimumSize: const Size(0, 48),
        alignment:
            bottomInset > 0 ? Alignment.bottomLeft : Alignment.centerLeft,
        padding: EdgeInsets.only(bottom: bottomInset),
        textStyle: Theme.of(context)
            .textTheme
            .labelLarge
            ?.copyWith(fontSize: 13, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(MovieDetailHeroTokens.textActionRadius)),
      ),
      icon: Icon(Icons.play_circle_outline_rounded,
          color: context.colors.danger, size: 18),
      label: const Text('Watch trailer'),
    );
  }

  Future<void> _openTrailer(String trailerUrl) =>
      showTrailerPlayerSheet(context,
          source: trailerUrl, title: '${widget.movie.title} trailer');
}
