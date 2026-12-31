import 'package:flixie_app/l10n/localization.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/utils/favourite_limits.dart';
import 'package:flixie_app/models/favorite_movie.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import '../../data/user_service.dart';
import '../../../movies/data/show_service.dart';

Future<void> showFavouriteRankingSheet(BuildContext context,
    {required bool shows, VoidCallback? onAdd}) async {
  final user = context.read<AuthProvider>().dbUser;
  if (user == null) return;
  final items = shows
      ? (user.favoriteShows ?? [])
          .whereType<Map>()
          .where((e) => e['removed'] != true)
          .map((e) => Map<String, dynamic>.from(e))
          .toList()
      : (user.favoriteMovies ?? [])
          .where((e) => e.removed != true)
          .map((e) => e.toJson())
          .toList();
  items.sort((a, b) => ((a['rank'] as num?)?.toInt() ?? 999)
      .compareTo((b['rank'] as num?)?.toInt() ?? 999));
  final saved = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      constraints:
          BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .9),
      builder: (_) => _RankingSheet(
          items: items, shows: shows, userId: user.id, onAdd: onAdd));
  if (saved == true &&
      context.mounted &&
      context.read<AuthProvider>().dbUser?.id == user.id) {
    ScaffoldMessenger.of(context).showSnackBar(FlixieToast(
      content: Text(context.l10n
          .favouriteRankingSaved((shows ? 'shows' : 'films').toString())),
      type: FlixieToastType.success,
    ));
  }
}

class _RankingSheet extends StatefulWidget {
  const _RankingSheet(
      {required this.items,
      required this.shows,
      required this.userId,
      this.onAdd});
  final VoidCallback? onAdd;
  final List<Map<String, dynamic>> items;
  final bool shows;
  final String userId;
  @override
  State<_RankingSheet> createState() => _RankingSheetState();
}

class _RankingSheetState extends State<_RankingSheet> {
  late final List<Map<String, dynamic>> originalOrder;

  @override
  void initState() {
    super.initState();
    originalOrder = List.of(widget.items);
  }

  bool saving = false;
  bool confirming = false;
  String? error;
  String? notice;
  bool get isCurrent =>
      mounted && context.read<AuthProvider>().dbUser?.id == widget.userId;

