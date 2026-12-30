import 'package:flixie_app/features/home/presentation/widgets/home_watch_options.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/cinema_light_background.dart';
import 'package:flixie_app/core/widgets/cinema_wordmark.dart';
import 'package:flixie_app/features/discovery/presentation/pages/discovery_welcome_screen.dart';
import 'package:flixie_app/features/home/data/trending_service.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/movies/presentation/trailers/trailer_player_sheet.dart';
import 'package:flixie_app/features/watchlist/data/guest_watchlist_store.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'guest_access.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_cinema_rail.dart';
import 'widgets/guest_home_sheets.dart';
import 'widgets/guest_home_welcome.dart';
import 'package:flixie_app/features/home/presentation/widgets/compact_trending_carousel.dart';
import 'widgets/why_flixie_button.dart';

class GuestHomeScreen extends StatefulWidget {
  const GuestHomeScreen({super.key});
  @override
  State<GuestHomeScreen> createState() => _GuestHomeScreenState();
}

class _GuestHomeScreenState extends State<GuestHomeScreen> {
  final _picks = GuestWatchlistStore.instance;
  final _region =
      WidgetsBinding.instance.platformDispatcher.locale.countryCode ?? 'GB';
  late Future<List<MovieShort>> _trending = TrendingService.getTrendingMovies();
  late Future<List<MovieShort>> _cinemas = _loadCinemas();

  @override
  void initState() {
    super.initState();
    _picks.addListener(_picksChanged);
    _picks.read().then((_) => _picksChanged()).catchError((Object _) {});
  }

  void _picksChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _picks.removeListener(_picksChanged);
    super.dispose();
  }

  Future<List<MovieShort>> _loadCinemas() =>
      MovieService().getNowPlayingMovies(region: _region);

  Future<void> _refresh() async {
    setState(() {
      _trending = TrendingService.getTrendingMovies(refresh: true);
      _cinemas = _loadCinemas();
    });
    // Each section shows its own error and retry action.
    await Future.wait([_trending, _cinemas])
        .then<void>((_) {}, onError: (Object _) {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: context.colors.background,
      body: SafeArea(
          child: RefreshIndicator(
              onRefresh: _refresh,
              child: LayoutBuilder(builder: (context, box) {
                final landscape = box.maxWidth >= 640 &&
                    box.maxHeight <= 480 &&
                    MediaQuery.textScalerOf(context).scale(14) <= 18;
                final inset = box.maxWidth >= 600
                    ? 32.0
                    : box.maxWidth < 365
                        ? 16.0
                        : 20.0;
                final savedIds = _picks.homeKeys;
                final welcome = GuestHomeWelcome(
                    savedCount: savedIds.length, landscape: landscape);
                final trending = _section(
                  heading: 'Trending now',
                  future: _trending,
                  retry: () => setState(() {
                    _trending =
                        TrendingService.getTrendingMovies(refresh: true);
                  }),
                  builder: (movies) => CompactTrendingCarousel(
                      cinematic: true,
                      onTrailer: _openTrailer,
                      key: ObjectKey(_trending),
                      movies: movies.take(4).toList(growable: false),
                      savedIds: savedIds,
                      onDetails: _openTitle,
                      onSave: _saveTitle,
                      onWatch: (movie) => showHomeWatchOptions(context,
                          saved: savedIds.contains(movie.homeKey),
                          movie: movie,
                          region: _region,
                          onDetails: () => _openTitle(movie),
                          onSave: () => _saveTitle(movie))),
                );
                return SingleChildScrollView(
                    key: const PageStorageKey('guest-home-scroll'),
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                        inset, landscape ? 2 : 9, inset, 30),
                    child: Center(
                        child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 696),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  GuestHomeHeader(
                                      onSignIn: () {
                                        GuestAccess.beginGeneralSignup('home');
                                        context.push('/auth/login');
                                      },
                                      onJoin: _signup),
                                  SizedBox(height: landscape ? 0 : 21),
                                  if (landscape)
                                    Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(flex: 5, child: welcome),
                                          const SizedBox(width: 26),
                                          Expanded(flex: 7, child: trending),
                                        ])
                                  else ...[
                                    welcome,
                                    const SizedBox(height: 14),
                                    trending
                                  ],
                                  const SizedBox(height: 2),
                                  _section(
                                      heading: 'In cinemas',
                                      showRatings: true,
                                      future: _cinemas,
                                      retry: () => setState(() {
                                            _cinemas = _loadCinemas();
                                          }),
                                      builder: (movies) => HomeCinemaRail(
                                          movies: movies,
                                          onDetails: _openTitle)),
                                  const SizedBox(height: 28),
                                  GuestFilmNightInvite(onJoin: _signup),
                                ]))));
              }))));

  Widget _section({
    required String heading,
    bool showRatings = false,
    required Future<List<MovieShort>> future,
    required VoidCallback retry,
    required Widget Function(List<MovieShort>) builder,
  }) =>
      FutureBuilder(
          future: future,
          builder: (context, snapshot) {
            final movies = snapshot.data ?? const <MovieShort>[];
            return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        Semantics(
                            header: true,
                            child: Text(heading,
                                style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    height: 1.25,
                                    letterSpacing: -.45))),
                        if (movies.isNotEmpty)
                          TextButton.icon(
                              onPressed: () => showGuestCatalogue(context,
                                  showRatings: showRatings,
                                  heading: heading,
                                  movies: movies,
                                  onSave: _saveTitle,
                                  onDetails: _openTitle,
                                  onTrailer: _openTrailer),
                              style: TextButton.styleFrom(
                                  textStyle: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700),
                                  padding: EdgeInsets.zero,
                                  foregroundColor: context.colors.primaryText),
                              icon: const Icon(Icons.chevron_right, size: 17),
                              iconAlignment: IconAlignment.end,
                              label: Text('See all',
                                  semanticsLabel:
                                      'See all ${heading.toLowerCase()}')),
                      ]),
                  const SizedBox(height: 7),
                  if (movies.isNotEmpty)
                    builder(movies)
                  else if (snapshot.connectionState != ConnectionState.done)
                    const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: LinearProgressIndicator())
                  else if (snapshot.hasError)
                    TextButton(
                        onPressed: retry,
                        child: const Text('Couldn’t load films. Retry'))
                  else
                    const Padding(
                        padding: EdgeInsets.only(bottom: 20),
                        child: Text('More titles will appear here soon.')),
                ]);
          });

  void _signup() {
    if (GuestWatchlistStore.instance.homeKeys.isNotEmpty) {
      GuestAccess.clear();
      GuestAccess.action = 'guest-watchlist';
      GuestAccess.destination = '/guest-watchlist';
      GuestAccess.awaitingAccount = true;
    } else {
      GuestAccess.beginGeneralSignup('home');
    }
    context.push('/auth/signup?entry=home');
  }

  String _path(MovieShort movie) =>
      '/${movie.isShow ? 'shows' : 'movies'}/${movie.id}';
  void _openTitle(MovieShort movie) => context.push(_path(movie));

  void _saveTitle(MovieShort movie) => GuestAccess.require(context,
          path: _path(movie),
          mediaTitle: movie.name,
          mediaPoster: movie.poster,
          intent: 'watchlist', onWatchlistChanged: (added) {
        ScaffoldMessenger.of(context)
          ..removeCurrentSnackBar()
          ..showSnackBar(SnackBar(
              behavior: SnackBarBehavior.floating,
              persist: false,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              backgroundColor: const Color(0xFFF1EBFF),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              content: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('${movie.name} ${added ? 'saved' : 'removed'}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: FlixieColors.background,
                            fontWeight: FontWeight.w700)),
                    SnackBarAction(
                        textColor: FlixieColors.primaryShade,
                        label: added ? 'View list' : 'Undo',
                        onPressed: () {
                          if (!mounted) return;
                          if (added) {
                            context.push('/guest-watchlist');
                          } else if (!_picks.homeKeys.contains(movie.homeKey)) {
                            _saveTitle(movie);
                          }
                        }),
                  ])));
      });

  Future<void> _openTrailer(MovieShort movie) async {
    final source = movie.trailer?.key;
    if (source == null || source.trim().isEmpty) return;
    await showTrailerPlayerSheet(context,
        source: source, title: '${movie.name} trailer');
  }
}

