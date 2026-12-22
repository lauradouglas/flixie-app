import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/guest/data/guest_diary_store.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import '../../data/flixie_picks_catalog.dart';
import '../../models/flixie_pick.dart';
import '../controllers/pick_collection_controller.dart';
import '../widgets/flixie_pick_card.dart';
import '../widgets/flixie_picks_builder.dart';

class PickCollectionPage extends StatelessWidget {
  const PickCollectionPage({super.key, required this.slug});
  final String slug;
  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: context.colors.background,
      appBar: AppBar(
          title: const Text('Choose titles'),
          leading: BackButton(onPressed: () => context.go('/picks/$slug'))),
      body: Center(
          child: FlixiePicksBuilder(
              slug: slug,
              builder: (context, posts) {
                final pick = posts.where((p) => p.slug == slug).firstOrNull;
                if (pick == null) {
                  return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('This post is no longer available.'));
                }
                return PickCollectionView(
                    key: ValueKey(slug), pick: pick, embedded: true);
              })));
}

/// The same selection remains visible before and after auth. Saving is explicit.
class PickCollectionView extends StatefulWidget {
  const PickCollectionView(
      {super.key, required this.pick, this.controller, this.embedded = false});
  final FlixiePick pick;
  final bool embedded;
  final PickCollectionController? controller;
  @override
  State<PickCollectionView> createState() => _PickCollectionViewState();
}

