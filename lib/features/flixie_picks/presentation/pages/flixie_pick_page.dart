import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flixie_app/features/pip/models/pip_collection.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import '../../data/flixie_picks_catalog.dart';
import '../../models/pick_reader_details.dart';
import '../widgets/pick_watch_memory_view.dart';
import '../widgets/pick_log_watch_button.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import '../../models/flixie_pick.dart';
import '../widgets/flixie_pick_card.dart';
import '../widgets/pick_matches.dart';
import '../widgets/pick_reader_poll.dart';
import '../widgets/flixie_picks_builder.dart';
import '../widgets/flixie_pick_film_actions.dart';

// User-requested editorial exception to the shared 14px paragraph default.
TextStyle? _readingStyle(BuildContext context) => Theme.of(context)
    .textTheme
    .bodyMedium
    ?.copyWith(fontSize: 13, height: 1.6, color: context.colors.light);

class FlixiePickPage extends StatefulWidget {
  const FlixiePickPage({super.key, required this.slug});
  final String slug;
  @override
  State<FlixiePickPage> createState() => _FlixiePickPageState();
}

class _FlixiePickPageState extends State<FlixiePickPage> {
  int _revision = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: context.colors.background,
      appBar: AppBar(
          title: const Text('Flixie Picks'),
          actions: [
            IconButton(
                tooltip: 'Refresh post',
                icon: const Icon(Icons.refresh),
                onPressed: () => setState(() => _revision++))
          ],
          leading: BackButton(
              onPressed: () =>
                  context.canPop() ? context.pop() : context.go('/picks'))),
      body: FlixiePicksBuilder(
          key: ValueKey('${widget.slug}:$_revision'),
          slug: widget.slug,
          builder: (context, posts) {
            FlixiePick? pick;
            for (final item in posts) {
              if (item.slug == widget.slug) pick = item;
            }
            if (pick == null) {
              return Center(
                  child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text('This pick couldn’t be found.',
                            style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 12),
                        TextButton(
                            onPressed: () => context.go('/picks'),
                            child: const Text('See all Flixie Picks')),
                      ])));
            }
            return _PickArticle(key: ValueKey(pick.slug), pick: pick);
          }));
}

class _PickArticle extends StatefulWidget {
  const _PickArticle({super.key, required this.pick});
  final FlixiePick pick;
  @override
  State<_PickArticle> createState() => _PickArticleState();
}

class _PickArticleState extends State<_PickArticle> {
  final _pollKey = GlobalKey();
  final _sections = <String, GlobalKey>{};

