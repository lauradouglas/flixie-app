import 'package:flixie_app/app/theme/flixie_pill_style.dart';
import 'package:flixie_app/core/widgets/genre_icon.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flixie_app/core/widgets/flixie_refresh.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import '../../data/genre_community_service.dart';
import '../widgets/community_identity.dart';
import '../widgets/community_shortcuts.dart';

class GenreCommunitiesView extends StatefulWidget {
  const GenreCommunitiesView(
      {super.key,
      this.service = const GenreCommunityService(),
      this.showPlanActions = true});
  final GenreCommunityService service;
  final bool showPlanActions;
  @override
  State<GenreCommunitiesView> createState() => _GenreCommunitiesViewState();
}

class _GenreCommunitiesViewState extends State<GenreCommunitiesView> {
  List<GenreCommunity> _items = [];
  final Set<int> _busy = {};
  final Set<int> _retained = {};
  final Map<int, bool> _undo = {}, _failed = {};
  final _searchController = TextEditingController();
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filter(bool joined) => setState(() {
        _joinedOnly = joined;
        _retained.clear();
        _undo.clear();
      });
  String _search = '';
  bool _loading = true, _joinedOnly = false;
  String? _error;
  int _generation = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_busy.isNotEmpty) return;
    final generation = ++_generation;
    try {
      final items = await widget.service.list();
      if (mounted && generation == _generation) {
        setState(() {
          // A membership may have changed while its space was open.
          for (final g in items) {
            if (_undo[g.id] == g.joined) _undo.remove(g.id);
            if (_failed[g.id] == g.joined) _failed.remove(g.id);
            if (g.joined) _retained.remove(g.id);
          }
          _items = items;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _error = 'Couldn’t load communities. Pull to retry.');
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _confirm(GenreCommunity community) async {
    final confirmed = await showFlixiePromptSheet<bool>(
        context: context,
        builder: (context) => FlixiePromptSheetContent(
              title: Text(
                  '${community.joined ? 'Leave' : 'Join'} ${community.name}?'),
              content: Text(community.joined
                  ? 'Your contributions disappear from this community. Your original reviews stay intact.'
                  : 'Your existing and future ratings count towards community scores when public sharing is on. Your public reviews can appear here. Joining does not follow anyone or turn on public sharing.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(community.joined
                        ? 'Leave community'
                        : 'Join community'))
              ],
            ));
    if (confirmed == true && mounted) await _join(community, !community.joined);
  }

  Future<void> _join(GenreCommunity community, bool target) async {
    if (_busy.contains(community.id)) return;
    _generation++;
    setState(() {
      _busy.add(community.id);
      _failed.remove(community.id);
    });
    try {
      await widget.service.setJoined(community.id, target);
      if (mounted) {
        setState(() {
          _items = _items
              .map((g) => g.id == community.id ? g.withJoined(target) : g)
              .toList();
          _undo[community.id] = !target;
          if (!target && _joinedOnly) _retained.add(community.id);
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed[community.id] = target);
    } finally {
      if (mounted) setState(() => _busy.remove(community.id));
    }
  }

  Future<void> _open(GenreCommunity community) async {
    await context.push('/genre-communities/${community.id}');
    if (mounted) await _load();
  }

  Widget _row(GenreCommunity g) {
    final busy = _busy.contains(g.id);
    final light = Theme.of(context).brightness == Brightness.light;
    final joinedInk = light
        ? Theme.of(context).colorScheme.onSecondaryContainer
        : const Color(0xFFA3ECDF);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);
    final button = TextButton(
        onPressed: busy ? null : () => _confirm(g),
        style: TextButton.styleFrom(
            minimumSize: const Size(80, 44),
            foregroundColor: g.joined ? joinedInk : context.colors.primaryText,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            textStyle: const TextStyle(
                fontFamily: 'Manrope',
                fontSize: 13,
                fontWeight: FontWeight.w600)),
        child: AnimatedSwitcher(
            duration: duration,
            child: Row(
                key: ValueKey('$busy:${g.joined}'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!busy && !g.joined) ...[
                    const Icon(Icons.add, size: 18),
                    const SizedBox(width: 4),
                  ],
                  Text(busy
                      ? 'Saving…'
                      : g.joined
                          ? '✓ Joined'
                          : 'Join'),
                ])));
    final title = InkWell(
        onTap: () => _open(g),
        child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              IconTheme(
                  data: IconThemeData(
                      color: FlixiePillStyle.genreColors(
                              g.name, Theme.of(context).brightness)
                          .$2),
                  child: GenreIcon(g.name, size: 22)),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(g.name,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(CommunityIdentity.localizedBlurb(context, g.id),
                        style: TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: context.colors.light)),
                  ])),
            ])));
    return Padding(
        key: ValueKey('community:${g.id}'),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 2),
          LayoutBuilder(
              builder: (context, constraints) => constraints.maxWidth < 280 ||
                      MediaQuery.textScalerOf(context).scale(15) > 22
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                          title,
                          Align(alignment: Alignment.centerRight, child: button)
                        ])
                  : Row(children: [
                      Expanded(child: title),
                      const SizedBox(width: 12),
                      button
                    ])),
          if (_failed.containsKey(g.id) || _undo.containsKey(g.id))
            Semantics(
                liveRegion: true,
                child: Padding(
                    padding: const EdgeInsets.only(left: 46),
                    child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        children: [
                          Text(
                              _failed.containsKey(g.id)
                                  ? 'Couldn’t save. Membership unchanged.'
                                  : g.joined
                                      ? 'You’re in. Welcome!'
                                      : 'You left ${g.name}.',
                              style: TextStyle(
                                  fontSize: 12, color: context.colors.light)),
                          TextButton(
                              onPressed: busy
                                  ? null
                                  : () =>
                                      _join(g, _failed[g.id] ?? _undo[g.id]!),
                              child: Text(_failed.containsKey(g.id)
                                  ? 'Retry'
                                  : 'Undo')),
                        ]))),
          const SizedBox(height: 2),
        ]));
  }

  Widget _link(String label, IconData icon, String path,
          {bool trailing = false}) =>
      TextButton(
          onPressed: () => context.push(path),
          style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              foregroundColor: context.colors.primaryText),
          child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              children: [
                Icon(icon, size: 18),
                Text(label,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700)),
                if (trailing) const Icon(Icons.chevron_right, size: 16),
              ]));

  @override
  Widget build(BuildContext context) {
    final joined = _items.where((g) => g.joined).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final query = _search.trim().toLowerCase();
    final visible = _items
        .where((g) =>
            (!_joinedOnly || g.joined || _retained.contains(g.id)) &&
            g.name.toLowerCase().contains(query))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    return FlixieRefresh(
        onRefresh: _load,
        child: CustomScrollView(
          key: const PageStorageKey('genre-communities'),
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                sliver: SliverToBoxAdapter(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      if (widget.showPlanActions)
                        SizedBox(
                            width: double.infinity,
                            child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                children: [
                                  _link('Watch plans',
                                      Icons.calendar_month_outlined, '/plans'),
                                  _link('Pick together', Icons.shuffle,
                                      '/pick-for-us?company=friend'),
                                ])),
                      const SizedBox(height: 6),
                      TextField(
                          controller: _searchController,
                          onChanged: (value) => setState(() => _search = value),
                          style: const TextStyle(fontSize: 14),
                          decoration: InputDecoration(
                              hintText: 'Search communities',
                              prefixIcon: const Icon(Icons.search, size: 20),
                              suffixIcon: _search.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: 'Clear search',
                                      icon: const Icon(Icons.close, size: 18),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() => _search = '');
                                      }),
                              filled: true,
                              fillColor: context.colors.surface,
                              enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none),
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none))),
                      if (_items.isNotEmpty &&
                          query.isEmpty &&
                          !_joinedOnly) ...[
                        const SizedBox(height: 18),
                        CommunityShortcuts(joined: joined, onOpen: _open),
                      ],
                      const SizedBox(height: 8),
                      LayoutBuilder(builder: (context, constraints) {
                        final wide = constraints.maxWidth >= 520 &&
                            MediaQuery.textScalerOf(context).scale(14) <= 17;
                        return SizedBox(
                            width: double.infinity,
                            child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                children: [
                                  Wrap(spacing: 8, children: [
                                    FlixiePill.choice(
                                        label:
                                            Text(wide ? 'Explore all' : 'All'),
                                        showCheckmark: false,
                                        selected: !_joinedOnly,
                                        onSelected: (_) => _filter(false)),
                                    FlixiePill.choice(
                                        label: Text(
                                            '${wide ? 'Your communities' : 'Joined'} · ${joined.length}'),
                                        showCheckmark: false,
                                        selected: _joinedOnly,
                                        onSelected: (_) => _filter(true)),
                                  ]),
                                  _link(
                                      wide ? 'Private communities' : 'Private',
                                      Icons.lock_outline,
                                      '/private-communities',
                                      trailing: true),
                                ]));
                      }),
                      if (_error != null)
                        TextButton(onPressed: _load, child: Text(_error!)),
                    ]))),
            if (_loading)
              const SliverToBoxAdapter(
                  child: Center(child: CircularProgressIndicator()))
            else if (visible.isEmpty)
              SliverToBoxAdapter(
                  child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(children: [
                        Text(_search.isNotEmpty
                            ? 'No communities match your search.'
                            : 'Your people are out there. Explore all communities to find yours.'),
                        TextButton(
                            onPressed: () {
                              _searchController.clear();
                              _search = '';
                              _filter(false);
                            },
                            child: Text(_search.isNotEmpty
                                ? 'Clear search'
                                : 'Explore communities'))
                      ])))
            else
              SliverList.builder(
                  itemCount: visible.length,
                  itemBuilder: (context, index) => _row(visible[index])),
            SliverToBoxAdapter(
                child: SizedBox(
                    height: 24 + MediaQuery.paddingOf(context).bottom)),
          ],
        ));
  }
}
