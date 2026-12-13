import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flutter/material.dart';
import '../pages/community_activity_feed.dart';
import '../pages/friends_activity_feed.dart';

/// Mount scopes on first visit and retain their state and scroll position.
class SocialActivityView extends StatefulWidget {
  const SocialActivityView({super.key, this.feeds, this.active = true});
  final List<Widget>? feeds;
  final bool active;
  @override
  State<SocialActivityView> createState() => _SocialActivityViewState();
}

class _SocialActivityViewState extends State<SocialActivityView> {
  int _selected = 2;
  final _visited = <int>{2};
  @override
  Widget build(BuildContext context) {
    final feeds = widget.feeds ??
        [
          CommunityActivityFeed(
              initialFollowing: true,
              showAudienceSelector: false,
              active: widget.active && _selected == 0),
          const FriendsActivityFeed(),
          CommunityActivityFeed(
              showAudienceSelector: false,
              active: widget.active && _selected == 2),
        ];
    return LayoutBuilder(builder: (context, constraints) {
      final choices = [
        for (final (index, label)
            in ['Following', 'Friends', 'Around Flixie'].indexed)
          FlixiePill.choice(
              label: Text(label),
              selected: _selected == index,
              onSelected: (_) => setState(() {
                    _selected = index;
                    _visited.add(index);
                  })),
      ];
      // Keep a useful feed viewport when large text would wrap every audience
      // onto its own row. Full labels stay reachable by horizontal scrolling.
      final short = constraints.maxHeight < 220;
      return Column(children: [
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: short
                  ? SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(spacing: 8, children: choices))
                  : Wrap(spacing: 8, children: choices),
            )),
        Expanded(
            child: IndexedStack(index: _selected, children: [
          for (var i = 0; i < feeds.length; i++)
            _visited.contains(i)
                ? KeyedSubtree(
                    key: ValueKey('activity-scope-$i'), child: feeds[i])
                : const SizedBox.shrink(),
        ])),
      ]);
    });
  }
}