  PickReaderDetails _details = const PickReaderDetails();
  (String?, int)? _readerKey;
  bool _detailsFailed = false;
  int _request = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.watch<AuthProvider?>();
    final owner = auth?.dbUser?.id;
    final key = (owner, owner == null ? 0 : auth!.activityVersion);
    if (_readerKey == key) return;
    final ownerChanged = _readerKey?.$1 != key.$1;
    _readerKey = key;
    if (ownerChanged) _details = const PickReaderDetails();
    _detailsFailed = false;
    if (key.$1 == null) {
      _request++;
      return;
    }
    if (ownerChanged) unawaited(auth!.ensureLibraryLoaded());
    unawaited(_readDetails());
  }

  Future<void> _readDetails() async {
    final request = ++_request;
    final catalog =
        context.read<FlixiePicksCatalog?>() ?? FlixiePicksCatalog.instance;
    try {
      final details = await catalog.loadReaderDetails(widget.pick.slug);
      if (mounted && request == _request) {
        setState(() {
          _details = details;
          _detailsFailed = false;
        });
      }
    } catch (_) {
      if (mounted && request == _request) setState(() => _detailsFailed = true);
    }
  }

  Future<void> _jumpToFilm() async {
    final selected = await showModalBottomSheet<String>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        builder: (sheetContext) => SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * .7,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
                      child: Row(children: [
                        Expanded(
                            child: Text('Jump to a title',
                                style: Theme.of(sheetContext)
                                    .textTheme
                                    .titleLarge)),
                        IconButton(
                            onPressed: () => Navigator.pop(sheetContext),
                            tooltip: 'Close',
                            icon: const Icon(Icons.close)),
                      ])),
                  Expanded(
                      child: ListView.separated(
                          key: const ValueKey('picks-film-choices'),
                          padding: const EdgeInsets.fromLTRB(8, 0, 8, 20),
                          itemCount: widget.pick.films.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (_, index) {
                            final film = widget.pick.films[index];
                            return ListTile(
                                title: Text(film.title),
                                subtitle: film.year == null
                                    ? null
                                    : Text('${film.year}'),
                                onTap: () =>
                                    Navigator.pop(sheetContext, film.id));
                          })),
                ])));
    if (!mounted || selected == null) return;
    await _scrollTo(_sections[selected]);
  }

  Future<void> _scrollTo(GlobalKey? key) async {
    final target = key?.currentContext;
    if (target != null && target.mounted) {
      await Scrollable.ensureVisible(target,
          alignment: .02,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 220));
    }
  }

  @override
  Widget build(BuildContext context) {
    final pick = widget.pick, theme = Theme.of(context);
    _sections.removeWhere((id, _) => !pick.films.any((film) => film.id == id));
    for (final film in pick.films) {
      _sections.putIfAbsent(film.id, () => GlobalKey());
    }
    return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: Center(
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _ReadingColumn(children: [
                        Text(pick.title,
                            style: theme.textTheme.displaySmall?.copyWith(
                                fontSize: 22, color: context.colors.lightTint)),
                        const SizedBox(height: 18),
                        Text(pick.deck, style: _readingStyle(context)),
                        const SizedBox(height: 16),
                        Text('By ${pick.byline}',
                            style: theme.textTheme.labelMedium),
                        const SizedBox(height: 8),
                        FlixiePickMetadata(pick: pick),
                      ]),
                      const SizedBox(height: 24),
                      if (PickMatches.supports(pick))
                        PickMatches(
                            pick: pick,
                            onMatch: (id) => _scrollTo(_sections[id]))
                      else
                        LayoutBuilder(
                            builder: (context, box) => FlixiePickPosters(
                                films: pick.films,
                                onFilmSelected: (film) => context.push(
                                    film.detailPath,
                                    extra: {'title': film.title}),
                                columns: box.maxWidth >= 640 ? 8 : 4)),
                      const SizedBox(height: 24),
                      _ReadingColumn(children: [
                        for (final paragraph in pick.intro)
                          Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: Text(paragraph,
                                  style: _readingStyle(context))),
                        if (pick.challenge case final challenge?) ...[
                          _ChallengeInvitation(challenge: challenge),
                          const SizedBox(height: 12),
                        ],
                        if (pick.films.isNotEmpty && pick.challenge != null)
                          TextButton.icon(
                            key: const ValueKey('picks-choose-titles'),
                            onPressed: () =>
                                context.push('${pick.path}/choose'),
                            icon: const Icon(Icons.playlist_add),
                            label: const Text('Choose titles from this post'),
                          ),
                        if (pick.films.isNotEmpty &&
                            pick.challenge == null) ...[
                          Text('Keep the films that catch your eye',
                              style: theme.textTheme.titleLarge),
                          const SizedBox(height: 8),
                          const Text(
                              'Choose titles for your Watchlist, or log films you’ve watched. Create an account or sign in when you’re ready to save.'),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                              key: const ValueKey('picks-choose-titles'),
                              onPressed: () =>
                                  context.push('${pick.path}/choose'),
                              icon: const Icon(Icons.playlist_add),
                              label:
                                  const Text('Choose titles from this post')),
                          const SizedBox(height: 16),
                        ],
                        if (pick.films.isNotEmpty)
                          Align(
                              alignment: Alignment.centerLeft,
                              child: OutlinedButton.icon(
                                  key: const ValueKey('picks-jump-to-film'),
                                  onPressed: _jumpToFilm,
                                  icon: const Icon(Icons.format_list_bulleted,
                                      size: 20),
                                  label: const Text('Jump to a title'))),
                        if (pick.poll != null)
                          Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                  onPressed: () => _scrollTo(_pollKey),
                                  icon: const Icon(Icons.poll_outlined),
                                  label: const Text('Jump to reader poll'))),
                        if (_detailsFailed)
                          TextButton(
                              onPressed: _readDetails,
                              child: const Text(
                                  'Retry loading your ratings and diary')),
                        const SizedBox(height: 28),
                        for (var i = 0; i < pick.films.length; i++) ...[
                          if (i > 0)
                            const Padding(
                                padding: EdgeInsets.symmetric(vertical: 24),
                                child: Divider(height: 1)),
                          _PickFilmSection(
                              key: _sections[pick.films[i].id],
                              film: pick.films[i],
                              details: _details,
                              cueLabel: pick.noticeLabel),
                        ],
                        const SizedBox(height: 36),
                        if (pick.poll != null) ...[
                          KeyedSubtree(
                              key: _pollKey,
                              child: PickReaderPoll(
                                  pick: pick,
                                  ownerId: _readerKey?.$1,
                                  onMatch: (id) => _scrollTo(_sections[id]))),
                          const SizedBox(height: 28),
                        ],
                        if (pick.challenge case final challenge?) ...[
                          OutlinedButton.icon(
                            icon: const Icon(Icons.emoji_events_outlined),
                            label: const Text('View watch challenge'),
                            onPressed: () =>
                                context.push('/flixie-lists/${challenge.id}'),
                          ),
                          const SizedBox(height: 24),
                        ],
                        Text(pick.closingTitle,
                            style: theme.textTheme.headlineSmall),
                        const SizedBox(height: 16),
                        Text(pick.closing, style: _readingStyle(context)),
                        const SizedBox(height: 16),
                        Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton(
                                onPressed: () => context.go('/picks'),
                                child: const Text('All Flixie Picks'))),
                        const SizedBox(height: 12),
                        ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            title: const Text('Title details & artwork'),
                            children: [
                              const Text(
                                  'Film and TV details come from Flixie’s catalogue. Reference links and editorial observations are supplied by Flixie.'),
                              const SizedBox(height: 12),
                              for (final film in pick.films.where(
                                  (film) => film.source.scheme == 'https'))
                                Align(
                                    alignment: Alignment.centerLeft,
                                    child: TextButton(
                                        onPressed: () =>
                                            _openSource(film.source),
                                        child: Text(film.title))),
                              for (final film in pick.films
                                  .where((film) => film.yearNote != null)) ...[
                                Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12),
                                    child: Text(film.yearNote!)),
                                if (film.yearSource != null)
                                  TextButton(
                                      onPressed: () =>
                                          _openSource(film.yearSource!),
                                      child: const Text(
                                          'Production-year reference')),
                              ],
                              const Text(
                                  'Posters are the original promotional artwork used in the Flixie rewatch carousel.'),
                            ]),
                      ]),
                    ]))));
  }

  Future<void> _openSource(Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {/* Keep the reader in the article on launch failure. */}
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Couldn’t open that reference. Please try again.')));
    }
  }
}

