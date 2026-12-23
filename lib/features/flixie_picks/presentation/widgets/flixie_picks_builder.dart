import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/flixie_picks_catalog.dart';
import '../../models/flixie_pick.dart';

class FlixiePicksBuilder extends StatefulWidget {
  const FlixiePicksBuilder(
      {super.key,
      required this.builder,
      this.catalog,
      this.slug,
      this.preview = false,
      this.pagination = false});
  final FlixiePicksCatalog? catalog;
  final String? slug;
  final bool preview;
  final bool pagination;
  final Widget Function(BuildContext, List<FlixiePick>) builder;
  @override
  State<FlixiePicksBuilder> createState() => _FlixiePicksBuilderState();
}

class _FlixiePicksBuilderState extends State<FlixiePicksBuilder>
    with WidgetsBindingObserver {
  late FlixiePicksCatalog _catalog;
  late Future<List<FlixiePick>> _posts;
  int _page = 1;
  DateTime? _lastSuccess;
  bool _loading = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _catalog = widget.catalog ??
        context.read<FlixiePicksCatalog?>() ??
        FlixiePicksCatalog.instance;
    _posts = _load();
  }

  int _generation = 0;
  Future<List<FlixiePick>> _load() async {
    final generation = ++_generation;
    _loading = true;
    _lastSuccess = null;
    try {
      final posts = widget.preview
          ? await _catalog.loadPreview()
          : await _catalog.load(slug: widget.slug, page: _page);
      if (generation == _generation) _lastSuccess = DateTime.now();
      return posts;
    } finally {
      if (generation == _generation) _loading = false;
    }
  }

  void _refresh({bool manual = true}) {
    if (_loading) return;
    final last = _lastSuccess;
    if (!manual &&
        last != null &&
        DateTime.now().difference(last) < FlixiePicksCatalog.freshness) {
      return;
    }
    if (manual && widget.slug == null) _catalog.invalidatePages();
    setState(() {
      _posts = _load();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh(manual: false);
  }

  @override
  void didUpdateWidget(covariant FlixiePicksBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slug != widget.slug ||
        oldWidget.catalog != widget.catalog ||
        oldWidget.preview != widget.preview) {
      _catalog = widget.catalog ??
          context.read<FlixiePicksCatalog?>() ??
          FlixiePicksCatalog.instance;
      _page = 1;
      _posts = _load();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<FlixiePick>>(
      future: _posts,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Couldn’t load Flixie Picks.'),
            TextButton(onPressed: _refresh, child: const Text('Try again'))
          ]);
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()));
        }
        final content = widget.builder(context, snapshot.data ?? const []);
        if (!widget.pagination) return content;
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              content,
              const SizedBox(height: 20),
              Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    TextButton(
                        onPressed: _page > 1
                            ? () {
                                setState(() {
                                  _page--;
                                  _posts = _load();
                                });
                              }
                            : null,
                        child: const Text('Previous')),
                    TextButton(
                        onPressed: _refresh,
                        child: const Text('Refresh picks')),
                    TextButton(
                        onPressed: _catalog.hasMore(_page)
                            ? () {
                                setState(() {
                                  _page++;
                                  _posts = _load();
                                });
                              }
                            : null,
                        child: const Text('Next'))
                  ])
            ]);
      });
}