  Future<void> remove(Map<String, dynamic> item, String title) async {
    if (saving || confirming || !isCurrent) return;
    final media = item[widget.shows ? 'show' : 'movie'] as Map?;
    final rawId = item[widget.shows ? 'showId' : 'movieId'] ?? media?['id'];
    final id = int.tryParse('$rawId');
    if (id == null || id <= 0) return;
    setState(() => confirming = true);
    final confirmed = await showFlixiePromptSheet<bool>(
      context: context,
      builder: (sheet) => FlixiePromptSheetContent(
        title: const Text('Remove from favourites?'),
        content: Text(
            'Remove $title from your favourite ${widget.shows ? 'shows' : 'films'}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(sheet, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(sheet, true),
              child: const Text('Remove')),
        ],
      ),
    );
    if (!mounted) return;
    setState(() => confirming = false);
    if (confirmed != true || !isCurrent) return;
    final auth = context.read<AuthProvider>();
    setState(() {
      saving = true;
      error = null;
      notice = null;
    });
    try {
      if (widget.shows) {
        await ShowService.removeFromFavourites(widget.userId, id);
      } else {
        await UserService.removeFromFavorites(widget.userId, id);
      }
      if (!isCurrent) return;
      final user = auth.dbUser!;
      if (widget.shows) {
        auth.updateUserList(
            favoriteShows: (user.favoriteShows ?? []).where((entry) {
          if (entry is! Map) return true;
          final show = entry['show'];
          return '${entry['showId'] ?? (show is Map ? show['id'] : null)}' !=
              '$id';
        }).toList());
      } else {
        auth.updateUserList(
            favoriteMovies: (user.favoriteMovies ?? [])
                .where((entry) => entry.movieId != id)
                .toList());
      }
      auth.markChanged(ActivityArea.recommendations);
      setState(() {
        originalOrder.remove(item);
        widget.items.removeWhere((entry) => entry['id'] == item['id']);
        saving = false;
        notice = 'Removed $title from favourites.';
      });
    } catch (_) {
      if (isCurrent) {
        setState(() {
          saving = false;
          error = 'Couldn’t remove $title. Please try again.';
        });
      }
    }
  }

  void move(int from, int to) => setState(() {
        final item = widget.items.removeAt(from);
        widget.items.insert(to, item);
      });
  Future<void> save() async {
    if (saving || confirming || !isCurrent) return;
    setState(() {
      saving = true;
      error = null;
    });
    final auth = context.read<AuthProvider>();
    final user = auth.dbUser;
    if (user == null) return;
    try {
      final kind = widget.shows ? 'show' : 'movie';
      final result = await ApiClient.put(
          '/users/${user.id}/$kind/favorites/update-rankings',
          body: {
            widget.shows ? 'shows' : 'movies':
                widget.items.map((e) => {'id': e['id']}).toList()
          });
      if (!mounted || !isCurrent) return;
      if (widget.shows) {
        auth.updateUserList(favoriteShows: List<dynamic>.from(result as List));
      } else {
        auth.updateUserList(
            favoriteMovies: (result as List)
                .map(
                    (e) => FavoriteMovie.fromJson(Map<String, dynamic>.from(e)))
                .toList());
      }
      auth.markChanged(ActivityArea.recommendations);
      Navigator.pop(context, true);
    } catch (_) {
      if (isCurrent) {
        setState(() {
          saving = false;
          error = 'Couldn’t save your order. Please try again.';
        });
      }
    }
  }

  Widget _profileActions() {
    final limit = widget.shows ? maxFavouriteShows : maxFavouriteMovies;
    return Wrap(
      spacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('${widget.items.length} of $limit spots filled'),
        if (widget.items.length < limit)
          if (listEquals(originalOrder, widget.items))
            TextButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Add a favourite'),
              onPressed: saving || confirming
                  ? null
                  : () {
                      if (!isCurrent) return;
                      Navigator.pop(context);
                      widget.onAdd!();
                    },
            )
          else
            const Text('Save your ranking before adding a favourite.'),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Builder(builder: (context) {
        final current =
            context.watch<AuthProvider>().dbUser?.id == widget.userId;
        if (!current) {
          return SafeArea(
              child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('Account changed'),
                    TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Close')),
                  ])));
        }
        return PopScope(
            canPop: !saving,
            child: LayoutBuilder(builder: (context, bounds) {
              return ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: bounds.maxHeight),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
                        child: Row(children: [
                          Expanded(
                              child: Text(
                                  context.l10n.editFavourite(
                                      widget.shows ? 'shows' : 'films'),
                                  style:
                                      Theme.of(context).textTheme.titleLarge)),
                          IconButton(
                              tooltip: 'Close',
                              onPressed:
                                  saving ? null : () => Navigator.pop(context),
                              icon: const Icon(Icons.close)),
                        ])),
                    Flexible(
                        fit: FlexFit.loose,
                        child: ReorderableListView.builder(
                            header: Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(20, 0, 20, 12),
                                child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                              context.l10n
                                                  .yourFavouritesInYourOrder,
                                              style: const TextStyle(
                                                  fontSize: 14)),
                                          const SizedBox(height: 2),
                                          Text(
                                              'Drag a handle or use the arrows. Remove a title to take it out of your favourites.',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodyMedium
                                                  ?.copyWith(
                                                      color: context
                                                          .colors.primaryText)),
                                          if (widget.onAdd != null)
                                            _profileActions(),
                                        ]))),
                            shrinkWrap: true,
                            footer: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (error != null)
                                    Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: Text(error!,
                                            style: TextStyle(
                                                color: context.colors.danger))),
                                  if (notice != null)
                                    Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: Text(notice!,
                                            style: TextStyle(
                                                color: context.colors.light))),
                                ]),
                            buildDefaultDragHandles: false,
                            itemCount: widget.items.length,
                            onReorderItem: (from, to) {
                              if (!saving) move(from, to);
                            },
                            itemBuilder: (context, index) {
                              final item = widget.items[index];
                              final media =
                                  item[widget.shows ? 'show' : 'movie']
                                          as Map? ??
                                      item;
                              final title =
                                  '${media['title'] ?? media['name'] ?? 'Untitled'}';
                              final poster = (media['posterPath'] ??
                                  media['poster_path']) as String?;
                              final date =
                                  '${media['releaseDate'] ?? media['firstAirDate'] ?? media['first_air_date'] ?? ''}';
                              final year =
                                  date.length >= 4 ? date.substring(0, 4) : '';
                              Widget arrow(bool up) => IconButton(
                                  tooltip: up ? 'Move up' : 'Move down',
                                  onPressed: saving ||
                                          (up
                                              ? index == 0
                                              : index ==
                                                  widget.items.length - 1)
                                      ? null
                                      : () =>
                                          move(index, index + (up ? -1 : 1)),
                                  style: IconButton.styleFrom(
                                      minimumSize: const Size(44, 44),
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      foregroundColor: context.colors.white,
                                      side: BorderSide(
                                          color: context.colors.tabBarBorder),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(8))),
                                  icon: Icon(
                                      up ? Icons.arrow_upward : Icons.arrow_downward,
                                      size: 18));
                              return Padding(
                                key: ValueKey(item['id']),
                                padding:
                                    const EdgeInsets.fromLTRB(12, 4, 12, 4),
                                child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 6),
                                    decoration: BoxDecoration(
                                        color: context.colors.surfaceElevated
                                            .withValues(alpha: .65),
                                        borderRadius:
                                            BorderRadius.circular(12)),
                                    child:
                                        LayoutBuilder(builder: (context, box) {
                                      final narrow = box.maxWidth < 340 ||
                                          MediaQuery.textScalerOf(context)
                                                  .scale(1) >
                                              1.3;
                                      final controls = Wrap(
                                          spacing: 4,
                                          runSpacing: 4,
                                          children: [
                                            arrow(true),
                                            const SizedBox(width: 6),
                                            arrow(false),
                                            IconButton(
                                              tooltip:
                                                  'Remove $title from favourites',
                                              onPressed: saving || confirming
                                                  ? null
                                                  : () => remove(item, title),
                                              icon: Icon(
                                                  Icons
                                                      .remove_circle_outline_rounded,
                                                  color: context.colors.danger),
                                            ),
                                          ]);
                                      return Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.center,
                                          children: [
                                            SizedBox(
                                                width: 20,
                                                child: Text('${index + 1}',
                                                    style: TextStyle(
                                                        color: context
                                                            .colors.primaryText,
                                                        fontSize: 13,
                                                        fontWeight:
                                                            FontWeight.w900))),
                                            const SizedBox(width: 8),
                                            ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                                child: SizedBox(
                                                    width: 40,
                                                    height: 60,
                                                    child: poster == null ||
                                                            poster.isEmpty
                                                        ? Icon(Icons.movie_outlined,
                                                            color: context
                                                                .colors.light)
                                                        : CachedNetworkImage(
                                                            imageUrl: poster
                                                                    .startsWith(
                                                                        'http')
                                                                ? poster
                                                                : 'https://image.tmdb.org/t/p/w185$poster',
                                                            fit: BoxFit.contain,
                                                            errorWidget: (_, __,
                                                                    ___) =>
                                                                const Icon(
                                                                    Icons.movie_outlined)))),
                                            const SizedBox(width: 10),
                                            Expanded(
                                                child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                  Text(title,
                                                      style: const TextStyle(
                                                          fontSize: 14,
                                                          fontWeight:
                                                              FontWeight.w600)),
                                                  if (year.isNotEmpty)
                                                    Text(year,
                                                        style: TextStyle(
                                                            fontSize: 12,
                                                            color: context
                                                                .colors.light)),
                                                  if (narrow) controls,
                                                ])),
                                            if (!narrow) controls,
                                            ReorderableDragStartListener(
                                                index: index,
                                                enabled: !saving,
                                                child: Semantics(
                                                    label:
                                                        'Drag to reorder $title',
                                                    child: SizedBox(
                                                        width: 32,
                                                        height: 44,
                                                        child: Align(
                                                            alignment: Alignment
                                                                .centerRight,
                                                            child: Icon(
                                                                Icons
                                                                    .drag_handle,
                                                                size: 20,
                                                                color: context
                                                                    .colors
                                                                    .light))))),
                                          ]);
                                    })),
                              );
                            })),
                    SafeArea(
                        top: false,
                        child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: SizedBox(
                                width: double.infinity,
                                child: FilledButton(
                                    onPressed: saving || confirming
                                        ? null
                                        : widget.items.isEmpty
                                            ? () => Navigator.pop(context)
                                            : save,
                                    child: Text(saving
                                        ? 'Saving…'
                                        : widget.items.isEmpty
                                            ? 'Done'
                                            : 'Save ranking'))))),
                  ]));
            }));
      });
}
