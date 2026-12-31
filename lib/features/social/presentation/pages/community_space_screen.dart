import '../widgets/community_discover.dart';
import '../widgets/community_media.dart';
import '../widgets/community_member_row.dart';
import '../widgets/private_community_manage_sheet.dart';
import 'package:flixie_app/core/widgets/flixie_back_button.dart';
import 'package:flixie_app/core/utils/skeleton.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/safety/safety_service.dart';
import '../../data/community_space_service.dart';
import '../../data/genre_community_service.dart';
import '../widgets/community_identity.dart';
import 'genre_community_feed_screen.dart';
import 'community_discussion_screen.dart';
import 'community_poll_composer.dart';
import '../widgets/discussion/discussion_preview.dart';

class CommunitySpaceScreen extends StatefulWidget {
  const CommunitySpaceScreen(
      {super.key,
      required this.communityId,
      this.service = const CommunitySpaceService(),
      this.membership = const GenreCommunityService()});
  final int communityId;
  final CommunitySpaceService service;
  final GenreCommunityService membership;
  @override
  State<CommunitySpaceScreen> createState() => _CommunitySpaceScreenState();
}

class _CommunitySpaceScreenState extends State<CommunitySpaceScreen> {
  Map<String, dynamic>? _community;
  String? _error;
  bool _busy = false;
  int _revision = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final value = await widget.service.get(widget.communityId, '');
      if (mounted) {
        setState(() {
          _community = value;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Couldn’t load this community. Try again.');
      }
    }
  }

  Future<void> _join() async {
    if (_busy || _community == null) return;
    final joined = _community!['joined'] == true;
    final private = _community!['private'] == true;
    if (private && _community!['role'] == 'OWNER') {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'You own this community. Manage your members from the settings button.')));
      return;
    }
    final confirmed = await showFlixiePromptSheet<bool>(
        context: context,
        builder: (context) => FlixiePromptSheetContent(
                title: Text(joined
                    ? 'Leave ${_community!['name']}?'
                    : 'Join ${_community!['name']}?'),
                content: Text(joined
                    ? 'Your contributions disappear from this community. Original reviews stay intact.'
                    : 'Your existing and future ratings count towards community scores when public sharing is on. Your public reviews can appear here. Joining does not turn on public sharing. Discussions you publish are visible to people browsing the community.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: Text(joined ? 'Leave' : 'Join'))
                ]));
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.membership.setJoined(widget.communityId, !joined);
      if (private && mounted) {
        context.pop();
        return;
      }
      if (mounted) {
        setState(() {
          _community!['joined'] = !joined;
          _revision++;
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Couldn’t change membership. Try again.')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
      length: 4,
      child: Scaffold(
          appBar: AppBar(
            leading: const FlixieBackButton(),
            titleSpacing: 0,
            title: const Text('Communities',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            actions: [
              if (_community?['private'] == true &&
                  const ['OWNER', 'ADMIN'].contains(_community?['role']))
                IconButton(
                    tooltip: 'Manage community',
                    icon: const Icon(Icons.settings_outlined),
                    onPressed: () => showPrivateCommunityManagement(
                        context, widget.communityId, _community!['role'])),
              if (_community != null)
                (_community!['joined'] == true
                    ? Tooltip(
                        message: 'Joined · Leave community',
                        child: MediaQuery.textScalerOf(context).scale(14) >
                                    19 ||
                                _community!['private'] == true
                            ? IconButton(
                                onPressed: _busy ? null : _join,
                                icon: const Icon(Icons.how_to_reg_outlined))
                            : TextButton.icon(
                                style: TextButton.styleFrom(
                                    foregroundColor: context.colors.secondary),
                                onPressed: _busy ? null : _join,
                                icon: const Icon(Icons.check, size: 18),
                                label: const Text('Joined',
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700))))
                    : TextButton(
                        onPressed: _busy ? null : _join,
                        child: const Text('Join')))
            ],
          ),
          backgroundColor: context.colors.background,
          body: SafeArea(
              top: false,
              child: _community == null
                  ? (_error != null
                      ? CommunityRetry(message: _error!, onRetry: _load)
                      : const Center(child: CircularProgressIndicator()))
                  : NestedScrollView(
                      headerSliverBuilder: (context, innerBoxIsScrolled) => [
                            SliverToBoxAdapter(
                                child: CommunityIdentityHeader(
                                    id: widget.communityId,
                                    name: _community!['name'],
                                    condensed: _community!['private'] != true)),
                            if (_community!['private'] == true)
                              SliverToBoxAdapter(
                                  child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                          20, 0, 20, 16),
                                      child: Text(
                                          'Invite-only · ${_community!['description'] ?? ''}'))),
                          ],
                      body: Column(children: [
                        TabBar(
                            labelColor: context.colors.primaryText,
                            indicatorColor: context.colors.primaryText,
                            dividerColor:
                                context.colors.medium.withValues(alpha: 0.3),
                            dividerHeight: 0.5,
                            isScrollable: true,
                            tabAlignment: TabAlignment.start,
                            labelPadding: EdgeInsets.symmetric(
                                horizontal:
                                    MediaQuery.sizeOf(context).width < 360
                                        ? 10
                                        : 16),
                            tabs: const [
                              Tab(text: 'Discuss'),
                              Tab(text: 'Discover'),
                              Tab(text: 'Reviews'),
                              Tab(text: 'People')
                            ]),
                        Expanded(
                            child: TabBarView(children: [
                          SpaceCollection(
                              key: ValueKey('discuss:$_revision'),
                              communityId: widget.communityId,
                              service: widget.service,
                              section: 'discussions',
                              joined: _community!['joined'] == true,
                              canCreatePoll:
                                  _community!['canCreatePoll'] == true),
                          SpaceCollection(
                              key: ValueKey('discover:$_revision'),
                              communityId: widget.communityId,
                              service: widget.service,
                              section: 'discover',
                              communityName: _community!['name'],
                              joined: _community!['joined'] == true,
                              canCreatePoll:
                                  _community!['canCreatePoll'] == true),
                          GenreCommunityFeedScreen(
                              key: ValueKey('reviews:$_revision'),
                              genreId: widget.communityId,
                              embedded: true),
                          SpaceCollection(
                              key: ValueKey('people:$_revision'),
                              communityId: widget.communityId,
                              service: widget.service,
                              section: 'people',
                              joined: _community!['joined'] == true,
                              canCreatePoll:
                                  _community!['canCreatePoll'] == true),
                        ])),
                      ])))));
}

