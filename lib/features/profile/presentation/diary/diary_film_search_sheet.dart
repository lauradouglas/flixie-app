import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flixie_app/models/movie_short.dart';
import '../../data/diary_entry_service.dart';

class DiaryFilmSearchSheet extends StatefulWidget {
  const DiaryFilmSearchSheet(
      {super.key,
      required this.service,
      this.savedFilms = const [],
      this.savedOnly = false,
      this.onSelected,
      this.onClose});
  final DiaryEntryService service;
  final List<MovieShort> savedFilms;
  final bool savedOnly;
  final ValueChanged<MovieShort>? onSelected;
  final VoidCallback? onClose;
  @override
  State<DiaryFilmSearchSheet> createState() => _DiaryFilmSearchSheetState();
}

class _DiaryFilmSearchSheetState extends State<DiaryFilmSearchSheet> {
  final input = TextEditingController();
  Timer? debounce;
  int generation = 0;
  bool loading = false, failed = false;
  List<MovieShort> results = [];
  void changed(String value) {
    debounce?.cancel();
    final request = ++generation;
    setState(() {
      results = [];
      failed = false;
      loading = !widget.savedOnly && value.trim().length >= 2;
    });
    if (loading) {
      debounce = Timer(const Duration(milliseconds: 300),
          () => search(value.trim(), request));
    }
  }

  Future<void> search(String query, int request) async {
    try {
      final found = await widget.service.search(query);
      if (mounted && request == generation) {
        setState(() {
          results = found;
          loading = false;
        });
      }
    } catch (_) {
      if (mounted && request == generation) {
        setState(() {
          failed = true;
          loading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    debounce?.cancel();
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final checkIn = widget.onSelected != null;
    final query = input.text.trim().toLowerCase();
    final visible = widget.savedOnly
        ? widget.savedFilms
            .where((film) => film.name.toLowerCase().contains(query))
            .toList()
        : query.isEmpty
            ? widget.savedFilms.take(5).toList()
            : results;
    return SizedBox(
      height: checkIn ? null : MediaQuery.sizeOf(context).height * .95,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            20, 12, 20, checkIn ? 0 : MediaQuery.viewInsetsOf(context).bottom),
        child: CustomScrollView(slivers: [
          SliverToBoxAdapter(
              child: Column(children: [
            Row(children: [
              Expanded(
                  child: Text(checkIn ? 'What did you watch?' : 'Log a film',
                      style: Theme.of(context).textTheme.titleLarge)),
              if (checkIn)
                TextButton(
                    onPressed: widget.onClose, child: const Text('Not now'))
              else
                IconButton(
                    tooltip: 'Close film search',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close))
            ]),
            const SizedBox(height: 12),
            TextField(
                controller: input,
                autofocus: !checkIn,
                onChanged: changed,
                decoration: InputDecoration(
                    labelText: widget.savedOnly
                        ? 'Search your watchlist'
                        : 'Search films',
                    prefixIcon: const Icon(Icons.search))),
            const SizedBox(height: 12),
            if (checkIn && query.isEmpty && visible.isNotEmpty)
              Align(
                  alignment: Alignment.centerLeft,
                  child: Text('From your watchlist',
                      style: Theme.of(context).textTheme.titleSmall)),
          ])),
          if (loading || failed || visible.isEmpty)
            SliverFillRemaining(
                hasScrollBody: false,
                child: loading
                    ? const Center(child: CircularProgressIndicator())
                    : failed
                        ? Center(
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                const Text('Couldn’t search films.'),
                                TextButton(
                                    onPressed: () => changed(input.text),
                                    child: const Text('Try again'))
                              ]))
                        : Center(
                            child: Text(widget.savedOnly
                                ? (query.isEmpty
                                    ? 'You have no saved films to log.'
                                    : 'No saved films match that title.')
                                : input.text.trim().length < 2
                                    ? 'Find a film to add to your diary.'
                                    : 'No films found. Try another title.')))
          else
            SliverList.builder(
                itemCount: visible.length,
                itemBuilder: (_, i) {
                  final movie = visible[i], path = movie.poster;
                  return ListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 6),
                      leading: path == null
                          ? const SizedBox(
                              width: 40, child: Icon(Icons.movie_outlined))
                          : CachedNetworkImage(
                              imageUrl: path.startsWith('https://')
                                  ? path
                                  : 'https://image.tmdb.org/t/p/w185$path',
                              width: 40,
                              height: 60,
                              fit: BoxFit.contain,
                              errorWidget: (_, __, ___) =>
                                  const Icon(Icons.movie_outlined)),
                      title: Text(movie.name),
                      subtitle: movie.releaseDate == null
                          ? null
                          : Text(movie.releaseDate!.split('-').first),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        if (widget.onSelected case final select?) {
                          select(movie);
                        } else {
                          Navigator.pop(context, movie);
                        }
                      });
                }),
        ]),
      ),
    );
  }
}