class _PickCollectionViewState extends State<PickCollectionView> {
  late final controller =
      widget.controller ?? PickCollectionController(widget.pick);
  String? _actor;
  bool _started = false, _saving = false;
  String? _error;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final actor = context.watch<AuthProvider>().dbUser?.id;
    if (!_started || _actor != actor) {
      _started = true;
      _actor = actor;
      _error = null;
      unawaited(controller.load(actor));
    }
  }

  bool _active(String owner) =>
      mounted && context.read<AuthProvider>().dbUser?.id == owner;
  @override
  void dispose() {
    if (widget.controller == null) controller.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (_saving || controller.busy) return;
    final auth = context.read<AuthProvider>(), owner = auth.dbUser?.id;
    if (owner == null) {
      setState(() => _saving = true);
      try {
        if (!await controller.beginSignup() || !mounted) return;
        // Keep earlier drafts, but the latest explicit task owns signup.
        await GuestDiaryStore.instance.pausePending();
        if (!mounted) return;
        await GuestAccess.require(context,
            path: '${widget.pick.path}/choose',
            intent: 'article-selection',
            mediaTitle: widget.pick.title,
            title: 'Keep your choices',
            message:
                'Create an account or sign in, then review and save your selected titles. Nothing is added until you confirm.');
        if (GuestAccess.action != 'article-selection') await controller.pause();
      } catch (_) {
        if (mounted) {
          setState(() => _error =
              'Couldn’t open signup. Your choices are still here. Please try again.');
        }
      } finally {
        if (mounted) setState(() => _saving = false);
      }
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final catalog =
          context.read<FlixiePicksCatalog?>() ?? FlixiePicksCatalog.instance;
      if (!await auth.ensureLibraryLoaded()) {
        throw StateError('Library unavailable');
      }
      if (!_active(owner)) return;
      final details = await catalog.loadReaderDetails(widget.pick.slug);
      if (!_active(owner)) return;
      final user = auth.dbUser!;
      final saved = <String>{
        for (final item in user.movieWatchlist ?? []) 'movie:${item.movieId}',
        for (final item in user.showWatchlist ?? [])
          if (item is Map && item['showId'] != null) 'show:${item['showId']}',
      };
      await controller.save(
          actor: owner,
          active: () => _active(owner),
          watchlist: saved,
          watched: details.watches.keys.toSet());
      if (!_active(owner)) return;
      await auth.refreshLibrary().catchError((Object _) => false);
      if (auth.dbUser?.id == owner) auth.markChanged(ActivityArea.watchlist);
    } catch (_) {
      if (_active(owner)) {
        setState(() => _error =
            'Couldn’t check your library. Please try again. Your choices are still here.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _leave() async {
    if (_saving || controller.busy) return;
    await controller.pause();
    if (!mounted || controller.error != null) return;
    GuestAccess.clear();
    context.go(context.read<AuthProvider>().dbUser?.completedSetup == false
        ? '/'
        : widget.pick.path);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final auth = context.watch<AuthProvider>();
        final current = controller.owner == auth.dbUser?.id;
        final busy = _saving || controller.busy;
        final body = !controller.ready || !current
            ? Center(
                child: controller.error == null
                    ? const CircularProgressIndicator()
                    : TextButton(
                        onPressed: () => controller.load(auth.dbUser?.id),
                        child: const Text('Retry opening your choices')))
            : Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                        children: [
                          Text(widget.pick.title,
                              style: Theme.of(context).textTheme.headlineSmall),
                          const SizedBox(height: 12),
                          const Text(
                              'Save titles for later, or log films you’ve already watched. Ratings are optional; watch dates will be left unknown.'),
                          if (auth.dbUser != null)
                            Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Text(
                                    'Saving to @${auth.dbUser!.username}. Existing diary entries and ratings will be kept.')),
                          const SizedBox(height: 12),
                          Wrap(
                              spacing: 12,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                    '${controller.selected} of ${controller.films.length} selected'),
                                TextButton(
                                    onPressed: busy || controller.complete
                                        ? null
                                        : controller.selectAll,
                                    child: const Text('Select all')),
                                TextButton(
                                    onPressed: busy || controller.complete
                                        ? null
                                        : controller.clear,
                                    child: const Text('Clear selections')),
                              ]),
                          for (var i = 0; i < controller.films.length; i++) ...[
                            if (i > 0) const Divider(height: 32),
                            _film(controller.films[i], busy),
                          ],
                          const SizedBox(height: 24),
                          if (_error ?? controller.error
                              case final String error)
                            Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Semantics(
                                    liveRegion: true,
                                    child: Text(
                                        '${controller.saved > 0 ? '${controller.saved} saved. ' : ''}$error'))),
                          if (controller.complete) ...[
                            Text(
                                '${controller.saved} ${controller.saved == 1 ? 'title is' : 'titles are'} now in your Watchlist or diary.'),
                            const SizedBox(height: 12),
                            FilledButton(
                                onPressed: busy ? null : _leave,
                                child: Text(auth.dbUser?.completedSetup == false
                                    ? 'Continue to Flixie'
                                    : 'Back to the article')),
                          ] else
                            FilledButton.icon(
                                key:
                                    const ValueKey('picks-collection-continue'),
                                onPressed: busy || controller.remaining == 0
                                    ? null
                                    : _continue,
                                icon: busy && auth.dbUser != null
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2))
                                    : const Icon(Icons.arrow_forward),
                                label: Text(busy && auth.dbUser != null
                                    ? 'Saving your choices…'
                                    : auth.dbUser == null
                                        ? 'Continue to signup'
                                        : 'Save ${controller.remaining} choices')),
                          TextButton(
                              onPressed: busy ? null : _leave,
                              child: const Text('Finish later')),
                          if (auth.dbUser == null)
                            const Text(
                                'Your choices expire after two hours on this device. You’ll review and save them after signup or sign-in.'),
                        ])));
        return widget.embedded
            ? body
            : Scaffold(
                backgroundColor: context.colors.background,
                appBar: AppBar(
                    title: const Text('Choose titles'),
                    leading: BackButton(
                        onPressed:
                            busy ? null : () => context.go(widget.pick.path))),
                body: body);
      });
  Widget _film(FlixiePickFilm film, bool busy) {
    final row = controller.row(film), locked = busy || controller.locked(film);
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 48, child: FlixiePickPoster(film: film)),
      const SizedBox(width: 14),
      Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(film.title, style: Theme.of(context).textTheme.titleMedium),
        Text(film.isShow ? 'TV show' : 'Film',
            style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 8),
        if (row.done)
          Text(row.choice == 'watched' ? 'In your diary' : 'In your Watchlist')
        else ...[
          Wrap(spacing: 8, runSpacing: 8, children: [
            FlixiePill.filter(
                label: const Text('Watchlist'),
                selected: row.choice == 'watchlist',
                onSelected: locked
                    ? null
                    : (_) => controller.choose(film, 'watchlist')),
            if (!film.isShow)
              FlixiePill.filter(
                  label: const Text('I’ve watched'),
                  selected: row.choice == 'watched',
                  onSelected: locked
                      ? null
                      : (_) => controller.choose(film, 'watched')),
          ]),
          if (row.choice == 'watched')
            Padding(
                padding: const EdgeInsets.only(top: 8),
                child: DropdownButtonFormField<int>(
                    key: ValueKey('${film.mediaKey}:${row.rating}'),
                    initialValue: row.rating ?? 0,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Rating (optional)'),
                    items: [
                      const DropdownMenuItem(
                          value: 0, child: Text('No rating')),
                      for (var n = 1; n <= 10; n++)
                        DropdownMenuItem(value: n, child: Text('$n / 10'))
                    ],
                    onChanged: locked
                        ? null
                        : (v) => controller.rate(film, v == 0 ? null : v))),
          if (film.isShow)
            const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                    'Add to Watchlist here. Track watched episodes from the show’s page.')),
          if (row.attempted)
            const Text('Save unconfirmed. Retry keeps the same details.'),
        ],
      ])),
    ]);
  }
}
