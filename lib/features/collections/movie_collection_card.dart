import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'collection_screen.dart';
import 'movie_collection.dart';

/// A compact collection preview using its first three catalogue films.
class MovieCollectionCard extends StatefulWidget {
  const MovieCollectionCard(
      {super.key, required this.collection, this.onReturn});
  final Map<String, dynamic> collection;
  final VoidCallback? onReturn;
  @override
  State<MovieCollectionCard> createState() => _MovieCollectionCardState();
}

class _MovieCollectionCardState extends State<MovieCollectionCard> {
  late Future<List<CollectionFilm>> _films = _load();
  Future<List<CollectionFilm>> _load() async {
    final id = int.tryParse('${widget.collection['id']}');
    if (id == null) return [];
    try {
      return (await MovieCollection.load(id)).films.take(3).toList();
    } catch (_) {
      return [];
    }
  }

  @override
  void didUpdateWidget(covariant MovieCollectionCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.collection['id'] != widget.collection['id']) _films = _load();
  }

  @override
  Widget build(BuildContext context) {
    final id = int.tryParse('${widget.collection['id']}');
    if (id == null) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Part of a collection',
          style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      Material(
          color: context.colors.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () async {
              await Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => CollectionScreen(collectionId: id)));
              widget.onReturn?.call();
            },
            child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(children: [
                  FutureBuilder<List<CollectionFilm>>(
                      future: _films,
                      builder: (context, snapshot) {
                        final films = snapshot.data ?? [];
                        return SizedBox(
                            width: 78,
                            height: 84,
                            child: Stack(children: [
                              for (var i = films.isEmpty ? 0 : films.length - 1;
                                  i >= 0;
                                  i--)
                                Positioned(
                                    key: ValueKey('collection-preview-$i'),
                                    left: i * 13,
                                    top: i * 3.0,
                                    child: SizedBox(
                                        width: 52,
                                        height: 78,
                                        child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(5),
                                            child: films.isNotEmpty &&
                                                    films[i]
                                                            .posterPath
                                                            ?.isNotEmpty ==
                                                        true
                                                ? Image.network(
                                                    films[i]
                                                            .posterPath!
                                                            .startsWith('http')
                                                        ? films[i].posterPath!
                                                        : 'https://image.tmdb.org/t/p/w185${films[i].posterPath}',
                                                    fit: BoxFit.contain,
                                                    excludeFromSemantics: true,
                                                    errorBuilder: (_, __,
                                                            ___) =>
                                                        _placeholder(context))
                                                : _placeholder(context)))),
                            ]));
                      }),
                  const SizedBox(width: 14),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(
                            widget.collection['name'] as String? ??
                                'Film collection',
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: context.colors.white)),
                        const SizedBox(height: 6),
                        Text('View all films · Track progress',
                            style: TextStyle(
                                fontSize: 12, color: context.colors.light)),
                      ])),
                  const SizedBox(width: 8),
                  Icon(Icons.chevron_right_rounded,
                      size: 22, color: context.colors.primaryText),
                ])),
          )),
    ]);
  }

  Widget _placeholder(BuildContext context) => ColoredBox(
      color: context.colors.surface,
      child: Icon(Icons.collections_bookmark_outlined,
          color: context.colors.primaryText));
}
