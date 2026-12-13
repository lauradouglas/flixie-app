import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/skeleton.dart';

/// Reserves the personal card while its real priority and diary are resolved.
class HomePersonalSkeleton extends StatelessWidget {
  const HomePersonalSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Loading your saved films',
        child: ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: DecoratedBox(
              decoration: BoxDecoration(
                  color: context.colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(16)),
              child: const Padding(
                padding: EdgeInsets.all(17),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 168, height: 24),
                    SizedBox(height: 20),
                    Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonBox(width: 76, height: 114, borderRadius: 8),
                          SizedBox(width: 14),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                SkeletonBox(height: 24),
                                SizedBox(height: 12),
                                FractionallySizedBox(
                                    widthFactor: .65,
                                    child: SkeletonBox(height: 14)),
                                SizedBox(height: 10),
                                FractionallySizedBox(
                                    widthFactor: .45,
                                    child: SkeletonBox(height: 14)),
                              ])),
                        ]),
                    SizedBox(height: 14),
                    SkeletonBox(height: 44, borderRadius: 12),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
