import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flixie_app/core/widgets/flixie_wordmark.dart';
import 'package:flixie_app/features/guides/presentation/widgets/how_to_guides.dart';
import 'package:flixie_app/features/settings/presentation/widgets/watch_providers_sheet.dart';
import '../../models/discovery_topic.dart';
import '../widgets/discovery_choice.dart';
import '../widgets/discovery_example.dart';

/// Replayable discovery, shared by guests and members. No startup data fetching.
class DiscoveryScreen extends StatefulWidget {
  const DiscoveryScreen({super.key, this.topic, this.returning = false});
  final DiscoveryTopic? topic;
  final bool returning;
  @override
  State<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends State<DiscoveryScreen> {
  DiscoveryGroup? _expanded;
  bool _showGuides = false;
  DiscoveryReturnGroup _returnGroup = DiscoveryReturnGroup.films;

  IconData _icon(DiscoveryGroup group) => switch (group) {
        DiscoveryGroup.find => Icons.search_rounded,
        DiscoveryGroup.together => Icons.people_outline_rounded,
        DiscoveryGroup.remember => Icons.edit_note_rounded,
        DiscoveryGroup.collection => Icons.video_library_outlined,
        DiscoveryGroup.community => Icons.forum_outlined,
        DiscoveryGroup.extras => Icons.auto_awesome_outlined,
      };
  void _open(DiscoveryTopic topic) => context.push(discoveryPath(topic: topic));
  void _close() => context.canPop() ? context.pop() : context.go('/');
  void _use(DiscoveryTopic topic) {
    final signedIn = context.read<AuthProvider?>()?.dbUser != null;
    if (topic == DiscoveryTopic.streaming && signedIn) {
      showWatchProvidersSetup(context);
    } else {
      final destination = topic.destination(signedIn: signedIn);
      if (signedIn && destination == '/watchlist') {
        context.go(destination);
      } else {
        context.push(destination);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final topic = widget.topic;
    return Scaffold(
      backgroundColor: context.colors.background,
      body: SafeArea(
          child: Center(
              child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Column(children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 12, 0),
              child: Row(children: [
                const Expanded(
                    child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                            fit: BoxFit.scaleDown, child: FlixieWordmark()))),
                IconButton(
                    tooltip: 'Close Explore Flixie',
                    onPressed: _close,
                    icon: const Icon(Icons.close_rounded)),
              ])),
          Expanded(
              child: SingleChildScrollView(
            key: ValueKey((topic, widget.returning)),
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (topic == null) ...[
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      FlixiePill.choice(
                          label: const Text('Explore everything'),
                          selected: !widget.returning,
                          onSelected: (_) => context.replace(discoveryPath())),
                      FlixiePill.choice(
                          label: const Text('Reasons to return'),
                          selected: widget.returning,
                          onSelected: (_) =>
                              context.replace(discoveryPath(returning: true))),
                    ]),
                    const SizedBox(height: 24),
                    if (widget.returning) ..._returning() else ..._overview(),
                  ] else
                    ..._detail(topic),
                ]),
          )),
        ]),
      ))),
    );
  }

  List<Widget> _overview() => [
        _heading('A little more\nto explore.'),
        const SizedBox(height: 12),
        const Text(
            'Find your next watch. Keep your film story. Bring your people.'),
        const SizedBox(height: 20),
        Row(children: [
          Image.asset('assets/icon/pip_emote_thumbs_up.png',
              width: 64,
              height: 64,
              fit: BoxFit.contain,
              excludeFromSemantics: true),
          const SizedBox(width: 14),
          const Expanded(
              child: Text(
                  'Pick anything you’re curious about. There’s no tour to finish.')),
        ]),
        const SizedBox(height: 20),
        Semantics(
          expanded: _showGuides,
          child: DiscoveryChoice(
            title: 'How-to guides',
            description: 'Read the steps, watch a trailer or try it yourself.',
            icon: Icons.help_outline_rounded,
            onTap: () => setState(() => _showGuides = !_showGuides),
          ),
        ),
        if (_showGuides) const HowToGuides(showHeading: false),
        const Divider(height: 1),
        for (final group in DiscoveryGroup.values) ...[
          Semantics(
              expanded: _expanded == group,
              child: DiscoveryChoice(
                title: group.title,
                description: group.description,
                icon: _icon(group),
                onTap: () => setState(
                    () => _expanded = _expanded == group ? null : group),
              )),
          if (_expanded == group)
            for (final topic
                in DiscoveryTopic.values.where((t) => t.group == group))
              TextButton(
                  onPressed: () => _open(topic),
                  style: TextButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14)),
                  child: Row(children: [
                    Expanded(child: Text(topic.label)),
                    const Icon(Icons.arrow_outward_rounded, size: 18)
                  ])),
          const Divider(height: 1),
        ],
        const SizedBox(height: 20),
        TextButton(
            onPressed: () => context.push('/start-exploring'),
            child: const Text('Choose what to do first')),
        TextButton(
            onPressed: () => context.push('/why-flixie'),
            child: const Text('Take the original story tour')),
        if (context.watch<AuthProvider?>()?.dbUser != null)
          TextButton(
              onPressed: () => context.push('/getting-started?from=settings'),
              child: const Text('Open the detailed Flixie guide')),
      ];

  List<Widget> _returning() => [
        _heading('Something worth\ncoming back for.'),
        const SizedBox(height: 12),
        const Text('Your films, your people, or a little fun in between.'),
        const SizedBox(height: 20),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final group in DiscoveryReturnGroup.values)
            FlixiePill.choice(
                label: Text(group.label),
                selected: _returnGroup == group,
                onSelected: (_) => setState(() => _returnGroup = group)),
        ]),
        const SizedBox(height: 22),
        for (final topic in _returnGroup.topics) ...[
          DiscoveryChoice(
              title: topic.label,
              description: topic.returnReason,
              icon: _icon(topic.group),
              onTap: () => _open(topic)),
          const Divider(),
        ],
        const SizedBox(height: 12),
        const Text(
            'Start with whatever is useful to you. Your watchlist, diary and TV progress work before friends join.'),
        const SizedBox(height: 12),
        const Text(
            'These are things you can do, not new-activity notices. Browsing here does not turn on notifications.'),
      ];

  List<Widget> _detail(DiscoveryTopic topic) => [
        Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
                onPressed: () => context.canPop()
                    ? context.pop()
                    : context.go(discoveryPath()),
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('Explore Flixie'))),
        const SizedBox(height: 16),
        _heading(topic.title),
        const SizedBox(height: 12),
        Text(topic.description),
        const SizedBox(height: 24),
        DiscoveryExample(key: ValueKey(topic), topic: topic),
        if (topic.returnReason != null) ...[
          const SizedBox(height: 24),
          Text('A reason to come back',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(topic.returnReason!),
        ],
        const SizedBox(height: 24),
        FilledButton(
            onPressed: () => _use(topic), child: Text(topic.actionLabel)),
        const SizedBox(height: 10),
        TextButton(
            onPressed: () => context.push(discoveryPath(returning: true)),
            child: const Text('More reasons to return')),
        if (topic == DiscoveryTopic.libraryImport &&
            context.watch<AuthProvider?>()?.dbUser != null)
          TextButton(
              onPressed: () => context.push('/getting-started?from=settings'),
              child: const Text('Where do I get my export files?')),
      ];

  Widget _heading(String text) => Semantics(
      header: true,
      child: Text(text,
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
              fontWeight: FontWeight.w800, height: 1.12, letterSpacing: -.7)));
}
