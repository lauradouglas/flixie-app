import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/movies/presentation/widgets/watch_provider_link.dart';
import 'package:flixie_app/features/movies/data/show_service.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'home_title.dart';

Future<void> showHomeTitleSheet(
        BuildContext context, String title, WidgetBuilder body) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      constraints: BoxConstraints(
          maxWidth: 540, maxHeight: MediaQuery.sizeOf(context).height * .88),
      builder: (sheet) => SafeArea(
          top: false,
          child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      Expanded(
                          child: Semantics(
                              header: true,
                              child: Text(title,
                                  style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      height: 1.3)))),
                      IconButton.filledTonal(
                          style: IconButton.styleFrom(
                              backgroundColor: context.colors.surfaceElevated,
                              foregroundColor: context.colors.textPrimary),
                          onPressed: () => Navigator.pop(sheet),
                          tooltip: 'Close',
                          icon: const Icon(Icons.close, size: 20)),
                    ]),
                    const SizedBox(height: 12),
                    body(sheet),
                  ]))),
    );

Future<void> showHomeWatchOptions(
  BuildContext context, {
  required MovieShort movie,
  required String region,
  required bool saved,
  required VoidCallback onSave,
  required VoidCallback onDetails,
}) =>
    showHomeTitleSheet(context, movie.name, (sheet) {
      final summary = movie.overview?.trim() ?? '';
      final poster = SizedBox(
          width: (MediaQuery.sizeOf(context).width * .30).clamp(72, 116),
          child: HomePoster(movie));
      final copy =
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        HomeTitleMetadata(movie),
        if (summary.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(summary, style: Theme.of(context).textTheme.bodyMedium)
        ],
      ]);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(
            button: true,
            label: 'View ${movie.name}',
            child: InkWell(
                onTap: () {
                  Navigator.pop(sheet);
                  onDetails();
                },
                child: MediaQuery.textScalerOf(context).scale(14) > 20
                    ? Column(
                        children: [poster, const SizedBox(height: 12), copy])
                    : Row(children: [
                        poster,
                        const SizedBox(width: 16),
                        Expanded(child: copy)
                      ]))),
        const SizedBox(height: 16),
        const Text('Where to watch',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        _Offers(movie: movie, region: region),
        const SizedBox(height: 16),
        HomeSaveButton(
            saved: saved,
            onSave: () {
              Navigator.pop(sheet);
              onSave();
            }),
      ]);
    });

class _Offers extends StatefulWidget {
  const _Offers({required this.movie, required this.region});
  final MovieShort movie;
  final String region;
  @override
  State<_Offers> createState() => _OffersState();
}

class _OffersState extends State<_Offers> {
  Future<List<WatchProvider>> _load() => widget.movie.isShow
      ? ShowService.getShowWatchProviders(widget.movie.id, widget.region)
      : MovieService().getMovieWatchProviders(widget.movie.id, widget.region);
  late Future<List<WatchProvider>> _offers = _load();

  @override
  Widget build(BuildContext context) => FutureBuilder(
      future: _offers,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: LinearProgressIndicator());
        }
        if (snapshot.hasError) {
          return TextButton(
              onPressed: () => setState(() {
                    _offers = _load();
                  }),
              child: const Text('Couldn’t load viewing options. Retry'));
        }
        final offers = snapshot.requireData;
        final country = widget.region == 'GB' ? 'UK' : widget.region;
        if (offers.isEmpty) {
          return Text('No viewing options listed for $country yet.');
        }
        // The regional API may return separate rows for rent and buy on the same service.
        final services = <int, List<WatchProvider>>{};
        for (final offer in offers) {
          (services[offer.id] ??= []).add(offer);
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final (i, group) in services.values.indexed) ...[
            if (i > 0) const Divider(height: 1),
            _Service(offers: group),
          ],
          Text('$country listings by JustWatch',
              style: TextStyle(color: context.colors.light, fontSize: 13)),
        ]);
      });
}

class _Service extends StatelessWidget {
  const _Service({required this.offers});
  final List<WatchProvider> offers;

  @override
  Widget build(BuildContext context) {
    final rent = offers.any((p) => p.isRental);
    final buy = offers.any((p) => p.isPurchase);
    final options = [
      if (offers.any((p) => p.isStreaming)) 'Stream',
      if (offers.any((p) => p.availabilityTypes.contains('ads'))) 'With ads',
      if (offers.any((p) => p.availabilityTypes.contains('free'))) 'Free',
      if (rent && buy) 'Rent or buy' else if (rent) 'Rent' else if (buy) 'Buy',
    ];
    final provider = offers.firstWhere((p) => p.verifiedWatchUri != null,
        orElse: () => offers.first);
    return WatchProviderLink(
        provider: provider,
        child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 13),
            child: Row(children: [
              Icon(
                  provider.verifiedWatchUri == null
                      ? Icons.live_tv_outlined
                      : Icons.open_in_new,
                  size: 20),
              const SizedBox(width: 12),
              Expanded(
                  child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 12,
                      children: [
                    Text(provider.providerName,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(options.join(' · ')),
                  ])),
            ])));
  }
}
