import 'package:flixie_app/core/widgets/flixie_section_header.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:flixie_app/models/movie_list.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/presentation/widgets/media_lists_section.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';

class ListsPreviewSection extends StatefulWidget {
  const ListsPreviewSection({
    super.key,
    required this.userId,
    required this.title,
    required this.emptyMessage,
    this.allowManage = false,
    this.embedded = false,
    this.publicOnly = false,
    this.hideWhenEmpty = false,
  });

  final String userId;
  final String title;
  final String emptyMessage;
  final bool allowManage;
  final bool embedded;
  final bool publicOnly;
  final bool hideWhenEmpty;

  @override
  State<ListsPreviewSection> createState() => _ListsPreviewSectionState();
}

class _ListsPreviewSectionState extends State<ListsPreviewSection> {
  late Future<List<MovieList>> _listsFuture;

  @override
  void initState() {
    super.initState();
    _listsFuture = _fetchLists();
  }

  @override
  void didUpdateWidget(covariant ListsPreviewSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) {
      _listsFuture = _fetchLists();
    }
  }

  Future<List<MovieList>> _fetchLists() async {
    final userId = widget.userId;
    final lists = await UserService.getMovieLists(userId);
    if (mounted && widget.userId == userId) {
      final auth = context.read<AuthProvider>();
      if (auth.dbUser?.id == userId) auth.updateCachedMovieLists(lists);
    }
    return lists;
  }

  Future<void> _openAndRefresh(String route) async {
    await context.push(route);
    if (!mounted) return;
    final future = _fetchLists();
    setState(() {
      _listsFuture = future;
    });
    try {
      final lists = await future;
      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      if (auth.dbUser?.id == widget.userId) auth.updateCachedMovieLists(lists);
    } catch (_) {/* Keep the last successful preview on refresh failure. */}
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isOwnProfile = auth.dbUser?.id == widget.userId;
    final cachedLists = isOwnProfile ? auth.cachedMovieLists : null;
    return FutureBuilder<List<MovieList>>(
      future: _listsFuture,
      initialData: cachedLists,
      builder: (context, snapshot) {
        final loadedLists =
            (cachedLists ?? snapshot.data ?? const <MovieList>[])
                .where((list) =>
                    isOwnProfile ||
                    list.userId == null ||
                    list.userId == widget.userId)
                .toList(growable: false);
        final lists = loadedLists
            .where((list) => list.visibleInProfile(
                  viewerId: auth.dbUser?.id,
                  publicPreview: widget.publicOnly,
                ))
            .toList(growable: false);
        lists.sort((a, b) => (b.updatedAt ?? b.createdAt ?? '')
            .compareTo(a.updatedAt ?? a.createdAt ?? ''));
        final previewLists =
            (widget.allowManage ? lists.take(2) : lists).map((list) {
          final posters = list.previewPosterUrls.map(_posterUrl).toList();
          return MediaDetailListItem(
            id: list.id,
            name: list.scope == ListScope.group && list.groupName != null
                ? '${list.name} · ${list.groupName}'
                : list.name,
            visibility: list.visibility,
            posterUrls: posters,
            itemCount: list.itemCount ??
                (list.movieCount ?? 0) + (list.showCount ?? 0),
            ownerId: list.userId,
          );
        }).toList(growable: false);

        if (widget.hideWhenEmpty &&
            snapshot.connectionState != ConnectionState.waiting &&
            lists.isEmpty) {
          return const SizedBox.shrink();
        }
        final content = snapshot.connectionState == ConnectionState.waiting &&
                snapshot.data == null
            ? MediaListsSection(
                ownLists: const [],
                friendLists: const [],
                loading: true,
                itemLabel: 'items',
                title: widget.title,
                onEdit: () {},
                onOpenList: (_) {},
              )
            : lists.isEmpty
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      OverflowBar(
                        alignment: MainAxisAlignment.spaceBetween,
                        overflowAlignment: OverflowBarAlignment.start,
                        spacing: 12,
                        overflowSpacing: 8,
                        children: [
                          FlixieSectionHeader(title: widget.title),
                          if (widget.allowManage && !widget.publicOnly)
                            FilledButton.tonalIcon(
                                onPressed: () =>
                                    _openAndRefresh('/movie-lists?create=true'),
                                style: FilledButton.styleFrom(
                                    backgroundColor: context.colors.primaryText
                                        .withValues(alpha: .12),
                                    foregroundColor: context.colors.primaryText,
                                    minimumSize: const Size(48, 44),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 10),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(12)),
                                    textStyle: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(fontSize: 14)),
                                icon: const Icon(Icons.add, size: 18),
                                label: const Text('Create a list')),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.emptyMessage,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: context.colors.light),
                      ),
                    ],
                  )
                : MediaListsSection(
                    ownLists: previewLists,
                    friendLists: const [],
                    loading: false,
                    itemLabel: 'items',
                    title: widget.title,
                    ownSummary:
                        '${lists.length} ${lists.length == 1 ? 'list' : 'lists'}',
                    editLabel: 'Manage',
                    showOwnItemCount: true,
                    showEdit: false,
                    onEdit: () => _openAndRefresh('/movie-lists'),
                    onSeeAll: widget.allowManage
                        ? () => _openAndRefresh('/movie-lists')
                        : null,
                    onOpenList: (item) {
                      final list =
                          lists.firstWhere((list) => list.id == item.id);
                      _openAndRefresh(
                        '/movie-lists/${list.id}?name=${Uri.encodeComponent(list.name)}&owner=${Uri.encodeComponent(list.userId ?? widget.userId)}&isOwner=${list.isOwner}&canEdit=${list.canEdit}',
                      );
                    },
                  );

        if (widget.embedded) {
          return content;
        }

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
          decoration: BoxDecoration(
            color: context.colors.tabBarBackgroundFocused,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.colors.tabBarBorder),
          ),
          child: content,
        );
      },
    );
  }
}

String _posterUrl(String path) {
  if (path.startsWith('http://') || path.startsWith('https://')) return path;
  return 'https://image.tmdb.org/t/p/w342$path';
}
