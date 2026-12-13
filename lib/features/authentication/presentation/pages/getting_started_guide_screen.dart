import 'package:flixie_app/l10n/localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_wordmark.dart';
import 'package:flixie_app/features/library_import/data/library_export_links.dart';

class GettingStartedGuideScreen extends StatefulWidget {
  const GettingStartedGuideScreen({
    super.key,
    this.openedFromSettings = false,
  });

  final bool openedFromSettings;

  @override
  State<GettingStartedGuideScreen> createState() =>
      _GettingStartedGuideScreenState();
}

class _GettingStartedGuideScreenState extends State<GettingStartedGuideScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  List<_GuidePageData> get _pages => [
        _GuidePageData(
          eyebrow: 'DISCOVER',
          title: context.l10n.findYourNextFavourite,
          description:
              'Flixie learns from your taste and brings recommendations, trending picks and search together.',
          heroIcon: Icons.auto_awesome_rounded,
          accent: FlixieColors.primary,
          actions: [
            const _GuideAction(Icons.refresh_rounded,
                'Refresh Just for you whenever you want fresh picks'),
            _GuideAction(Icons.favorite_outline_rounded,
                context.l10n.guideFavouriteAction),
            const _GuideAction(Icons.visibility_off_outlined,
                'Use Not interested to improve future recommendations'),
          ],
        ),
        const _GuidePageData(
          eyebrow: 'KEEP TRACK',
          title: 'Build your film life',
          description:
              'Save what is next, log what you watched and leave ratings or reviews you can revisit later.',
          heroIcon: Icons.bookmark_added_rounded,
          accent: FlixieColors.tertiary,
          actions: [
            _GuideAction(Icons.bookmark_outline_rounded,
                'Tap Watchlist on any film or show to save it for later'),
            _GuideAction(Icons.check_circle_outline_rounded,
                'Tap Watched to create a film log with its date and notes'),
            _GuideAction(Icons.star_outline_rounded,
                'Add a rating or review to each individual watch'),
          ],
        ),
        const _GuidePageData(
          eyebrow: 'BRING YOUR LIBRARY',
          title: 'Move in without starting over',
          description:
              'Already use IMDb or Letterboxd? Export your ratings and watchlist, then bring the downloaded files into Flixie.',
          heroIcon: Icons.move_to_inbox_rounded,
          accent: FlixieColors.secondary,
          actions: [
            _GuideAction(Icons.star_outline_rounded,
                'IMDb: open Your Ratings or Your Watchlist on the website, then choose Export at the top right'),
            _GuideAction(Icons.archive_outlined,
                'Letterboxd: open Settings → Import & Export, then choose Export Your Data'),
            _GuideAction(Icons.file_upload_outlined,
                'In Flixie, open Settings → Import ratings & watchlist and choose the downloaded ZIP or CSV files'),
          ],
          externalLinks: [
            _GuideExternalLink('IMDb ratings', imdbRatingsExportUrl),
            _GuideExternalLink('IMDb watchlist', imdbWatchlistExportUrl),
            _GuideExternalLink('Letterboxd export', letterboxdExportUrl),
          ],
        ),
        const _GuidePageData(
          eyebrow: 'WHERE TO WATCH',
          title: 'See what is on your services',
          description:
              'Choose your streaming services once and Flixie will highlight where your saved films are available.',
          heroIcon: Icons.live_tv_rounded,
          accent: FlixieColors.warning,
          actions: [
            _GuideAction(Icons.settings_outlined,
                'Open Settings → Watch Providers and select your services'),
            _GuideAction(Icons.play_circle_outline_rounded,
                'Check Where to watch on every film and show page'),
            _GuideAction(Icons.bookmarks_outlined,
                'Your Watchlist can show which saved titles are available'),
          ],
        ),
        const _GuidePageData(
          eyebrow: 'WATCH TOGETHER',
          title: 'Plan it with friends',
          description:
              'Turn “we should watch that” into an actual plan, then keep everyone together in Flixie.',
          heroIcon: Icons.people_alt_rounded,
          accent: FlixieColors.secondary,
          actions: [
            _GuideAction(Icons.event_available_outlined,
                'Tap Invite on a film to create a Watch Plan with a friend'),
            _GuideAction(Icons.groups_rounded,
                'Open Social to create a group for your film crew'),
            _GuideAction(Icons.forum_outlined,
                'Chat directly with friends or inside a group'),
          ],
        ),
        const _GuidePageData(
          eyebrow: 'BETTER TOGETHER',
          title: 'Flixie is better with friends',
          description:
              'Build joint lists, plan film nights and see what your people are loving. Invite your first film friend to get started.',
          heroIcon: Icons.playlist_add_check_circle_rounded,
          accent: FlixieColors.success,
          actions: [
            _GuideAction(Icons.add_rounded,
                'Create lists from your profile or any film page'),
            _GuideAction(Icons.group_add_outlined,
                'Choose selected friends who can add to a joint list'),
            _GuideAction(Icons.person_add_alt_1_rounded,
                'Invite a film friend and unlock your profile badge'),
          ],
          actionLabel: 'Invite a film friend',
        ),
      ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finish() {
    if (widget.openedFromSettings && context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  void _next() {
    if (_page == _pages.length - 1) {
      _finish();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _openExternal(String url) async {
    var opened = false;
    try {
      opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      opened = false;
    }
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Couldn’t open the export page. Please try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final page = _pages[_page];
    return Scaffold(
      backgroundColor: context.colors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 12, 4),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 16,
                runSpacing: 4,
                children: [
                  const FlixieWordmark(),
                  TextButton(
                    onPressed: _finish,
                    child: Text(widget.openedFromSettings ? 'Close' : 'Skip'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (value) => setState(() => _page = value),
                itemBuilder: (context, index) => _GuidePage(
                  data: _pages[index],
                  onExternalLink: _openExternal,
                  onAction: _pages[index].actionLabel == null
                      ? null
                      : () => context.push(
                            '/invite-friend?from=getting_started',
                          ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _pages.length,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: index == _page ? 24 : 7,
                        height: 7,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: index == _page
                              ? page.accent
                              : context.colors.medium.withValues(alpha: .35),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: FlixieColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: _next,
                      child: Text(
                        _page == _pages.length - 1
                            ? widget.openedFromSettings
                                ? 'Done'
                                : 'Start exploring'
                            : 'Next',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuidePage extends StatelessWidget {
  const _GuidePage({
    required this.data,
    this.onAction,
    this.onExternalLink,
  });

  final _GuidePageData data;
  final VoidCallback? onAction;
  final ValueChanged<String>? onExternalLink;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
      child: Column(
        children: [
          Container(
            width: 150,
            height: 150,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  data.accent.withValues(alpha: .34),
                  data.accent.withValues(alpha: .06),
                ],
              ),
              border: Border.all(color: data.accent.withValues(alpha: .45)),
            ),
            child: Icon(data.heroIcon, color: data.accent, size: 66),
          ),
          const SizedBox(height: 24),
          Text(
            data.eyebrow,
            style: TextStyle(
              color: data.accent,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 2.2,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            data.title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.colors.white,
              fontSize: 28,
              height: 1.08,
              fontWeight: FontWeight.w900,
              letterSpacing: -.5,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            data.description,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.colors.light,
              fontSize: 14,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.colors.surfaceElevated,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: data.accent.withValues(alpha: .24)),
            ),
            child: Column(
              children: data.actions
                  .map((action) => _GuideActionRow(
                        action: action,
                        accent: data.accent,
                        isLast: action == data.actions.last,
                      ))
                  .toList(),
            ),
          ),
          if (data.actionLabel != null && onAction != null) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.ios_share_rounded),
                label: Text(data.actionLabel!),
                style: OutlinedButton.styleFrom(
                  foregroundColor: data.accent,
                  side: BorderSide(color: data.accent.withValues(alpha: .7)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ],
          if (data.externalLinks.isNotEmpty && onExternalLink != null) ...[
            const SizedBox(height: 14),
            ...data.externalLinks.map(
              (link) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SizedBox(
                  width: double.infinity,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: OutlinedButton(
                      onPressed: () => onExternalLink!(link.url),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: data.accent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        side: BorderSide(
                          color: data.accent.withValues(alpha: .7),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.open_in_new_rounded, size: 19),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Open ${link.label}',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _GuideActionRow extends StatelessWidget {
  const _GuideActionRow({
    required this.action,
    required this.accent,
    required this.isLast,
  });

  final _GuideAction action;
  final Color accent;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(action.icon, color: accent, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  action.label,
                  style: TextStyle(
                    color: context.colors.white,
                    fontSize: 13,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!isLast)
          Divider(color: FlixieColors.primary.withValues(alpha: .12)),
      ],
    );
  }
}

class _GuidePageData {
  const _GuidePageData({
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.heroIcon,
    required this.accent,
    required this.actions,
    this.actionLabel,
    this.externalLinks = const [],
  });

  final String eyebrow;
  final String title;
  final String description;
  final IconData heroIcon;
  final Color accent;
  final List<_GuideAction> actions;
  final String? actionLabel;
  final List<_GuideExternalLink> externalLinks;
}

class _GuideAction {
  const _GuideAction(this.icon, this.label);

  final IconData icon;
  final String label;
}

class _GuideExternalLink {
  const _GuideExternalLink(this.label, this.url);

  final String label;
  final String url;
}
