import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/cinema_wordmark.dart';

class GuestHomeHeader extends StatelessWidget {
  const GuestHomeHeader(
      {super.key, required this.onSignIn, required this.onJoin});

  final VoidCallback onSignIn, onJoin;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final small = box.maxWidth < 330;
        return Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            CinemaWordmark(fontSize: small ? 27 : 30),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: small ? 4 : 9,
              children: [
                TextButton(
                    style: TextButton.styleFrom(
                        textStyle: Theme.of(context)
                            .textTheme
                            .labelLarge
                            ?.copyWith(
                                fontSize: 14, fontWeight: FontWeight.w700),
                        foregroundColor: context.colors.primaryText,
                        padding: const EdgeInsets.symmetric(horizontal: 8)),
                    onPressed: onSignIn,
                    child: const Text('Sign in')),
                FilledButton(
                    style: FilledButton.styleFrom(
                        textStyle: Theme.of(context)
                            .textTheme
                            .labelLarge
                            ?.copyWith(
                                fontSize: 14, fontWeight: FontWeight.w700),
                        foregroundColor: Colors.white,
                        backgroundColor: FlixieColors.primaryShade,
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10))),
                    onPressed: onJoin,
                    child: const Text('Join free')),
              ],
            )
          ],
        );
      });
}

class GuestHomeWelcome extends StatelessWidget {
  const GuestHomeWelcome(
      {super.key, required this.savedCount, this.landscape = false});
  final int savedCount;
  final bool landscape;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final small = box.maxWidth < 330;
        final pipSize = small
            ? 48.0
            : box.maxWidth >= 520
                ? 66.0
                : 60.0;
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Semantics(
                          header: true,
                          child: Text('Find your next watch',
                              style: TextStyle(
                                  fontSize: small ? 21 : 26,
                                  height: 1.2,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -.6,
                                  color: context.colors.textPrimary))),
                      const SizedBox(height: 6),
                      Text('Save films and shows without signing up.',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: context.colors.light)),
                    ])),
                const SizedBox(width: 4),
                Semantics(
                    label: 'Pip',
                    onLongPressHint: 'Open Pip’s games',
                    child: GestureDetector(
                        key: const ValueKey('guest-home-pip'),
                        onLongPress: () => context.push('/play'),
                        behavior: HitTestBehavior.opaque,
                        child: Image.asset(
                            'assets/icon/community_pips/pip-flixie-hoodie.png',
                            width: pipSize,
                            height: pipSize,
                            fit: BoxFit.contain,
                            excludeFromSemantics: true))),
              ]),
              SizedBox(height: landscape ? 60 : 15),
              Semantics(
                  button: true,
                  child: Material(
                      color: context.colors.surface,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                              color:
                                  context.colors.light.withValues(alpha: .3))),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                          onTap: () => context.go('/search?focus=1'),
                          child: Container(
                              constraints: const BoxConstraints(minHeight: 51),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 15, vertical: 10),
                              child: Row(children: [
                                Icon(Icons.search_rounded,
                                    color: context.colors.primaryText,
                                    size: 23),
                                const SizedBox(width: 10),
                                Expanded(
                                    child: Text('Search films and shows',
                                        style: TextStyle(
                                            color: context.colors.lightTint,
                                            fontWeight: FontWeight.w500,
                                            fontSize: 14))),
                              ]))))),
              if (savedCount > 0)
                Semantics(
                    button: true,
                    hint: 'Saved on this device',
                    child: InkWell(
                        onTap: () => context.push('/guest-watchlist'),
                        child: Padding(
                            padding: const EdgeInsets.only(top: 16, bottom: 8),
                            child: Row(children: [
                              Icon(Icons.bookmark_added_outlined,
                                  color: context.colors.secondary, size: 21),
                              const SizedBox(width: 11),
                              Expanded(
                                  child: Text('Your watchlist · $savedCount',
                                      style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700))),
                              Icon(Icons.chevron_right,
                                  color: context.colors.primaryText),
                            ])))),
            ]);
      });
}

class GuestFilmNightInvite extends StatelessWidget {
  const GuestFilmNightInvite({super.key, required this.onJoin});
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) => Column(children: [
        Divider(height: 1, color: context.colors.light.withValues(alpha: .2)),
        const SizedBox(height: 22),
        Row(children: [
          Flexible(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 340),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Film night with friends?',
                            style: TextStyle(
                                fontSize: 20,
                                height: 1.25,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -.4)),
                        const SizedBox(height: 6),
                        Text(
                            'Share your list, pick a film together and set a date.',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: context.colors.light)),
                        const SizedBox(height: 8),
                        TextButton.icon(
                            onPressed: onJoin,
                            style: TextButton.styleFrom(
                                textStyle: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700),
                                padding: EdgeInsets.zero,
                                foregroundColor: context.colors.primaryText),
                            label: const Text('Join Flixie free'),
                            iconAlignment: IconAlignment.end,
                            icon: const Icon(Icons.arrow_forward_rounded,
                                size: 18)),
                      ]))),
          const SizedBox(width: 16),
          Image.asset('assets/icon/community_pips/pip-cosy-movie-night.png',
              width: MediaQuery.sizeOf(context).width < 365 ? 56 : 73,
              excludeFromSemantics: true),
        ])
      ]);
}
