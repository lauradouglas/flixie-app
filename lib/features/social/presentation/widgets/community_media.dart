import 'package:cached_network_image/cached_network_image.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flutter/material.dart';

/// Links back to the original public post, including for show and movie reviews
/// that happen to use the same id.
String communityReviewPath(String ownerId, String type, String reviewId) =>
    '/community/posts/${Uri.encodeComponent(ownerId)}/$type/${Uri.encodeComponent(reviewId)}';

class CommunityPoster extends StatelessWidget {
  const CommunityPoster({super.key, required this.path, required this.width});
  final String? path;
  final double width;

  @override
  Widget build(BuildContext context) {
    final source = path?.trim() ?? '';
    final size = width <= 80 ? 'w185' : 'w342';
    final fallback = ColoredBox(
      color: context.colors.surface,
      child: Icon(Icons.movie_outlined,
          size: width < 40 ? 16 : 26, color: context.colors.medium),
    );
    return ExcludeSemantics(
        child: SizedBox(
      width: width,
      height: width * 1.5,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(width < 40 ? 4 : 9),
        child: source.isEmpty
            ? fallback
            : CachedNetworkImage(
                imageUrl: source.startsWith('http')
                    ? source
                    : 'https://image.tmdb.org/t/p/$size$source',
                fit: BoxFit.contain,
                placeholder: (_, __) => fallback,
                errorWidget: (_, __, ___) => fallback,
              ),
      ),
    ));
  }
}

class CommunityMediaControls extends StatelessWidget {
  const CommunityMediaControls(
      {super.key,
      required this.filter,
      required this.onChanged,
      required this.action,
      this.scope});
  final String filter;
  final ValueChanged<String>? onChanged;
  final Widget action;
  final String? scope;

  @override
  Widget build(BuildContext context) => SizedBox(
      width: double.infinity,
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        spacing: 6,
        children: [
          if (onChanged != null)
            Wrap(spacing: 6, children: [
              for (final choice in const {
                'all': 'All',
                'movie': 'Films',
                'show': 'Shows'
              }.entries)
                FlixiePill.choice(
                  showCheckmark: false,
                  label: Text(choice.value),
                  selected: choice.key == filter,
                  onSelected: (_) {
                    if (choice.key != filter) onChanged!(choice.key);
                  },
                ),
            ])
          else if (scope != null)
            Text(scope!,
                style: TextStyle(
                    color: context.colors.light, fontWeight: FontWeight.w600)),
          action,
        ],
      ));
}