class CommunityRetry extends StatelessWidget {
  const CommunityRetry(
      {super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
      child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(message, textAlign: TextAlign.center),
            TextButton(onPressed: onRetry, child: const Text('Try again'))
          ])));
}

class SpaceCollection extends StatefulWidget {
  const SpaceCollection(
      {super.key,
      required this.communityId,
      required this.service,
      required this.section,
      this.communityName,
      required this.joined,
      this.canCreatePoll = false});
  final int communityId;
  final CommunitySpaceService service;
  final String section;
  final String? communityName;
  final bool joined;
  final bool canCreatePoll;
  @override
  State<SpaceCollection> createState() => _SpaceCollectionState();
}

class _SpaceCollectionState extends State<SpaceCollection>
    with WidgetsBindingObserver {
  final List<Map<String, dynamic>> _items = [];
  bool _loading = true, _more = false, _failedMore = false;
  String? _error;
  dynamic _next;
  int _generation = 0;
  String _discoverFilter = 'all';
  bool _pollsOnly = false;
  String get _nextField => widget.section == 'discover'
      ? 'nextOffset'
      : widget.section == 'people'
          ? 'nextAfter'
          : 'nextCursor';
  String get _queryField => widget.section == 'discover'
      ? 'offset'
      : widget.section == 'people'
          ? 'after'
          : 'cursor';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SafetyService.changes.addListener(_safetyChanged);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SafetyService.changes.removeListener(_safetyChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.section == 'discover') {
      _load();
    }
  }

  void _safetyChanged() {
    setState(() => _items.clear());
    _load();
  }

  Future<void> _load({bool more = false}) async {
    if (more && (_more || _loading || _next == null)) return;
    final revision = more ? _generation : ++_generation;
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
      final page =
          await widget.service.get(widget.communityId, '/${widget.section}', {
        if (more) _queryField: _next.toString(),
        if (widget.section == 'discussions') ...{
          'pollPreview': 'true',
          'pollPosters': 'true',
        },
        if (widget.section == 'people') 'reviewPreview': 'true',
        if (_pollsOnly) 'filter': 'polls',
        if (widget.section == 'discover') 'filter': _discoverFilter,
      });
      if (!mounted || revision != _generation) return;
      setState(() {
        if (!more) _items.clear();
        final keys = _items.map((e) => '${e['kind']}:${e['id']}').toSet();
        _items.addAll((page['items'] as List)
            .map((e) => Map<String, dynamic>.from(e))
            // Servers predating the filter still return mixed cursor pages.
            .where((e) => !_pollsOnly || e['poll'] != null)
            .where((e) => keys.add('${e['kind']}:${e['id']}')));
        _next = page[_nextField];
      });
    } catch (_) {
      if (mounted && revision == _generation) {
        setState(() {
          _failedMore = more;
          _error = 'Couldn’t load ${widget.section}. Try again.';
        });
      }
    } finally {
      if (mounted && revision == _generation) {
        setState(() {
          _loading = false;
          _more = false;
        });
      }
    }
  }

  void _setPollsOnly(bool value) {
    if (value != _pollsOnly) {
      setState(() {
        _pollsOnly = value;
        _items.clear();
        _next = null;
      });
    }
    _load();
  }

  Future<void> _chooseFeed() async {
    final polls = await showFlixiePromptSheet<bool>(
        context: context,
        builder: (context) =>
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Show discussions',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              for (final value in [false, true])
                ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                        value ? Icons.poll_outlined : Icons.forum_outlined),
                    title: Text(value ? 'Polls' : 'Latest'),
                    selected: value == _pollsOnly,
                    selectedColor: context.colors.primaryText,
                    trailing:
                        value == _pollsOnly ? const Icon(Icons.check) : null,
                    onTap: () => Navigator.of(context).pop(value)),
            ]));
    if (!mounted || polls == null || polls == _pollsOnly) return;
    _setPollsOnly(polls);
  }

  Future<void> _compose() async {
    final created = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => CommunityDiscussionComposer(
            communityId: widget.communityId, service: widget.service)));
    if (created == true && mounted) _setPollsOnly(false);
  }

  Future<void> _poll() async {
    final created = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => CommunityPollComposer(
            communityId: widget.communityId, service: widget.service)));
    if (created == true && mounted) _load();
  }

  Future<void> _open(Map<String, dynamic> row) async {
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => CommunityDiscussionScreen(
            communityId: widget.communityId,
            discussionId: row['id'],
            service: widget.service,
            joined: widget.joined)));
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final discussions = widget.section == 'discussions';
    final header = <Widget>[
      if (discussions) ...[
        Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              TextButton(
                  style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      foregroundColor: context.colors.primaryText),
                  onPressed: _chooseFeed,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Flexible(
                        child: Text(_pollsOnly ? 'Polls' : 'Latest',
                            style: const TextStyle(fontSize: 14))),
                    const Icon(Icons.expand_more, size: 18)
                  ])),
              if (widget.joined)
                FilledButton.icon(
                    style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12)),
                    onPressed: _compose,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Start a discussion',
                        style: TextStyle(fontSize: 15)))
              else
                const FilledButton(
                    onPressed: null, child: Text('Join to start or reply')),
              if (widget.canCreatePoll)
                OutlinedButton.icon(
                    onPressed: widget.joined ? _poll : null,
                    icon: const Icon(Icons.poll_outlined, size: 18),
                    label: const Text('Create a poll')),
            ]),
        const SizedBox(height: 18),
      ] else if (widget.section == 'discover') ...[
        CommunityMediaControls(
            filter: _discoverFilter,
            scope: 'Popular Korean drama series',
            onChanged: widget.communityId == -4
                ? null
                : (value) {
                    setState(() {
                      _discoverFilter = value;
                      _items.clear();
                      _next = null;
                    });
                    _load();
                  },
            action:
                DiscoveryRankingButton(seriesOnly: widget.communityId == -4)),
        const SizedBox(height: 8),
      ] else ...[
        const SizedBox(height: 6),
        const Text('Meet the members',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text('Open a profile to read their public reviews.',
            style: TextStyle(
                fontSize: 14, height: 1.5, color: context.colors.light)),
        const SizedBox(height: 8),
      ],
      if (_loading && _items.isEmpty)
        const Center(child: CircularProgressIndicator()),
      if (!_loading && _items.isEmpty && _error == null)
        Text(switch (widget.section) {
          'discussions' when _pollsOnly => _next == null
              ? 'No polls yet.'
              : 'No polls on this page. Load more to keep looking.',
          'discussions' =>
            'No discussions yet. Start with a question for the community.',
          'discover' =>
            'No matching titles yet. Pull to refresh as the catalogue grows.',
          _ => 'No public members to show yet.'
        }),
    ];
    final footer = <Widget>[
      if (_error != null)
        CommunityRetry(
            message: _error!, onRetry: () => _load(more: _failedMore)),
      if (_next != null && _error == null)
        TextButton(
            onPressed: _more ? null : () => _load(more: true),
            child: LoadingActionLabel(loading: _more, text: 'Load more')),
    ];
    return RefreshIndicator(
      onRefresh: () => _load(),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
              padding: EdgeInsets.fromLTRB(18, discussions ? 12 : 8, 18, 0),
              sliver: SliverList.list(children: header)),
          SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              sliver: widget.section == 'discover'
                  ? _items.isEmpty
                      ? const SliverToBoxAdapter()
                      : CommunityDiscover(
                          items: _items,
                          communityName: widget.communityName ??
                              (widget.communityId == -1
                                  ? 'Anime'
                                  : 'this community'))
                  : SliverList.builder(
                      itemCount: _items.length,
                      itemBuilder: (context, i) {
                        final row = _items[i];
                        final hasNext = i + 1 < _items.length;
                        if (discussions) {
                          return DiscussionPreview(
                              key: ValueKey(row['id']),
                              row: row,
                              joined: widget.joined,
                              onOpen: () => _open(row),
                              divider: hasNext &&
                                  row['poll'] == null &&
                                  _items[i + 1]['poll'] == null);
                        }
                        return CommunityMemberRow(
                            key: ValueKey(row['id']),
                            row: row,
                            divider: hasNext);
                      })),
          SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
              sliver: SliverList.list(children: footer)),
        ],
      ),
    );
  }
}
