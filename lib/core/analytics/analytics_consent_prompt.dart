import 'dart:async';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:flixie_app/app/router/router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';

import 'analytics_consent.dart';
import 'flixie_analytics.dart';

/// Keeps optional analytics consent from covering the introduction or sign-in.
class RoutedAnalyticsConsentPrompt extends StatefulWidget {
  const RoutedAnalyticsConsentPrompt(
      {super.key, required this.router, required this.child});
  final GoRouter router;
  final Widget child;

  @override
  State<RoutedAnalyticsConsentPrompt> createState() =>
      _RoutedAnalyticsConsentPromptState();
}

class _RoutedAnalyticsConsentPromptState
    extends State<RoutedAnalyticsConsentPrompt> {
  bool _refreshQueued = false;

  @override
  void initState() {
    super.initState();
    widget.router.routerDelegate.addListener(_routeChanged);
  }

  @override
  void didUpdateWidget(covariant RoutedAnalyticsConsentPrompt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.router != widget.router) {
      oldWidget.router.routerDelegate.removeListener(_routeChanged);
      widget.router.routerDelegate.addListener(_routeChanged);
    }
  }

  void _routeChanged() {
    if (_refreshQueued) return;
    _refreshQueued = true;
    // Initial route restoration can notify while the Router below this wrapper
    // is building. Observe the committed route in a safe, subsequent frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshQueued = false;
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    widget.router.routerDelegate.removeListener(_routeChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final configuration = widget.router.routerDelegate.currentConfiguration;
    final path = configuration.uri.path;
    return AnalyticsConsentPrompt(
        // Incoming '/' may still be resolving to splash or welcome.
        deferPrompt: configuration.isEmpty ||
            path == '/welcome' ||
            path == '/splash' ||
            path.startsWith('/auth/'),
        child: widget.child);
  }
}

class AnalyticsConsentPrompt extends StatefulWidget {
  const AnalyticsConsentPrompt(
      {required this.child, this.deferPrompt = false, super.key});

  final Widget child;
  final bool deferPrompt;

  @override
  State<AnalyticsConsentPrompt> createState() => _AnalyticsConsentPromptState();
}

