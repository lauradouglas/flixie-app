import 'package:flutter/material.dart';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/app/theme/flixie_typography.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';

enum WatchlistHelpAction { services, filters, addFilm }

Future<WatchlistHelpAction?> showWatchlistHelpSheet(
  BuildContext context, {
  required bool hasSavedTitles,
  required bool hasServices,
}) =>
    showFlixiePromptSheet<WatchlistHelpAction>(
      context: context,
      maxHeightFraction: .88,
      maxWidth: 560,
      builder: (_) => WatchlistHelpSheet(
        hasSavedTitles: hasSavedTitles,
        hasServices: hasServices,
      ),
    );

/// Explains the existing Watchlist tools without changing a save or preference.
class WatchlistHelpSheet extends StatelessWidget {
  const WatchlistHelpSheet({
    super.key,
    required this.hasSavedTitles,
    required this.hasServices,
  });

  final bool hasSavedTitles, hasServices;

  @override
  Widget build(BuildContext context) {
    void choose(WatchlistHelpAction action) => Navigator.pop(context, action);
    final body = Theme.of(context).textTheme.bodyMedium;
    final showPip = MediaQuery.textScalerOf(context).scale(1) <= 1.4;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(
            tooltip: 'Close watchlist guide',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  hasSavedTitles
                      ? 'Your next watch is already here.'
                      : 'Start with something you want to see.',
                  style: FlixieTypography.sheetTitle.copyWith(
                    color: context.colors.white,
                  ),
                ),
              ),
            ),
            if (showPip) ...[
              const SizedBox(width: 12),
              Image.asset(
                'assets/icon/community_pips/pip-flixie-hoodie.png',
                width: 64,
                height: 84,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        Text(
          hasSavedTitles
              ? 'A few ways to turn your saves into a good film night.'
              : 'Save films and shows from Search or their title pages. Then use your watchlist to find what fits tonight.',
          style: body?.copyWith(color: context.colors.light),
        ),
        const SizedBox(height: 20),
        _GuideItem(
          icon: Icons.tv_rounded,
          title: 'Find what’s on your services',
          description: hasServices
              ? 'Use Services to filter saved titles by your subscriptions. Included options stay separate from rentals — no need for a list per provider.'
              : 'Choose the services you use, then filter your saves with Services. No need to maintain a separate list for Netflix, Disney+ and every other provider.',
          actionLabel: hasServices ? 'Show my services' : 'Add my services',
          onPressed: () => choose(WatchlistHelpAction.services),
        ),
        Divider(height: 24, color: context.colors.tabBarBorder),
        _GuideItem(
          icon: Icons.tune_rounded,
          title: 'Make it fit tonight',
          description:
              'Narrow by Time and Genre, then tap Pick one to choose from your results. Sort & Filter also has year, rating and ordering options.',
          actionLabel: hasSavedTitles ? 'Try the filters' : null,
          onPressed:
              hasSavedTitles ? () => choose(WatchlistHelpAction.filters) : null,
        ),
        Divider(height: 24, color: context.colors.tabBarBorder),
        const _GuideItem(
          icon: Icons.check_circle_outline_rounded,
          title: 'Watched one? Keep the memory.',
          description:
              'Use Watch soon to keep a film near the top. After watching, use the film’s Watched action to log it to your diary. Ratings and reviews are optional. For shows, open the show to manage episode progress.',
        ),
        const SizedBox(height: 16),
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: const ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: EdgeInsets.only(bottom: 12),
            title: Text('More ways to narrow it down'),
            expandedAlignment: Alignment.centerLeft,
            children: [
              _FilterExplanation(
                title: 'Films, shows and releases',
                description:
                    'Switch between films and shows, or choose Out now and Coming soon. A release date does not guarantee a title is on your services.',
              ),
              _FilterExplanation(
                title: 'Friends watched',
                description:
                    'Open More watchlist filters to find titles your friends have watched.',
              ),
              _FilterExplanation(
                title: 'From your saved films',
                description:
                    'The shortcuts highlight films on your services, confirmed new arrivals and recent cinema releases. Check current watch options or local showtimes before settling in.',
              ),
              _FilterExplanation(
                title: 'Back to everything',
                description:
                    'Use Clear filters to return to your full watchlist.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () => choose(!hasSavedTitles
              ? WatchlistHelpAction.addFilm
              : WatchlistHelpAction.services),
          child: Text(!hasSavedTitles
              ? 'Add a film'
              : hasServices
                  ? 'Show my services'
                  : 'Add my services'),
        ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Explore my watchlist'),
        ),
      ],
    );
  }
}

class _GuideItem extends StatelessWidget {
  const _GuideItem({
    required this.icon,
    required this.title,
    required this.description,
    this.actionLabel,
    this.onPressed,
  });

  final IconData icon;
  final String title, description;
  final String? actionLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 22, color: context.colors.primaryText),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: context.colors.white,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 5),
                Text(description,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: context.colors.light)),
                if (actionLabel != null)
                  TextButton(
                    onPressed: onPressed,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      alignment: Alignment.centerLeft,
                    ),
                    child: Text(actionLabel!),
                  ),
              ],
            ),
          ),
        ],
      );
}

class _FilterExplanation extends StatelessWidget {
  const _FilterExplanation({required this.title, required this.description});
  final String title, description;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: context.colors.white, fontWeight: FontWeight.w700)),
            const SizedBox(height: 5),
            Text(description,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: context.colors.light)),
          ],
        ),
      );
}
