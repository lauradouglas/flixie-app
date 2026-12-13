import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/watch_request.dart';
import 'shared/plan_summary_rows.dart';
import 'shared/watch_plan_components.dart';

/// A consistent plan summary, including older shared viewings.
class WatchPlanListCard extends StatelessWidget {
  const WatchPlanListCard({
    super.key,
    required this.title,
    required this.company,
    required this.people,
    required this.status,
    required this.onTap,
    this.film,
    this.needsReply = false,
  });

  final String title, company, status;
  final List<WatchRequestUser> people;
  final MovieShort? film;
  final bool needsReply;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (film != null) ...[
                  WatchPlanPoster(
                      path: film!.poster,
                      title: title,
                      width: 60,
                      fit: BoxFit.contain),
                  const SizedBox(width: 16),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 5),
                      Text(company),
                      if (people.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(spacing: 5, runSpacing: 5, children: [
                          for (final person in people)
                            PlanAvatar(user: person, size: 28),
                        ]),
                      ],
                      const SizedBox(height: 10),
                      Text(status,
                          style: TextStyle(
                              color: needsReply
                                  ? context.colors.secondary
                                  : context.colors.light)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right, size: 20),
              ],
            ),
          ),
        ),
      );
}
