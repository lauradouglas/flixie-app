import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import '../../models/season_rating.dart';

class SeasonRatingsSection extends StatefulWidget {
  const SeasonRatingsSection(
      {super.key,
      required this.data,
      required this.loading,
      required this.failed,
      required this.signedIn,
      required this.onRetry,
      required this.onRate});
  final SeasonRatings? data;
  final bool loading, failed, signedIn;
  final VoidCallback onRetry;
  final ValueChanged<SeasonRating> onRate;
  @override
  State<SeasonRatingsSection> createState() => _SeasonRatingsSectionState();
}

class _SeasonRatingsSectionState extends State<SeasonRatingsSection> {
  SeasonRatingAudience? _audience;
  int? _selected;
  static const _labels = {
    SeasonRatingAudience.community: 'Community',
    SeasonRatingAudience.friends: 'Friends',
    SeasonRatingAudience.you: 'You',
  };

  @override
  void didUpdateWidget(covariant SeasonRatingsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = oldWidget.data, after = widget.data;
    if (before != null && (after == null || before.showId != after.showId) ||
        oldWidget.signedIn != widget.signedIn) {
      _audience = null;
      _selected = null;
      return;
    }
    if (!widget.signedIn || before == null || after == null) return;
    final saved = after.seasons.where((season) =>
        season.userRating != null &&
        before.seasons
                .where((s) => s.seasonNumber == season.seasonNumber)
                .firstOrNull
                ?.userRating !=
            season.userRating);
    if (saved.isNotEmpty) {
      _audience = SeasonRatingAudience.you;
      _selected = saved.last.seasonNumber;
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final seasons = data?.seasons ?? const <SeasonRating>[];
    final hasOwnRating = seasons.any((s) => s.userRating != null);
    final hasCommunityScore =
        seasons.any((s) => s.canRate && s.community.average != null);
    final audience = widget.signedIn
        ? _audience ??
            (hasOwnRating && !hasCommunityScore
                ? SeasonRatingAudience.you
                : SeasonRatingAudience.community)
        : SeasonRatingAudience.community;
    final selected =
        seasons.where((s) => s.seasonNumber == _selected).firstOrNull ??
            seasons.where((s) => s.canRate).lastOrNull ??
            seasons.firstOrNull;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Season ratings', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 6),
      const Text('See how the show changes, season by season.'),
      if (widget.failed) ...[
        const SizedBox(height: 12),
        const Text('Season ratings couldn’t load.'),
        Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
                onPressed: widget.loading ? null : widget.onRetry,
                child: Text(
                    widget.loading ? 'Retrying…' : 'Retry season ratings'))),
      ],
      if (data == null && widget.loading)
        const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator())),
      if (data != null && seasons.isEmpty) ...[
        const SizedBox(height: 16),
        const Text(
            'Seasons will appear here when their details are available.'),
      ],
      if (seasons.isNotEmpty) ...[
        const SizedBox(height: 18),
        if (widget.signedIn)
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final option in SeasonRatingAudience.values)
              FlixiePill.choice(
                  label: Text(_labels[option]!),
                  selected: audience == option,
                  onSelected: (_) => setState(() => _audience = option)),
          ]),
        const SizedBox(height: 16),
        _SeasonCurve(
            seasons: seasons,
            audience: audience,
            selected: selected?.seasonNumber,
            onViewYours: widget.signedIn &&
                    hasOwnRating &&
                    audience != SeasonRatingAudience.you
                ? () => setState(() => _audience = SeasonRatingAudience.you)
                : null,
            onSelected: (s) => setState(() => _selected = s.seasonNumber)),
        const SizedBox(height: 18),
        if (selected != null)
          _detail(context, selected, audience, data!.minimumCommunityRatings),
        const SizedBox(height: 16),
        Text(
            audience == SeasonRatingAudience.community
                ? 'Community scores use shared ratings and appear after ${data!.minimumCommunityRatings} ratings per season.'
                : audience == SeasonRatingAudience.friends
                    ? 'Scores from your friends. Each season has its own rating count.'
                    : 'Your season ratings. Unrated seasons are left blank.',
            style: Theme.of(context).textTheme.bodySmall),
      ],
    ]);
  }

  Widget _detail(BuildContext context, SeasonRating season,
      SeasonRatingAudience audience, int minimum) {
    final score = season.score(audience);
    final value = season.canRate ? score.average : null;
    final valueLabel = value != null
        ? '${value.toStringAsFixed(1)} / 10'
        : !season.canRate
            ? 'Not available'
            : audience == SeasonRatingAudience.you
                ? 'Unrated'
                : score.count > 0
                    ? 'Score pending'
                    : 'No ratings yet';
    final String detail;
    if (!season.canRate) {
      detail = season.releaseStatus == 'upcoming'
          ? 'This season hasn’t aired yet.'
          : 'Release date to be confirmed.';
    } else if (audience == SeasonRatingAudience.you) {
      detail = value == null
          ? 'You haven’t rated this season yet.'
          : 'Your season rating';
    } else if (score.count == 0) {
      detail = audience == SeasonRatingAudience.friends
          ? 'None of your friends have rated this season yet.'
          : 'No shared ratings yet.';
    } else if (value == null) {
      detail =
          '${score.count} ${score.count == 1 ? 'rating' : 'ratings'} · Needs $minimum ratings to show a score';
    } else {
      detail =
          '${score.count} ${audience == SeasonRatingAudience.friends ? (score.count == 1 ? 'friend' : 'friends') : (score.count == 1 ? 'rating' : 'ratings')}';
    }
    return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            border: Border.all(color: context.colors.tabBarBorder),
            borderRadius: BorderRadius.circular(14)),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 8,
              children: [
                Text('Season ${season.seasonNumber}',
                    style: Theme.of(context).textTheme.titleMedium),
                Text(valueLabel,
                    style: Theme.of(context).textTheme.headlineSmall,
                    semanticsLabel: value == null
                        ? valueLabel
                        : '${value.toStringAsFixed(1)} out of 10'),
              ]),
          const SizedBox(height: 6),
          Text(detail, style: Theme.of(context).textTheme.bodyMedium),
          if (widget.signedIn && audience != SeasonRatingAudience.you) ...[
            const SizedBox(height: 16),
            Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 16,
                runSpacing: 8,
                children: [
                  const Text('Your season rating'),
                  Text(season.userRating == null
                      ? 'Not rated yet'
                      : '${season.userRating!.toStringAsFixed(1)} / 10'),
                ]),
          ],
          if (season.canRate || season.userRating != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
                onPressed: () => widget.onRate(season),
                icon: const Icon(Icons.star_outline_rounded, size: 20),
                label: Text(season.userRating == null
                    ? 'Rate this season'
                    : 'Edit your season rating')),
          ],
        ]));
  }
}