class _AnalyticsConsentPromptState extends State<AnalyticsConsentPrompt> {
  bool _promptScheduled = false;
  Timer? _delay;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    context.watch<AnalyticsController>().consent;
    _queuePrompt();
  }

  @override
  void didUpdateWidget(covariant AnalyticsConsentPrompt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.deferPrompt) {
      _delay?.cancel();
      _promptScheduled = false;
    } else if (oldWidget.deferPrompt) {
      _queuePrompt();
    }
  }

  void _queuePrompt() {
    if (widget.deferPrompt ||
        context.read<AnalyticsController>().consent !=
            AnalyticsConsent.unknown ||
        _promptScheduled) {
      return;
    }
    _promptScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _schedulePrompt());
  }

  void _schedulePrompt() {
    if (!mounted || widget.deferPrompt) {
      _promptScheduled = false;
      return;
    }
    // The router replaces its initial splash route shortly after launch. Give
    // that transition time to complete so it cannot dismiss this dialog.
    _delay?.cancel();
    _delay = Timer(const Duration(milliseconds: 300), () {
      if (mounted) _showPrompt();
    });
  }

  Future<void> _showPrompt() async {
    if (!mounted || widget.deferPrompt) return;
    final analytics = context.read<AnalyticsController>();
    if (analytics.consent != AnalyticsConsent.unknown) return;
    // This widget is installed by MaterialApp.router's builder, which is
    // above the Navigator. Use the router's context so the dialog has a
    // Navigator ancestor instead of trying to push from the builder context.
    final navigatorContext = rootNavigatorKey.currentContext;
    if (navigatorContext == null) {
      _promptScheduled = false;
      _schedulePrompt();
      return;
    }

    await showFlixiePromptSheet<void>(
      context: navigatorContext,
      isDismissible: false,
      builder: (dialogContext) => FlixiePromptSheetContent(
        title: const Text('Help make Flixie better'),
        content: const AnalyticsConsentSummary(),
        actions: [
          LayoutBuilder(builder: (context, constraints) {
            final buttonWidth = constraints.maxWidth < 360 ||
                    MediaQuery.textScalerOf(context).scale(1) > 1.4
                ? constraints.maxWidth
                : (constraints.maxWidth - 10) / 2;
            return Wrap(
              alignment: WrapAlignment.end,
              spacing: 10,
              runSpacing: 8,
              children: [
                SizedBox(
                    width: buttonWidth,
                    child: OutlinedButton(
                      onPressed: () async {
                        await analytics.decline();
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                      ),
                      child: const Text('Decline'),
                    )),
                SizedBox(
                    width: buttonWidth,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: FlixieColors.primary,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                      ),
                      onPressed: () async {
                        await analytics.allow();
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                      },
                      child: const Text('Allow analytics'),
                    )),
              ],
            );
          }),
        ],
      ),
    );
    // A route rebuild can still dismiss a dialog during an unusually slow
    // startup. Reopen it once the router is stable unless a choice was made.
    if (mounted && analytics.consent == AnalyticsConsent.unknown) {
      _promptScheduled = false;
      _schedulePrompt();
    }
  }

  @override
  void dispose() {
    _delay?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Short consent summary with the complete disclosure available before choosing.
class AnalyticsConsentSummary extends StatelessWidget {
  const AnalyticsConsentSummary({super.key});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
              'Share optional usage analytics to help us understand what works and improve the app.'),
          const SizedBox(height: 24),
          const _ConsentFact(
            icon: Icons.bar_chart_rounded,
            title: 'App usage and device information',
            description: 'Processed by Firebase and PostHog.',
          ),
          const SizedBox(height: 18),
          const _ConsentFact(
            icon: Icons.verified_user_outlined,
            title: 'Which pages you open',
            description:
                'PostHog receives the public ID and title or name for movies, shows and people you open, your platform and whether you’re signed in.',
          ),
          const SizedBox(height: 18),
          const _ConsentFact(
            icon: Icons.tune_rounded,
            title: 'You’re in control',
            description:
                'Off until you allow it. Change your choice in Settings.',
          ),
          const SizedBox(height: 16),
          Divider(color: context.colors.light.withValues(alpha: .15)),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(top: 8),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            shape: const Border(),
            collapsedShape: const Border(),
            title: Text('What’s collected & how it’s used',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: context.colors.white)),
            children: const [
              Text(
                'If you choose to allow analytics, Flixie uses Google Analytics '
                'for Firebase and PostHog to understand how the app is used and improve its '
                'features and reliability. This may collect app interactions, '
                'session information, device and operating-system information, an '
                'app-instance identifier, and approximate location '
                'derived from a masked IP address. The app-instance identifier lets '
                'the analytics providers associate events from this app installation.\n\n'
                'Only PostHog receives catalogue page IDs and titles or names. '
                'Flixie does not send analytics providers your account ID, name, '
                'email address, username, reviews, messages or watch history. We do not '
                'use analytics for advertising or cross-app tracking, '
                'and we do not link analytics data to your Flixie account.\n\n'
                'Analytics is disabled unless you choose to allow it. You can '
                'change your choice at any time under Settings → Share usage '
                'analytics. Data already processed may remain in aggregated '
                'reports in accordance with the providers’ retention and deletion '
                'practices.',
              )
            ],
          ),
        ],
      );
}

class _ConsentFact extends StatelessWidget {
  const _ConsentFact(
      {required this.icon, required this.title, required this.description});
  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 20, color: context.colors.primaryText),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: context.colors.white)),
              const SizedBox(height: 2),
              Text(description),
            ],
          )),
        ],
      );
}
