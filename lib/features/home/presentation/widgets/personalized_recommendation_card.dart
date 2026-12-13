import 'package:flixie_app/features/recommendations/presentation/friend_endorsement_row.dart';
import 'home_tablet_layout.dart';
import '../models/home_image_urls.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/movie_short.dart';

class PersonalizedRecommendationCard extends StatelessWidget {
  const PersonalizedRecommendationCard({
    super.key,
    required this.movie,
    required this.reasons,
    required this.isBookmarked,
    required this.isBookmarkUpdating,
    required this.isPreviouslyWatched,
    required this.onTap,
    required this.onBookmarkTap,
    required this.onMarkWatched,
    required this.onNotInterested,
  });

  final MovieShort movie;
  final List<String> reasons;
  final bool isBookmarked;
  final bool isBookmarkUpdating;
  final bool isPreviouslyWatched;
  final VoidCallback onTap;
  final VoidCallback onBookmarkTap;
  final VoidCallback onMarkWatched;
  final VoidCallback onNotInterested;

  // Accommodates the headline reason plus two supporting reasons at two lines.
  static const double height = 270;
  static const double posterWidth = height * 2 / 3;

  @override
  Widget build(BuildContext context) {
    final visibleReasons = reasons
        .where((reason) => reason.trim().isNotEmpty)
        .take(3)
        .toList(growable: false);
    final primaryReason = visibleReasons.isEmpty
        ? 'Picked for you based on your taste'
        : visibleReasons.first;
    final supportingReasons = visibleReasons.skip(1);
    final actionButtons = _recommendationActions(context,
        tablet: HomeTabletLayout.active(context));

    if (movie.friendEndorsements.isNotEmpty) {
      return Material(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
            onTap: onTap,
            child: LayoutBuilder(builder: (context, box) {
              final narrow = box.maxWidth < 360 ||
                  MediaQuery.textScalerOf(context).scale(14) > 21;
              final artwork = SizedBox(
                  width: narrow ? 90 : 120,
                  child: AspectRatio(
                      aspectRatio: 2 / 3,
                      child: _poster(context, fit: BoxFit.contain)));
              final detail = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(movie.name,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Text(primaryReason,
                        style: TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: context.colors.warningTint)),
                    for (final evidence in movie.friendEndorsements)
                      FriendEndorsementRow(
                          evidence: evidence,
                          movieId: movie.id,
                          isShow: movie.isShow),
                    Wrap(spacing: 8, runSpacing: 8, children: actionButtons),
                  ]);
              return SingleChildScrollView(
                  child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: narrow
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                  artwork,
                                  const SizedBox(height: 12),
                                  detail
                                ])
                          : Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                  artwork,
                                  const SizedBox(width: 12),
                                  Expanded(child: detail)
                                ])));
            })),
      );
    }
    if (HomeTabletLayout.active(context)) {
      final year = DateTime.tryParse(movie.releaseDate ?? '')?.year;
      return Material(
          color: context.colors.surface,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: context.colors.tabBarBorder)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
              onTap: onTap,
              child: Column(children: [
                Expanded(
                    child: LayoutBuilder(
                        builder: (context, box) => Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SizedBox(
                                      key: const ValueKey(
                                          'tablet-recommendation-artwork'),
                                      width: box.maxHeight * 2 / 3,
                                      child: ClipRRect(
                                          borderRadius: const BorderRadius.only(
                                              bottomRight: Radius.circular(12)),
                                          child: _poster(context,
                                              fit: BoxFit.contain))),
                                  Expanded(
                                      child: SingleChildScrollView(
                                          child: Padding(
                                              padding:
                                                  const EdgeInsets.fromLTRB(
                                                      12, 10, 12, 8),
                                              child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(movie.name,
                                                        style: const TextStyle(
                                                            fontSize: 14,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            height: 1.2)),
                                                    const SizedBox(height: 5),
                                                    Text(
                                                        '${movie.isShow ? 'TV' : 'Film'}${year == null ? '' : ' · $year'}',
                                                        style: TextStyle(
                                                            color: context
                                                                .colors.light,
                                                            fontSize: 12)),
                                                    if (!hideMovieRatings(
                                                            context, movie.id,
                                                            isShow:
                                                                movie.isShow) &&
                                                        (movie.voteAverage ??
                                                                0) >
                                                            0) ...[
                                                      const SizedBox(height: 5),
                                                      Row(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            Icon(
                                                                Icons
                                                                    .star_rounded,
                                                                color: context
                                                                    .colors
                                                                    .warning,
                                                                size: 18),
                                                            const SizedBox(
                                                                width: 4),
                                                            Text(
                                                                movie
                                                                    .voteAverage!
                                                                    .toStringAsFixed(
                                                                        1),
                                                                style: TextStyle(
                                                                    color: context
                                                                        .colors
                                                                        .warning,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w800,
                                                                    fontSize:
                                                                        13)),
                                                          ]),
                                                    ],
                                                    const SizedBox(height: 6),
                                                    Text(primaryReason,
                                                        style: TextStyle(
                                                            color: context
                                                                .colors
                                                                .warningTint,
                                                            fontSize: 12,
                                                            height: 1.3)),
                                                  ])))),
                                ]))),
                Padding(
                    key: const ValueKey('tablet-recommendation-actions'),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    child: SizedBox(
                        width: double.infinity,
                        child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            alignment: WrapAlignment.spaceBetween,
                            children: [
                              ...actionButtons,
                            ]))),
              ])));
    }
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          height: height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [context.colors.surfaceElevated, context.colors.surface],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.colors.tabBarBorder),
            boxShadow: [
              BoxShadow(
                color: FlixieColors.primary.withValues(alpha: 0.08),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(15),
                ),
                child: SizedBox(
                  width: posterWidth,
                  height: height,
                  child: _poster(context),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 13, 12, 11),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        movie.name,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.colors.textPrimary,
                          fontSize: 18,
                          height: 1.05,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _metadata,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.colors.medium,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (!hideMovieRatings(context, movie.id,
                              isShow: movie.isShow) &&
                          movie.voteAverage != null &&
                          movie.voteAverage! > 0) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.star_rounded,
                                color: context.colors.warning, size: 18),
                            const SizedBox(width: 4),
                            Text(
                              movie.voteAverage!.toStringAsFixed(1),
                              style: TextStyle(
                                color: context.colors.warning,
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 9),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 1),
                            child: Icon(Icons.auto_awesome_rounded,
                                color: context.colors.warning, size: 13),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              primaryReason,
                              maxLines: 3,
                              overflow: TextOverflow.clip,
                              style: TextStyle(
                                color: context.colors.warningTint,
                                fontSize: 11,
                                height: 1.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      for (final reason in supportingReasons) ...[
                        const SizedBox(height: 5),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Icon(
                                Icons.auto_awesome_rounded,
                                color: FlixieColors.primary,
                                size: 11,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                reason,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: context.colors.light,
                                  fontSize: 9.5,
                                  height: 1.2,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const Spacer(),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          children: [
                            for (var i = 0; i < actionButtons.length; i++) ...[
                              if (i > 0) const SizedBox(width: 5),
                              actionButtons[i],
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _recommendationActions(BuildContext context,
          {required bool tablet}) =>
      [
        _ActionButton(
          label: tablet
              ? (movie.isShow
                  ? 'Episodes'
                  : isPreviouslyWatched
                      ? 'Rewatch'
                      : 'Watched')
              : null,
          size: tablet ? 44 : 32,
          tooltip: movie.isShow
              ? 'View show'
              : isPreviouslyWatched
                  ? 'Log another watch'
                  : 'Mark watched',
          icon: movie.isShow
              ? Icons.format_list_bulleted
              : isPreviouslyWatched
                  ? Icons.replay_circle_filled_rounded
                  : Icons.check_circle_outline_rounded,
          color: context.colors.success,
          borderColor: context.colors.success.withValues(alpha: 0.38),
          backgroundColor: context.colors.success.withValues(alpha: 0.10),
          onPressed: onMarkWatched,
        ),
        _ActionButton(
          label: tablet ? (isBookmarked ? 'Saved' : 'Save') : null,
          size: tablet ? 44 : 32,
          tooltip: isBookmarked ? 'Remove from watchlist' : 'Add to watchlist',
          icon: isBookmarked
              ? Icons.bookmark_rounded
              : Icons.bookmark_outline_rounded,
          color: context.colors.warning,
          borderColor: context.colors.warning.withValues(alpha: 0.38),
          backgroundColor: context.colors.warning.withValues(alpha: 0.10),
          isBusy: isBookmarkUpdating,
          onPressed: isBookmarkUpdating ? null : onBookmarkTap,
        ),
        _ActionButton(
          label: tablet ? 'Hide' : null,
          size: tablet ? 44 : 32,
          tooltip: 'Not interested',
          icon: Icons.visibility_off_outlined,
          color: context.colors.danger,
          borderColor: context.colors.danger.withValues(alpha: 0.72),
          backgroundColor: context.colors.danger.withValues(alpha: 0.08),
          animateBeforeAction: true,
          onPressed: onNotInterested,
        ),
        _ActionButton(
          label: tablet ? 'Details' : null,
          size: tablet ? 44 : 32,
          tooltip: 'Film details',
          icon: Icons.info_outline_rounded,
          color: const Color(0xFF64B5F6),
          borderColor: const Color(0xFF64B5F6).withValues(alpha: 0.38),
          backgroundColor: const Color(0xFF64B5F6).withValues(alpha: 0.10),
          onPressed: onTap,
        ),
      ];

  String get _metadata {
    final year = DateTime.tryParse(movie.releaseDate ?? '')?.year;
    return [if (year != null) '$year', 'Film'].join(' · ');
  }

  Widget _poster(BuildContext context, {BoxFit fit = BoxFit.cover}) {
    final url = homeRecommendationImageUrl(movie.poster);
    if (url == null) return _fallbackPoster(context);
    return CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      errorWidget: (_, __, ___) => _fallbackPoster(context),
    );
  }

  Widget _fallbackPoster(BuildContext context) => Container(
        color: context.colors.tabBarBackgroundFocused,
        alignment: Alignment.center,
        child:
            Icon(Icons.movie_outlined, color: context.colors.medium, size: 38),
      );
}

class _ActionButton extends StatefulWidget {
  const _ActionButton({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onPressed,
    this.borderColor,
    this.backgroundColor,
    this.animateBeforeAction = false,
    this.isBusy = false,
    this.size = 32,
    this.label,
  });

  final String? label;
  final double size;
  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;
  final Color? borderColor;
  final Color? backgroundColor;
  final bool animateBeforeAction;
  final bool isBusy;

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton>
    with TickerProviderStateMixin {
  late final AnimationController _tapController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  );
  late final Animation<double> _tapScale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(begin: 1.0, end: 0.78).chain(
        CurveTween(curve: Curves.easeOutCubic),
      ),
      weight: 38,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 0.78, end: 1.12).chain(
        CurveTween(curve: Curves.easeOutBack),
      ),
      weight: 34,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 1.12, end: 1.0).chain(
        CurveTween(curve: Curves.easeInOut),
      ),
      weight: 28,
    ),
  ]).animate(_tapController);
  late final AnimationController _busyController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 720),
  );

  @override
  void initState() {
    super.initState();
    if (widget.isBusy) _busyController.repeat();
  }

  @override
  void didUpdateWidget(covariant _ActionButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isBusy == oldWidget.isBusy) return;
    if (widget.isBusy && !MediaQuery.disableAnimationsOf(context)) {
      _busyController.repeat();
    } else {
      _busyController
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _tapController.dispose();
    _busyController.dispose();
    super.dispose();
  }

  Future<void> _handlePressed() async {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!reduceMotion) {
      final animation = _tapController.forward(from: 0);
      if (widget.animateBeforeAction) {
        await animation;
        if (!mounted) return;
      }
    }
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: ScaleTransition(
        scale: _tapScale,
        child: widget.label != null
            ? TextButton(
                onPressed: widget.onPressed == null ? null : _handlePressed,
                style: TextButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    foregroundColor: widget.color,
                    disabledForegroundColor: widget.color,
                    textStyle: const TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 11,
                        fontWeight: FontWeight.w600)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  RotationTransition(
                      turns: widget.isBusy
                          ? _busyController
                          : const AlwaysStoppedAnimation<double>(0),
                      child: Icon(widget.icon, size: 17)),
                  const SizedBox(width: 4),
                  Text(widget.label!),
                ]))
            : IconButton(
                onPressed: widget.onPressed == null ? null : _handlePressed,
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  switchInCurve: Curves.easeOutBack,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, animation) => RotationTransition(
                    turns:
                        Tween<double>(begin: -0.08, end: 0).animate(animation),
                    child: ScaleTransition(scale: animation, child: child),
                  ),
                  child: RotationTransition(
                    key: ValueKey(widget.icon),
                    turns: widget.isBusy
                        ? _busyController
                        : const AlwaysStoppedAnimation<double>(0),
                    child: Icon(
                      widget.icon,
                      size: 19,
                    ),
                  ),
                ),
                color: widget.color,
                // Keep the selected icon legible while its optimistic update is
                // being confirmed by the API.
                disabledColor: widget.color,
                padding: EdgeInsets.zero,
                constraints: BoxConstraints.tightFor(
                    width: widget.size, height: widget.size),
                style: IconButton.styleFrom(
                  backgroundColor: widget.backgroundColor ??
                      context.colors.navy.withValues(alpha: 0.56),
                  side: BorderSide(
                    color: widget.borderColor ??
                        Colors.white.withValues(alpha: 0.08),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
      ),
    );
  }
}
