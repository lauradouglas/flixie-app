import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/skeleton.dart';

/// Mirrors the portrait artwork, detail and action footprints of Home cards.
class TrendingCarouselSkeleton extends StatelessWidget {
  const TrendingCarouselSkeleton({super.key, this.showDescription = false});
  final bool showDescription;

  @override
  Widget build(BuildContext context) => Semantics(
      label: 'Loading films',
      child: ExcludeSemantics(
        child: LayoutBuilder(builder: (context, box) {
          final scale = MediaQuery.textScalerOf(context).scale(1);
          if (box.maxWidth >= 560 && scale <= 1.4) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const SkeletonBox(width: 160, height: 240, borderRadius: 12),
                  const SizedBox(width: 24),
                  Expanded(
                      child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: _Details(showDescription: showDescription),
                  )),
                ]),
                const SizedBox(height: 18),
                SizedBox(
                    height: 108,
                    child: Row(children: [
                      for (var i = 0; i < 5; i++) ...[
                        if (i > 0) const SizedBox(width: 12),
                        const Expanded(child: SkeletonBox(borderRadius: 7)),
                      ],
                    ])),
                const SizedBox(height: 20),
              ]),
            );
          }
          return Column(children: [
            SizedBox(
              height: (showDescription ? 505 : 437) +
                  (showDescription ? 280 : 215) *
                      (scale - 1).clamp(0.0, double.infinity),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                    width: box.maxWidth * .90,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                            color: context.colors.surface,
                            borderRadius: BorderRadius.circular(18)),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ColoredBox(
                                  color: context.colors.surfaceElevated,
                                  child: const Center(
                                      child: SkeletonBox(
                                          width: 280 * 2 / 3,
                                          height: 280,
                                          borderRadius: 0))),
                              Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: _Details(
                                      showDescription: showDescription)),
                            ]),
                      ),
                    )),
                const Expanded(
                    child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: SkeletonBox(height: 280, borderRadius: 18))),
              ]),
            ),
            const SizedBox(height: 12),
            const SkeletonBox(width: 64, height: 6, borderRadius: 3),
            const SizedBox(height: 20),
          ]);
        }),
      ));
}

class _Details extends StatelessWidget {
  const _Details({required this.showDescription});
  final bool showDescription;
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const FractionallySizedBox(
            widthFactor: .78, child: SkeletonBox(height: 24)),
        const SizedBox(height: 12),
        const FractionallySizedBox(
            widthFactor: .45, child: SkeletonBox(height: 12)),
        if (showDescription) ...[
          const SizedBox(height: 16),
          const SkeletonBox(height: 12),
          const SizedBox(height: 8),
          const SkeletonBox(height: 12),
          const SizedBox(height: 8),
          const FractionallySizedBox(
              widthFactor: .7, child: SkeletonBox(height: 12)),
        ],
        const SizedBox(height: 20),
        const Row(children: [
          SkeletonBox(width: 44, height: 44, borderRadius: 22),
          SizedBox(width: 12),
          Expanded(child: SkeletonBox(height: 44, borderRadius: 22)),
        ]),
      ]);
}