/// Keep the reading measure comfortable without narrowing the poster ribbon.
class _ChallengeInvitation extends StatelessWidget {
  const _ChallengeInvitation({required this.challenge});
  final PickChallenge challenge;

  @override
  Widget build(BuildContext context) {
    final key = challenge.pipKey;
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            if (key != null && PipCollection.supportedSeasonal(key)) ...[
              Image.asset(PipCollection.asset(key),
                  width: 64, height: 64, excludeFromSemantics: true),
              const SizedBox(width: 12),
            ],
            Expanded(
                child: Text('Watch challenge',
                    style: Theme.of(context).textTheme.titleLarge)),
          ]),
          const SizedBox(height: 8),
          Text(challenge.description,
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => context.push('/flixie-lists/${challenge.id}'),
            child: const Text('View challenge'),
          ),
        ]),
      ),
    );
  }
}

class _ReadingColumn extends StatelessWidget {
  const _ReadingColumn({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
          constraints: BoxConstraints(
              maxWidth: 460 * MediaQuery.textScalerOf(context).scale(13) / 13),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children)));
}

class _PickFilmSection extends StatelessWidget {
  const _PickFilmSection(
      {super.key,
      required this.film,
      required this.details,
      required this.cueLabel});
  final FlixiePickFilm film;
  final PickReaderDetails details;
  final String cueLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Semantics(
          button: true,
          label: 'View ${film.title}',
          child: InkWell(
              onTap: () =>
                  context.push(film.detailPath, extra: {'title': film.title}),
              borderRadius: BorderRadius.circular(8),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                SizedBox(width: 80, child: FlixiePickPoster(film: film)),
                const SizedBox(width: 18),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(film.title, style: theme.textTheme.titleLarge),
                      const SizedBox(height: 6),
                      Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (film.year != null)
                              Text('${film.year}',
                                  style: theme.textTheme.labelMedium),
                            if (film.founderRating != null)
                              Text.rich(
                                  TextSpan(children: [
                                    WidgetSpan(
                                        alignment: PlaceholderAlignment.middle,
                                        child: Icon(Icons.star_rounded,
                                            size: 15,
                                            color: context.colors.warning)),
                                    TextSpan(
                                        text:
                                            ' Flixie Founder  ${film.founderRating}/10')
                                  ]),
                                  style: theme.textTheme.labelMedium),
                          ]),
                    ])),
              ]))),
      const SizedBox(height: 18),
      for (final paragraph in film.paragraphs)
        Text(paragraph, style: _readingStyle(context)),
      const SizedBox(height: 16),
      if (film.cue.isNotEmpty)
        Text.rich(
            TextSpan(children: [
              TextSpan(
                  text: '$cueLabel: ',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              TextSpan(text: film.cue),
            ]),
            style: _readingStyle(context)
                ?.copyWith(color: context.colors.primaryText)),
      const SizedBox(height: 10),
      FlixiePickFilmActions(film: film, rating: details.ratings[film.mediaKey]),
      if (details.watches[film.mediaKey] case final watch?)
        PickWatchMemoryView(watch: watch),
      Wrap(spacing: 8, children: [
        if (!film.isShow && context.read<AuthProvider?>()?.dbUser != null)
          PickLogWatchButton(
              film: film, rating: details.ratings[film.mediaKey]),
        TextButton.icon(
            key: ValueKey('picks-view-film-${film.id}'),
            onPressed: () =>
                context.push(film.detailPath, extra: {'title': film.title}),
            icon: const Icon(Icons.arrow_forward, size: 18),
            label: Text('View ${film.title}')),
      ]),
    ]);
  }
}