class _SeasonCurve extends StatelessWidget {
  const _SeasonCurve(
      {required this.seasons,
      required this.audience,
      required this.selected,
      this.onViewYours,
      required this.onSelected});
  final List<SeasonRating> seasons;
  final SeasonRatingAudience audience;
  final int? selected;
  final VoidCallback? onViewYours;
  final ValueChanged<SeasonRating> onSelected;
  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, constraints) {
        final cell = (constraints.maxWidth - 30) / seasons.length;
        final dense = cell < 48;
        final values = seasons
            .map((s) => s.canRate ? s.score(audience).average : null)
            .toList();
        if (values.every((value) => value == null)) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(switch (audience) {
                      SeasonRatingAudience.community =>
                        'No community scores to show yet.',
                      SeasonRatingAudience.friends =>
                        'No friend scores to show yet.',
                      SeasonRatingAudience.you =>
                        'Rate a season to start your chart.',
                    })),
                if (onViewYours != null)
                  Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                          onPressed: onViewYours,
                          child: const Text('View your ratings'))),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final season in seasons)
                    FlixiePill.choice(
                        label: Text('S${season.seasonNumber}'),
                        selected: selected == season.seasonNumber,
                        onSelected: (_) => onSelected(season)),
                ]),
              ]);
        }
        final largeText = MediaQuery.textScalerOf(context).scale(12) > 18;
        final chart = SizedBox(
            width: cell * seasons.length,
            height: 248,
            child: CustomPaint(
                painter: _CurvePainter(
                    values,
                    cell,
                    context.colors.primaryText,
                    context.colors.tabBarBorder,
                    dense,
                    seasons.indexWhere((s) => s.seasonNumber == selected)),
                child: Stack(children: [
                  if (dense)
                    Positioned(
                        left: 0,
                        right: 0,
                        bottom: 8,
                        child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('S${seasons.first.seasonNumber}',
                                  style: Theme.of(context).textTheme.bodySmall),
                              Text('S${seasons.last.seasonNumber}',
                                  style: Theme.of(context).textTheme.bodySmall),
                            ])),
                  for (var i = 0; i < seasons.length; i++) ...[
                    if (values[i] != null && !dense)
                      Positioned(
                          left: cell * (i + .5) - 24,
                          top: 28 + (10 - values[i]!) * 16 - 24,
                          child: Semantics(
                              selected: selected == seasons[i].seasonNumber,
                              label:
                                  'Season ${seasons[i].seasonNumber}, ${values[i]!.toStringAsFixed(1)} out of 10',
                              child: IconButton(
                                  key: ValueKey(
                                      'season-point-${seasons[i].seasonNumber}'),
                                  onPressed: () => onSelected(seasons[i]),
                                  tooltip: 'Season ${seasons[i].seasonNumber}',
                                  icon: Container(
                                      width: selected == seasons[i].seasonNumber
                                          ? 20
                                          : 12,
                                      height:
                                          selected == seasons[i].seasonNumber
                                              ? 20
                                              : 12,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color:
                                            selected == seasons[i].seasonNumber
                                                ? context.colors.background
                                                : context.colors.primaryText,
                                        border: Border.all(
                                            color: selected ==
                                                    seasons[i].seasonNumber
                                                ? context.colors.primaryText
                                                : context.colors.background,
                                            width: 2),
                                      ),
                                      child: selected == seasons[i].seasonNumber
                                          ? Center(
                                              child: Container(
                                                  width: 6,
                                                  height: 6,
                                                  decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      color: context
                                                          .colors.primaryText)))
                                          : null)))),
                    if (values[i] != null && !largeText && cell >= 60)
                      Positioned(
                          left: cell * i,
                          width: cell,
                          top: (10 - values[i]!) * 16,
                          child: ExcludeSemantics(
                              child: Text(values[i]!.toStringAsFixed(1),
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium))),
                    if (!dense)
                      Positioned(
                          left: cell * i,
                          width: cell,
                          bottom: 0,
                          child: TextButton(
                              onPressed: () => onSelected(seasons[i]),
                              style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 12, horizontal: 2)),
                              child: Semantics(
                                  selected: selected == seasons[i].seasonNumber,
                                  label:
                                      'Season ${seasons[i].seasonNumber}${values[i] == null ? ', unrated' : ''}',
                                  child: Text('S${seasons[i].seasonNumber}',
                                      style: TextStyle(
                                          color: selected ==
                                                  seasons[i].seasonNumber
                                              ? context.colors.primaryText
                                              : context.colors.light))))),
                  ],
                ])));
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                    width: 30,
                    height: 248,
                    child: Stack(children: [
                      for (final value in [10, 5, 0])
                        Positioned(
                            top: 20 + (10 - value) * 16,
                            child: Text('$value',
                                style:
                                    Theme.of(context).textTheme.labelMedium)),
                    ])),
                Expanded(child: chart),
              ]),
              if (dense)
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final season in seasons)
                    Semantics(
                        label:
                            'Season ${season.seasonNumber}${season.score(audience).average == null ? ', unrated' : ''}',
                        child: FlixiePill.choice(
                            label: Text('S${season.seasonNumber}'),
                            selected: selected == season.seasonNumber,
                            onSelected: (_) => onSelected(season))),
                ]),
            ]);
      });
}

