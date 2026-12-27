import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import '../../data/flixie_picks_catalog.dart';
import '../../models/flixie_pick.dart';
import 'flixie_pick_card.dart';

/// Title detail mounts this when the viewing options enter the viewport.
class TitlePicksSection extends StatefulWidget {
  const TitlePicksSection.movie({super.key, required this.id}) : isShow = false;
  const TitlePicksSection.show({super.key, required this.id}) : isShow = true;
  final int id;
  final bool isShow;

  @override
  State<TitlePicksSection> createState() => _TitlePicksSectionState();
}

class _TitlePicksSectionState extends State<TitlePicksSection>
    with WidgetsBindingObserver {
  late Future<List<FlixiePick>> _links;
  FlixiePicksCatalog get _catalog =>
      context.read<FlixiePicksCatalog?>() ?? FlixiePicksCatalog.instance;

  Future<List<FlixiePick>> _loadLinks() => widget.isShow
      ? _catalog.forShow(widget.id)
      : _catalog.forMovie(widget.id);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _links = _loadLinks();
  }

  @override
  void didUpdateWidget(TitlePicksSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id || oldWidget.isShow != widget.isShow) {
      _links = _loadLinks();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {
      _links = _loadLinks();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _open(FlixiePick pick) async {
    await context.push(pick.path);
    _refresh(); // A 404 in the reader invalidates the public index.
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<FlixiePick>>(
        future: _links,
        builder: (context, snapshot) {
          final posts = snapshot.data;
          if (snapshot.connectionState != ConnectionState.done ||
              posts == null ||
              posts.isEmpty) {
            return const SizedBox.shrink();
          }
          final lead = posts.first;
          return Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Material(
                    color: context.colors.surface,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: context.colors.tabBarBorder)),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: ValueKey(
                          '${widget.isShow ? 'show' : 'movie'}-pick-${lead.slug}'),
                      onTap: () => _open(lead),
                      child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: _Lead(pick: lead)),
                    ),
                  ),
                  for (final post in posts.skip(1))
                    TextButton.icon(
                      onPressed: () => _open(post),
                      icon: const Icon(Icons.menu_book_outlined, size: 18),
                      label: Text(post.title),
                    ),
                ]),
          );
        },
      );
}

class _Lead extends StatelessWidget {
  const _Lead({required this.pick});
  final FlixiePick pick;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final label = theme.labelLarge?.copyWith(color: context.colors.primaryText);
    final copy =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Icon(Icons.menu_book_outlined,
                color: context.colors.primaryText, size: 17),
            Text('Flixie Picks', style: label),
          ]),
      const SizedBox(height: 8),
      Text(pick.title, style: theme.titleMedium),
      const SizedBox(height: 10),
      Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Find your next watch', style: label),
            Icon(Icons.arrow_forward,
                size: 17, color: context.colors.primaryText),
          ]),
    ]);
    final films = pick.coverFilms;
    if (films.length != 4) return copy;
    return LayoutBuilder(builder: (context, box) {
      final stack =
          box.maxWidth < 275 || MediaQuery.textScalerOf(context).scale(14) > 18;
      final art = ExcludeSemantics(
          child: FlixiePickPosters(films: films, columns: stack ? 4 : 2));
      if (stack) {
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320), child: art),
          const SizedBox(height: 14),
          copy,
        ]);
      }
      return Row(children: [
        Expanded(child: copy),
        const SizedBox(width: 14),
        SizedBox(width: 100, child: art)
      ]);
    });
  }
}
