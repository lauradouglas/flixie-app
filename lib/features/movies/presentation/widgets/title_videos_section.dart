import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/app/theme/flixie_typography.dart';
import 'package:flixie_app/core/widgets/flixie_section_header.dart';
import '../../models/title_video.dart';
import '../trailers/trailer_player_sheet.dart';

/// All content is already admitted by the backend. Empty means no section.
class TitleVideosSection extends StatelessWidget {
  const TitleVideosSection({super.key, required this.videos, this.onPlay});
  final List<TitleVideo> videos;
  final Future<void> Function(BuildContext, TitleVideo)? onPlay;
  @override
  Widget build(BuildContext context) {
    if (videos.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const FlixieSectionHeader(title: 'Interviews & extras'),
      const SizedBox(height: 8),
      LayoutBuilder(builder: (context, constraints) {
        final width = math.min(270.0, constraints.maxWidth * .88);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i < videos.length; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              _card(context, videos[i], width),
            ],
          ]),
        );
      }),
    ]);
  }

  Widget _card(BuildContext context, TitleVideo video, double width) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final publishedDate = DateFormat.yMMMd(locale).format(video.publishedAt);
    final spokenDate = DateFormat.yMMMMd(locale).format(video.publishedAt);
    return SizedBox(
      width: width,
      child: Semantics(
        button: true,
        excludeSemantics: true,
        label:
            'Play ${video.title}. ${video.channelTitle}. Published $spokenDate. '
            '${video.durationLabel}.'
            '${video.seasonNumber == null ? '' : ' Season ${video.seasonNumber}.'}'
            '${video.spoilers ? ' Contains spoilers.' : ''}',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: ValueKey('title-video-${video.id}'),
            borderRadius: BorderRadius.circular(12),
            onTap: () async {
              if (onPlay case final play?) {
                await play(context, video);
              } else {
                await showTrailerPlayerSheet(context,
                    source: video.id,
                    title: video.title,
                    closeLabel: 'Close video');
              }
            },
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(fit: StackFit.expand, children: [
                    ColoredBox(color: context.colors.surfaceElevated),
                    CachedNetworkImage(
                      key: ValueKey('title-video-image-${video.id}'),
                      imageUrl: video.thumbnailUrl,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) =>
                          ColoredBox(color: context.colors.surfaceElevated),
                    ),
                    const ColoredBox(color: Colors.black26),
                    const Center(
                      child: Icon(Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 42,
                          shadows: [
                            Shadow(
                                color: Colors.black54,
                                blurRadius: 8,
                                offset: Offset(0, 1)),
                          ]),
                    ),
                    PositionedDirectional(
                      bottom: 8,
                      end: 8,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.black87,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 2),
                          child: Text(video.durationLabel,
                              style: FlixieTypography.compactLabel
                                  .copyWith(color: Colors.white)),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
              const SizedBox(height: 8),
              Text(video.title,
                  style: FlixieTypography.body.copyWith(
                      color: context.colors.textPrimary,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Wrap(spacing: 8, runSpacing: 4, children: [
                Text('${video.channelTitle} · $publishedDate',
                    style: FlixieTypography.metadata
                        .copyWith(color: context.colors.medium)),
                if (video.seasonNumber != null)
                  Text('Season ${video.seasonNumber}',
                      style: FlixieTypography.metadata
                          .copyWith(color: context.colors.medium)),
                if (video.spoilers)
                  Text('Spoilers',
                      style: FlixieTypography.metadata.copyWith(
                          color: context.colors.warning,
                          fontWeight: FontWeight.w600)),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}
