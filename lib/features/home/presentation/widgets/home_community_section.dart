import '../../domain/home_community_selection.dart';
import 'home_tablet_layout.dart';
import 'home_activity_story.dart';
import '../models/home_activity_presentation.dart';
import 'package:flixie_app/features/social/data/starred_people.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/core/safety/safety_service.dart';
import 'package:flixie_app/features/social/data/community_service.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import 'section_header.dart';

class HomeCommunitySection extends StatefulWidget {
  const HomeCommunitySection(
      {super.key,
      required this.userId,
      this.previewLimit = 3,
      this.service = const CommunityService()});
  final String userId;
  final int previewLimit;
  final CommunityService service;
  @override
  State<HomeCommunitySection> createState() => HomeCommunitySectionState();
}

class HomeCommunitySectionState extends State<HomeCommunitySection> {
  List<ActivityListItem> _items = [];
  bool _loading = true, _failed = false;
  int _generation = 0;
  @override
  void initState() {
    super.initState();
    StarredPeople.instance.addListener(_starsChanged);
    SafetyService.changes.addListener(_safetyChanged);
    refresh();
  }

  void _starsChanged() {
    if (mounted) refresh();
  }

  @override
  void dispose() {
    StarredPeople.instance.removeListener(_starsChanged);
    SafetyService.changes.removeListener(_safetyChanged);
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant HomeCommunitySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId ||
        oldWidget.previewLimit != widget.previewLimit) {
      _items = [];
      refresh();
    }
  }

  void _safetyChanged() {
    setState(() =>
        _items.removeWhere((item) => SafetyService.isBlocked(item.userId)));
  }

  Future<void> refresh() async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _failed = false;
      _items = [];
    });
    try {
      final page = await widget.service
          .load(sort: 'for-you', limit: widget.previewLimit);
      if (mounted && generation == _generation) {
        setState(() => _items = selectHomeCommunityItems(page.items
                .where((item) => !SafetyService.isBlocked(item.userId)))
            .take(widget.previewLimit)
            .toList());
      }
    } catch (_) {
      if (mounted && generation == _generation) setState(() => _failed = true);
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _open(String route) async {
    await context.push(route);
  }

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
            padding: EdgeInsets.symmetric(
                horizontal: HomeTabletLayout.active(context) ? 12 : 20),
            child: Divider(
                key: const ValueKey('home-community-section-divider'),
                height: 24,
                thickness: 1,
                color: context.colors.tabBarBorder)),
        HomeSectionHeader(
            title: 'Around Flixie',
            onSeeAll: () => _open('/friends-activity?tab=community')),
        Padding(
            padding: HomeTabletLayout.active(context)
                ? const EdgeInsets.fromLTRB(12, 0, 12, 8)
                : const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (_loading)
                const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: LinearProgressIndicator())
              else if (_failed) ...[
                const Text('Couldn’t load Around Flixie.'),
                TextButton(onPressed: refresh, child: const Text('Try again'))
              ] else if (_items.isEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                    'No public posts yet. Discover reviews and lists shared around Flixie.'),
                TextButton(
                    onPressed: () => _open('/friends-activity?tab=community'),
                    child: const Text('Explore Around Flixie'))
              ] else if (HomeTabletLayout.portrait(context))
                Column(children: [
                  for (var i = 0; i < _items.length; i += 2) ...[
                    if (i > 0)
                      Divider(height: 16, color: context.colors.tabBarBorder),
                    if (i + 1 < _items.length)
                      Table(
                          key: ValueKey('home-community-pair-$i'),
                          defaultVerticalAlignment:
                              TableCellVerticalAlignment.intrinsicHeight,
                          border: TableBorder(
                              verticalInside: BorderSide(
                                  color: context.colors.tabBarBorder)),
                          children: [
                            TableRow(children: [
                              Padding(
                                  padding:
                                      const EdgeInsetsDirectional.only(end: 12),
                                  child: _story(_items[i])),
                              Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                      start: 12),
                                  child: _story(_items[i + 1])),
                            ])
                          ])
                    else
                      _story(_items[i]),
                  ]
                ])
              else
                for (final item in _items) ...[
                  if (!identical(item, _items.first))
                    Divider(
                        height: 16,
                        thickness: .5,
                        color:
                            context.colors.tabBarBorder.withValues(alpha: .55)),
                  _story(item),
                ],
            ])),
      ]);

  Widget _story(ActivityListItem item) => HomeActivityStory(
      item: item,
      community: true,
      bottomSpacing: 0,
      onComments: () => _open(widget.service.postPath(item)),
      onOpen: () => _open(HomeActivityPresentation(item).listPath ??
          widget.service.postPath(item)),
      onProfile: () => _open('/community/profiles/${item.userId}'));
}
