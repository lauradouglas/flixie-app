import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/safety/safety_service.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import '../../data/genre_community_service.dart';
import '../widgets/community_media.dart';
import '../widgets/genre_review_card.dart';

export '../widgets/genre_review_card.dart' show GenreReviewCard;

class GenreCommunityFeedScreen extends StatefulWidget {
  const GenreCommunityFeedScreen(
      {super.key,
      required this.genreId,
      this.embedded = false,
      this.service = const GenreCommunityService()});
  final int genreId;
  final bool embedded;
  final GenreCommunityService service;
  @override
  State<GenreCommunityFeedScreen> createState() =>
      _GenreCommunityFeedScreenState();
}

class _GenreCommunityFeedScreenState extends State<GenreCommunityFeedScreen> {
  GenreCommunity? _community;
  final _items = <ActivityListItem>[];
  final _showRatings = <int, GenreMemberRating>{};
  final _ratings = <int, GenreMemberRating>{};
  String _sort = 'latest';
  String _filter = 'all';
  String? _cursor, _error;
  bool _loading = true, _more = false, _saving = false;
  int _generation = 0;
  bool _failedMore = false;
  @override
  void initState() {
    super.initState();
    SafetyService.changes.addListener(_safetyChanged);
    _load();
  }

  @override
  void dispose() {
    SafetyService.changes.removeListener(_safetyChanged);
    super.dispose();
  }

  void _safetyChanged() {
    if (mounted) {
      setState(() {
        _items.removeWhere((i) => SafetyService.isBlocked(i.userId));
        _ratings.clear();
        _showRatings.clear();
      });
      _load();
    }
  }

  @override
  void didUpdateWidget(covariant GenreCommunityFeedScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.genreId != widget.genreId) {
      _filter = 'all';
      _community = null;
      _items.clear();
      _ratings.clear();
      _showRatings.clear();
      _cursor = null;
      _load();
    }
  }

  Future<void> _load({bool more = false}) async {
    if (more && (_loading || _more || _cursor == null)) return;
    final generation = more ? _generation : ++_generation;
    setState(() {
      _error = null;
      if (more) {
        _more = true;
      } else {
        _loading = true;
        _more = false;
      }
    });
    try {
      final page = await widget.service.feed(widget.genreId,
          sort: _sort, filter: _filter, cursor: more ? _cursor : null);
      if (!mounted || generation != _generation) return;
      setState(() {
        _community = page.community;
        if (!more) {
          _items.clear();
          _ratings.clear();
          _showRatings.clear();
        }
        final ids = _items.map((i) => '${i.type.value}:${i.id}').toSet();
        _items.addAll(page.items.where((i) =>
            ids.add('${i.type.value}:${i.id}') &&
            !SafetyService.isBlocked(i.userId)));
        _ratings.addAll(page.ratings);
        _showRatings.addAll(page.showRatings);
        _cursor = page.nextCursor;
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() {
          _failedMore = more;
          _error = 'Couldn’t load reviews. Try again.';
        });
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() {
          _loading = false;
          _more = false;
        });
      }
    }
  }

  Future<void> _join() async {
    if (_saving || _community == null) return;
    final joined = !_community!.joined;
    _generation++;
    setState(() {
      _saving = true;
      _loading = false;
      _more = false;
    });
    try {
      await widget.service.setJoined(widget.genreId, joined);
      if (!mounted) return;
      setState(() => _community = _community!.withJoined(joined));
      await _load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Couldn’t change membership. Please try again.')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _changeFeed({String? sort, String? filter}) {
    setState(() {
      _filter = filter ?? _filter;
      _sort = sort ?? _sort;
      _items.clear();
      _ratings.clear();
      _showRatings.clear();
      _cursor = null;
    });
    _load();
  }

  Future<void> _chooseSort() async {
    final value = await showFlixiePromptSheet<String>(
        context: context,
        builder: (sheet) =>
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Sort reviews', style: Theme.of(sheet).textTheme.titleLarge),
              const SizedBox(height: 8),
              for (final choice
                  in const {'latest': 'Latest', 'popular': 'Popular'}.entries)
                ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(choice.value),
                    leading: Icon(choice.key == 'latest'
                        ? Icons.schedule
                        : Icons.trending_up),
                    selected: choice.key == _sort,
                    selectedColor: context.colors.primaryText,
                    trailing:
                        choice.key == _sort ? const Icon(Icons.check) : null,
                    onTap: () => Navigator.pop(sheet, choice.key)),
            ]));
    if (mounted && value != null && value != _sort) _changeFeed(sort: value);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: widget.embedded
            ? null
            : AppBar(title: Text(_community?.name ?? 'Community')),
        body: RefreshIndicator(
            onRefresh: () => _load(),
            child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
                      sliver: SliverToBoxAdapter(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            if (!widget.embedded) ...[
                              Text(
                                  'Joining includes your existing and future public reviews. Private reviews stay private. Leaving removes your reviews here.',
                                  style: TextStyle(
                                      color: context.colors.light,
                                      fontSize: 14,
                                      height: 1.5)),
                              if (_community != null)
                                FilledButton.tonal(
                                    onPressed: _saving ? null : _join,
                                    child: Text(_saving
                                        ? 'Saving…'
                                        : _community!.joined
                                            ? 'Leave community'
                                            : 'Join community')),
                            ],
                            CommunityMediaControls(
                                filter: _filter,
                                scope: widget.genreId == -4
                                    ? 'Show reviews'
                                    : 'Film reviews',
                                onChanged:
                                    widget.genreId < 0 && widget.genreId != -4
                                        ? (value) => _changeFeed(filter: value)
                                        : null,
                                action: TextButton(
                                    style: TextButton.styleFrom(
                                        padding: EdgeInsets.zero,
                                        foregroundColor:
                                            context.colors.primaryText),
                                    onPressed: _saving ? null : _chooseSort,
                                    child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Flexible(
                                              child: Text(
                                                  _sort == 'latest'
                                                      ? 'Latest'
                                                      : 'Popular',
                                                  style: const TextStyle(
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w700))),
                                          const Icon(Icons.expand_more,
                                              size: 18)
                                        ]))),
                          ]))),
                  if (_loading)
                    const SliverToBoxAdapter(
                        child: Center(
                            child: Padding(
                                padding: EdgeInsets.all(24),
                                child: CircularProgressIndicator())))
                  else if (_items.isEmpty && _error == null)
                    const SliverToBoxAdapter(
                        child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                                'No public reviews from members yet. Join and share a review to start the conversation.')))
                  else
                    SliverList.builder(
                        itemCount: _items.length,
                        itemBuilder: (context, index) => Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            child: GenreReviewCard(
                                key: ValueKey(
                                    (_items[index].type, _items[index].id)),
                                divider: index + 1 < _items.length,
                                item: _items[index],
                                genreName: _community?.name ?? 'Community',
                                onReturn: () => _load(),
                                rating: _items[index].showId != null
                                    ? _showRatings[_items[index].showId]
                                    : _ratings[_items[index].movieId]))),
                  SliverToBoxAdapter(
                      child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Center(
                              child: _error != null
                                  ? TextButton(
                                      onPressed: () => _load(more: _failedMore),
                                      child: Text(_error!))
                                  : _more
                                      ? const CircularProgressIndicator()
                                      : _cursor != null && !_loading
                                          ? TextButton(
                                              onPressed: () =>
                                                  _load(more: true),
                                              child: const Text(
                                                  'Load more reviews'))
                                          : const SizedBox.shrink()))),
                ])),
      );
}
