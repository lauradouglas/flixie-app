import 'package:flixie_app/features/recommendations/presentation/friend_endorsement_row.dart';
import 'pick_detail_section.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/core/analytics/detail_source.dart';
import '../models/pick_for_us_result.dart';

class PickResultCard extends StatelessWidget {
  const PickResultCard(
      {super.key,
      required this.pick,
      required this.solo,
      this.viewerLabels = const {},
      this.onOpen,
      this.groupAvailability});
  final PickForUsResult pick;
  final bool solo;
  final Widget? groupAvailability;
  final VoidCallback? onOpen;
  final Map<String, String> viewerLabels;
  static const lavender = Color(0xffb694f5);
  @override
  Widget build(BuildContext context) {
    final movie = pick.movie;
    final reasons = pick.reasonDetails.isNotEmpty
        ? pick.reasonDetails
        : movie.recommendationReasons;
    final ordered = <int>[];
    for (final code in [
      'selected_genres',
      'runtime',
      'watchlist',
      'experience',
      'taste_genre',
      'rewatch',
      'audience',
      'taste_keyword'
    ]) {
      for (var i = 0; i < pick.reasonCodes.length; i++) {
        if (pick.reasonCodes[i] == code && i < reasons.length) ordered.add(i);
      }
    }
    final primary = [
      ...ordered,
      for (var i = 0; i < reasons.length; i++)
        if (!ordered.contains(i)) i
    ].take(3).toList();
    final more = [
      for (var i = 0; i < reasons.length; i++)
        if (!primary.contains(i)) reasons[i]
    ];
    Widget note(String text) => Text(text,
        style:
            TextStyle(fontSize: 14, color: context.colors.medium, height: 1.5));
    Widget offer(String label, String text) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: context.colors.tabBarBorder)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 3),
          note(text),
        ]));
    final poster = movie.poster;
    final image = poster == null
        ? null
        : poster.startsWith('http')
            ? poster
            : 'https://image.tmdb.org/t/p/w342$poster';
    final artwork = ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: image == null
            ? Container(
                width: 124,
                height: 186,
                color: context.colors.surface,
                child: const Icon(Icons.movie_outlined, size: 40))
            : CachedNetworkImage(
                imageUrl: image,
                width: 124,
                height: 186,
                fit: BoxFit.contain,
                errorWidget: (_, __, ___) => Container(
                    width: 124,
                    height: 186,
                    color: context.colors.surface,
                    child: const Icon(Icons.movie_outlined, size: 40))));
    final details =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(movie.name,
          style: const TextStyle(
              fontSize: 22, height: 1.2, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      note([
        if (pick.year?.isNotEmpty == true) pick.year!,
        pick.runtime > 0
            ? '${pick.runtime ~/ 60}h ${pick.runtime % 60}m'
            : 'Runtime unavailable'
      ].join(' · ')),
      if (pick.genres.isNotEmpty) note(pick.genres.join(' · ')),
      if (groupAvailability == null)
        for (var i = 0; i < pick.viewers.length; i++)
          offer(
              '${viewerLabels[pick.viewers[i].userId] ?? (solo ? 'You' : 'Viewer ${i + 1}')}${pick.viewers[i].region == null ? '' : ' · ${pick.viewers[i].region == 'GB' ? 'UK' : pick.viewers[i].region}'}',
              pick.viewers[i].check == 'unavailable'
                  ? 'Availability couldn’t be checked.'
                  : pick.viewers[i].offers.isEmpty
                      ? 'No eligible saved-service offer found.'
                      : pick.viewers[i].offers.join('\n')),
      if (pick.viewers.isEmpty)
        for (final option in pick.viewingOptions)
          offer('Where to watch', option),
    ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      LayoutBuilder(
          builder: (context, constraints) => constraints.maxWidth < 340 &&
                  MediaQuery.textScalerOf(context).scale(14) > 20
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [artwork, const SizedBox(height: 16), details])
              : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  artwork,
                  const SizedBox(width: 16),
                  Expanded(child: details)
                ])),
      if (groupAvailability != null) groupAvailability!,
      if (solo)
        for (final evidence in movie.friendEndorsements)
          FriendEndorsementRow(evidence: evidence, movieId: movie.id),
      if (primary.isNotEmpty) ...[
        const SizedBox(height: 22),
        const Text('Why this fits',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        for (final index in primary)
          Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.check_circle, size: 24, color: lavender),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(reasons[index],
                        style: const TextStyle(fontSize: 14, height: 1.5))),
              ])),
      ],
      if (movie.overview?.isNotEmpty == true || more.isNotEmpty)
        PickDetailSection(
            title: 'More about this pick',
            icon: Icons.subject_outlined,
            children: [
              if (movie.overview?.isNotEmpty == true) ...[
                const Text('The story',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                note(movie.overview!),
              ],
              if (more.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text('More reasons',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                for (final reason in more)
                  Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                                padding: EdgeInsets.only(top: 3),
                                child: Icon(Icons.check,
                                    size: 16, color: lavender)),
                            const SizedBox(width: 8),
                            Expanded(child: note(reason)),
                          ])),
              ],
            ]),
      if (!solo)
        TextButton(
            onPressed: onOpen ??
                () => context
                    .push(movieDetailPath(movie.id, source: DetailSource.pick)),
            child: const Text('View film details')),
    ]);
  }
}
