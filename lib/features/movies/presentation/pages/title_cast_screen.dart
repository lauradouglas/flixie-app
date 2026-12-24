import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/analytics/detail_source.dart';
import 'package:flixie_app/core/widgets/flixie_page.dart';

import '../../data/title_cast_service.dart';
import '../../models/title_cast.dart';

class TitleCastScreen extends StatefulWidget {
  const TitleCastScreen({
    super.key,
    required this.contentId,
    required this.isShow,
    this.initialCast,
    this.service = const TitleCastService(),
  });

  final int contentId;
  final bool isShow;
  final TitleCast? initialCast;
  final TitleCastService service;

  @override
  State<TitleCastScreen> createState() => _TitleCastScreenState();
}

class _TitleCastScreenState extends State<TitleCastScreen> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  late Future<TitleCast> _cast;
  bool _sortByName = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final initial = widget.initialCast;
    if (initial != null && !initial.needsFullCast) {
      _cast = Future.value(initial);
      return;
    }
    _cast = widget.service.load(widget.contentId, isShow: widget.isShow).then(
        (cast) => initial?.title == null
            ? cast
            : TitleCast(title: initial!.title, members: cast.members));
  }

  @override
  void didUpdateWidget(covariant TitleCastScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.contentId != widget.contentId ||
        oldWidget.isShow != widget.isShow) {
      _search.clear();
      _sortByName = false;
      if (_scroll.hasClients) _scroll.jumpTo(0);
      _load();
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FlixiePageScaffold(
        backgroundColor: context.colors.background,
        appBar: FlixieTitleAppBar(
          title: const Text('Cast'),
          leading: BackButton(onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(
                  '/${widget.isShow ? 'shows' : 'movies'}/${widget.contentId}');
            }
          }),
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: FutureBuilder<TitleCast>(
                future: _cast,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                          const Text('Couldn’t load the cast.'),
                          TextButton(
                            onPressed: () => setState(_load),
                            child: const Text('Retry'),
                          ),
                        ]),
                      ),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final cast = snapshot.data!;
                  final query = _search.text.trim().toLowerCase();
                  final members = cast.members
                      .where((member) =>
                          member.name.toLowerCase().contains(query) ||
                          member.character.toLowerCase().contains(query))
                      .toList();
                  if (_sortByName) {
                    members.sort((a, b) =>
                        a.name.toLowerCase().compareTo(b.name.toLowerCase()));
                  }
                  return LayoutBuilder(builder: (context, bounds) {
                    final scale = MediaQuery.textScalerOf(context).scale(1);
                    final columns = math.max(
                        1,
                        ((bounds.maxWidth - 24) / (112 * scale.clamp(1, 2)))
                            .floor());
                    return CustomScrollView(
                      key: const PageStorageKey('title-cast'),
                      controller: _scroll,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                          sliver: SliverToBoxAdapter(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (cast.title?.isNotEmpty == true) ...[
                                    Text(cast.title!,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge),
                                    const SizedBox(height: 4),
                                  ],
                                  Text('${cast.members.length} cast members',
                                      style: TextStyle(
                                          color: context.colors.medium)),
                                  const SizedBox(height: 16),
                                  TextField(
                                    controller: _search,
                                    onChanged: (_) => setState(() {}),
                                    textInputAction: TextInputAction.search,
                                    decoration: InputDecoration(
                                      hintText: 'Search actor or character',
                                      prefixIcon:
                                          const Icon(Icons.search_rounded),
                                      suffixIcon: query.isEmpty
                                          ? null
                                          : IconButton(
                                              tooltip: 'Clear search',
                                              onPressed: () =>
                                                  setState(_search.clear),
                                              icon: const Icon(
                                                  Icons.close_rounded),
                                            ),
                                    ),
                                  ),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: PopupMenuButton<bool>(
                                      tooltip: 'Sort cast',
                                      initialValue: _sortByName,
                                      onSelected: (value) =>
                                          setState(() => _sortByName = value),
                                      itemBuilder: (_) => const [
                                        PopupMenuItem(
                                            value: false,
                                            child: Text('Billing order')),
                                        PopupMenuItem(
                                            value: true,
                                            child: Text('Actor name')),
                                      ],
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 14),
                                        child: Wrap(
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              Text(_sortByName
                                                  ? 'Actor name'
                                                  : 'Billing order'),
                                              const Icon(Icons
                                                  .keyboard_arrow_down_rounded),
                                            ]),
                                      ),
                                    ),
                                  ),
                                ]),
                          ),
                        ),
                        if (members.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                                child: Text(query.isEmpty
                                    ? 'No cast available'
                                    : 'No cast members found')),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                            sliver: SliverList.builder(
                              itemCount: (members.length / columns).ceil(),
                              itemBuilder: (context, row) => Padding(
                                padding: const EdgeInsets.only(bottom: 24),
                                child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      for (var col = 0;
                                          col < columns;
                                          col++) ...[
                                        if (col > 0) const SizedBox(width: 16),
                                        Expanded(
                                            child: row * columns + col >=
                                                    members.length
                                                ? const SizedBox.shrink()
                                                : _CastMemberTile(
                                                    member: members[
                                                        row * columns + col],
                                                    contentId: widget.contentId,
                                                    isShow: widget.isShow,
                                                  )),
                                      ],
                                    ]),
                              ),
                            ),
                          ),
                      ],
                    );
                  });
                },
              ),
            ),
          ),
        ),
      );
}

class _CastMemberTile extends StatelessWidget {
  const _CastMemberTile(
      {required this.member, required this.contentId, required this.isShow});

  final TitleCastMember member;
  final int contentId;
  final bool isShow;

  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
      color: context.colors.surfaceElevated,
      child: Icon(Icons.person_rounded, color: context.colors.medium, size: 40),
    );
    return InkWell(
      key: ValueKey('cast-person-${member.id}'),
      borderRadius: BorderRadius.circular(12),
      onTap: member.id <= 0
          ? null
          : () {
              FocusScope.of(context).unfocus();
              context.push(personDetailPath(
                member.id,
                source: DetailSource.personCredits,
                parentContentId: contentId,
                parentContentType: isShow ? 'show' : 'movie',
              ));
            },
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AspectRatio(
            aspectRatio: 2 / 3,
            child: member.imageUrl == null
                ? fallback
                : CachedNetworkImage(
                    imageUrl: member.imageUrl!,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => fallback,
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Text(member.name,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(fontWeight: FontWeight.w700)),
        if (member.character.trim().isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(member.character,
              style: TextStyle(
                  color: context.colors.medium, fontSize: 12, height: 1.4)),
        ],
      ]),
    );
  }
}