class _CurvePainter extends CustomPainter {
  _CurvePainter(this.values, this.cell, this.color, this.grid, this.drawPoints,
      this.selected);
  final List<double?> values;
  final double cell;
  final Color color, grid;
  final bool drawPoints;
  final int selected;
  @override
  void paint(Canvas canvas, Size size) {
    final lines = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (final y in [28.0, 108.0, 188.0]) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), lines);
    }
    final curve = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    for (var i = 1; i < values.length; i++) {
      if (values[i - 1] != null && values[i] != null) {
        canvas.drawLine(
            Offset(cell * (i - .5), 28 + (10 - values[i - 1]!) * 16),
            Offset(cell * (i + .5), 28 + (10 - values[i]!) * 16),
            curve);
      }
    }
    if (drawPoints) {
      final dot = Paint()..color = color;
      final ring = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      for (var i = 0; i < values.length; i++) {
        if (values[i] == null) continue;
        final center = Offset(cell * (i + .5), 28 + (10 - values[i]!) * 16);
        canvas.drawCircle(center, 3.5, dot);
        if (selected == i) canvas.drawCircle(center, 8, ring);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CurvePainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.cell != cell ||
      oldDelegate.color != color ||
      oldDelegate.grid != grid ||
      oldDelegate.drawPoints != drawPoints ||
      oldDelegate.selected != selected;
}