class GuestWelcomeScreen extends StatelessWidget {
  const GuestWelcomeScreen({super.key, this.you = false});
  final bool you;
  @override
  Widget build(BuildContext context) =>
      you ? _account(context) : _welcome(context);

  Widget _account(BuildContext context) => Scaffold(
      backgroundColor: context.colors.background,
      body: Stack(children: [
        const Positioned.fill(child: CinemaLightBackground()),
        SafeArea(
            child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                    child: ConstrainedBox(
                        constraints:
                            BoxConstraints(minHeight: constraints.maxHeight),
                        child: Center(
                            child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 460),
                                child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        28, 38, 28, 32),
                                    child: ConstrainedBox(
                                        constraints: BoxConstraints(
                                            minHeight:
                                                (constraints.maxHeight - 70)
                                                    .clamp(0, double.infinity)),
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              const Align(
                                                  alignment:
                                                      Alignment.centerLeft,
                                                  child: FittedBox(
                                                      fit: BoxFit.scaleDown,
                                                      child: CinemaWordmark(
                                                          fontSize: 64))),
                                              const SizedBox(height: 80),
                                              Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment
                                                          .stretch,
                                                  children: [
                                                    Text('Create your account',
                                                        style: Theme.of(context)
                                                            .textTheme
                                                            .headlineLarge
                                                            ?.copyWith(
                                                                fontSize: 35,
                                                                height: 1.1,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700,
                                                                letterSpacing:
                                                                    -.8)),
                                                    const SizedBox(height: 20),
                                                    Text(
                                                        'Save a watchlist, log what you’ve watched and find people who love the same films.',
                                                        style: Theme.of(context)
                                                            .textTheme
                                                            .bodyLarge
                                                            ?.copyWith(
                                                                height: 1.55)),
                                                    const SizedBox(height: 32),
                                                    FilledButton(
                                                        onPressed: () {
                                                          GuestAccess
                                                              .beginGeneralSignup(
                                                                  'profile');
                                                          context.push(
                                                              '/auth/signup?entry=profile');
                                                        },
                                                        style: FilledButton
                                                            .styleFrom(
                                                                minimumSize:
                                                                    const Size(
                                                                        0, 55)),
                                                        child: const Text(
                                                            'Create account')),
                                                    const SizedBox(height: 12),
                                                    const WhyFlixieButton(),
                                                    const SizedBox(height: 12),
                                                    TextButton(
                                                        onPressed: () {
                                                          GuestAccess.clear();
                                                          context.push(
                                                              '/auth/login');
                                                        },
                                                        style: TextButton.styleFrom(
                                                            minimumSize:
                                                                const Size(
                                                                    0, 48),
                                                            foregroundColor:
                                                                context.colors
                                                                    .primaryText),
                                                        child: const Text(
                                                            'Already a member? Sign in')),
                                                  ]),
                                            ]))))))))),
      ]));
  Widget _welcome(BuildContext context) => const DiscoveryWelcomeScreen();
}
