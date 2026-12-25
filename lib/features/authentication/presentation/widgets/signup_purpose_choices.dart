import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/guides/presentation/widgets/how_to_guides.dart';
import 'package:flixie_app/l10n/localization.dart';

/// First task choices, available immediately without remote artwork or motion.
class SignupPurposeChoices extends StatelessWidget {
  const SignupPurposeChoices({
    super.key,
    this.guidesKey,
    required this.onWatchlist,
    required this.onFavourites,
    required this.onLog,
    required this.onAvatar,
    this.onServices,
    required this.onExplore,
    this.busy = false,
    this.watchlistComplete = false,
    this.favouritesComplete = false,
    this.logComplete = false,
    this.avatarComplete = false,
    this.servicesComplete = false,
  });

  final VoidCallback onWatchlist, onFavourites, onLog, onAvatar, onExplore;
  final Key? guidesKey;
  final VoidCallback? onServices;
  final bool servicesComplete;
  final bool busy;
  final bool watchlistComplete, favouritesComplete, logComplete, avatarComplete;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(builder: (context, constraints) {
          final compact = constraints.maxWidth < 320;
          final largeText = MediaQuery.textScalerOf(context).scale(32) > 48;
          final pipSize = compact ? (largeText ? 48.0 : 64.0) : 88.0;
          return Row(children: [
            Expanded(
              child: Text('What brings you to Flixie?',
                  style: text.headlineLarge?.copyWith(
                      fontSize: compact ? 28 : 32,
                      height: 1.12,
                      fontWeight: FontWeight.w800)),
            ),
            SizedBox(width: compact ? 12 : 16),
            Image.asset('assets/splash/pip/ticket.png',
                key: const ValueKey('signup-purpose-pip'),
                height: pipSize,
                width: pipSize,
                cacheWidth: 312,
                fit: BoxFit.contain,
                excludeFromSemantics: true),
          ]);
        }),
        const SizedBox(height: 14),
        Text(
            'Start building your taste and profile. Pick any option or explore now.',
            style: text.bodyMedium?.copyWith(
                fontSize: 14, height: 1.5, color: context.colors.light)),
        const SizedBox(height: 20),
        _PurposeRow(
            key: const ValueKey('signup-purpose-watchlist'),
            icon: Icons.bookmark_border_rounded,
            completed: watchlistComplete,
            title: 'Find something for my watchlist',
            detail: 'Save films and shows for another night.',
            onTap: busy ? null : onWatchlist),
        const Divider(height: 1),
        _PurposeRow(
            key: const ValueKey('signup-purpose-favourites'),
            icon: Icons.favorite_border_rounded,
            completed: favouritesComplete,
            title: context.l10n.addMyFavourites,
            detail: 'Give the films you love a place on your profile.',
            onTap: busy ? null : onFavourites),
        const Divider(height: 1),
        _PurposeRow(
            key: const ValueKey('signup-purpose-log'),
            icon: Icons.edit_note_rounded,
            completed: logComplete,
            title: 'Log something I’ve watched',
            detail: 'Start your diary with a recent watch.',
            onTap: busy ? null : onLog),
        const Divider(height: 1),
        _PurposeRow(
            key: const ValueKey('signup-purpose-avatar'),
            icon: Icons.face_outlined,
            completed: avatarComplete,
            title: 'Choose an avatar',
            detail: 'Make your profile feel like you.',
            onTap: busy ? null : onAvatar),
        if (onServices != null) ...[
          const Divider(height: 1),
          _PurposeRow(
              key: const ValueKey('signup-purpose-services'),
              icon: Icons.live_tv_rounded,
              completed: servicesComplete,
              title: 'Choose streaming services',
              detail: 'See what’s available on your subscriptions.',
              onTap: busy ? null : onServices),
        ],
        const SizedBox(height: 20),
        FilledButton(
            onPressed: busy ? null : onExplore,
            child: Text(busy ? 'Finishing…' : 'I’ll explore now')),
        const SizedBox(height: 32),
        HowToGuides(key: guidesKey, enabled: !busy),
        const SizedBox(height: 12),
        Text('Find these again in Settings → Help Center.',
            style: text.bodyMedium?.copyWith(color: context.colors.light)),
      ],
    );
  }
}

class _PurposeRow extends StatelessWidget {
  const _PurposeRow({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
    required this.completed,
  });
  final IconData icon;
  final String title, detail;
  final VoidCallback? onTap;
  final bool completed;

  @override
  Widget build(BuildContext context) => MergeSemantics(
      child: Semantics(
          value: completed ? 'Completed' : null,
          child: TextButton(
            onPressed: onTap,
            style: TextButton.styleFrom(
              foregroundColor: context.colors.textPrimary,
              padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 4),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(icon, size: 25, color: context.colors.primaryText),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                  height: 1.35, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text(detail,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(
                                  fontSize: 14,
                                  height: 1.5,
                                  color: context.colors.light)),
                    ]),
              ),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: ExcludeSemantics(
                  child: SizedBox.square(
                    dimension: 24,
                    child: Icon(
                        completed
                            ? Icons.check_circle_rounded
                            : Icons.arrow_forward_rounded,
                        size: completed ? 24 : 19,
                        color: context.colors.primaryText),
                  ),
                ),
              ),
            ]),
          )));
}
