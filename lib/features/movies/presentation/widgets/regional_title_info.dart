import 'package:provider/provider.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_section_header.dart';
import '../../data/regional_title_info_service.dart';
import '../../models/regional_title_info.dart';

class RegionalTitleInfo extends StatefulWidget {
  const RegionalTitleInfo(
      {super.key,
      required this.id,
      required this.region,
      this.isShow = false,
      this.compact = false,
      this.metadata = const [],
      this.metadataStyle,
      this.service});
  final int id;
  final String region;
  final bool isShow;
  final bool compact;
  final List<String> metadata;
  final TextStyle? metadataStyle;
  final RegionalTitleInfoService? service;

  @override
  State<RegionalTitleInfo> createState() => _RegionalTitleInfoState();
}

class _RegionalTitleInfoState extends State<RegionalTitleInfo> {
  late Future<RegionalTitleData> _info;
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final region = widget.region;
    final service = widget.service ??
        context.read<RegionalTitleInfoService?>() ??
        const RegionalTitleInfoService();
    _info = service
        .load(widget.id, widget.isShow, region)
        .then((json) => RegionalTitleData.fromJson(json, region));
  }

  @override
  void didUpdateWidget(covariant RegionalTitleInfo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id ||
        oldWidget.region != widget.region ||
        oldWidget.isShow != widget.isShow ||
        oldWidget.service != widget.service) {
      _load();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<RegionalTitleData>(
      future: _info,
      builder: (context, snapshot) {
        final done = snapshot.connectionState == ConnectionState.done;
        final data = done && !snapshot.hasError ? snapshot.data : null;
        if (widget.compact) {
          final hasRating = data != null && data.heroRatings.isNotEmpty;
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                    spacing: 8,
                    runSpacing: 7,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (widget.metadata.isNotEmpty)
                        Text(widget.metadata.join('  ·  '),
                            style: widget.metadataStyle),
                      if (hasRating)
                        Semantics(
                            label:
                                '${data.countryLabel} ${widget.isShow ? 'series' : 'film'} age rating ${data.heroRatings.join(' / ')}',
                            child: ExcludeSemantics(
                                child: Wrap(
                                    spacing: 7,
                                    runSpacing: 6,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                  Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (widget.metadata.isNotEmpty) ...[
                                          Text('·',
                                              style: widget.metadataStyle),
                                          const SizedBox(width: 8),
                                        ],
                                        AgeRatingBadge(
                                            label:
                                                data.heroRatings.join(' / ')),
                                      ]),
                                  Text(data.countryLabel,
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: context.colors.light))
                                ]))),
                    ]),
                if (hasRating && widget.isShow) ...[
                  const SizedBox(height: 6),
                  Text('Series rating · episodes may differ',
                      style: TextStyle(
                          fontSize: 12,
                          color: context.colors.light,
                          height: 1.4)),
                ],
              ]);
        }
        final country = widget.region == 'GB' ? 'UK' : widget.region;
        final body = Theme.of(context).textTheme.bodyMedium;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Expanded(
                child: FlixieSectionHeader(
                    title: widget.isShow
                        ? 'Age rating'
                        : 'Age rating & releases')),
            const SizedBox(width: 16),
            Text(country,
                style: TextStyle(color: context.colors.light, fontSize: 12)),
          ]),
          const SizedBox(height: 12),
          if (!done)
            Text('Loading regional information…', style: body)
          else if (snapshot.hasError) ...[
            Text('Couldn’t load regional information.', style: body),
            TextButton(
                onPressed: () => setState(_load), child: const Text('Retry')),
          ] else if (data != null) ...[
            if (data.certifications.isEmpty)
              Text('Age rating not listed for $country.', style: body)
            else
              _RatingSummary(data: data, isShow: widget.isShow),
            if (!widget.isShow && data.releases.isEmpty)
              Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text('Release dates not listed for $country.',
                      style: body)),
            if (!widget.isShow) ...[
              const SizedBox(height: 12),
              for (final release in data.releases)
                _ReleaseRow(release: release),
            ],
            const SizedBox(height: 10),
            Text(
                widget.isShow
                    ? 'Series rating from TMDB. Individual episodes may differ.'
                    : 'Release dates from TMDB. Availability varies by service and version.',
                style: body?.copyWith(color: context.colors.light)),
          ],
        ]);
      });
}

class AgeRatingBadge extends StatelessWidget {
  const AgeRatingBadge({super.key, required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
          border: Border.all(color: context.colors.primaryText),
          borderRadius: BorderRadius.circular(5)),
      child: Text(label,
          style: TextStyle(
              color: context.colors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.2)));
}

class _RatingSummary extends StatelessWidget {
  const _RatingSummary({required this.data, required this.isShow});
  final RegionalTitleData data;
  final bool isShow;
  @override
  Widget build(BuildContext context) {
    final cinema = data.ratingsFor({2, 3});
    final home = data.ratingsFor({4, 5, 6});
    final other = data.certifications
        .where((r) => !cinema.contains(r) && !home.contains(r))
        .toList();
    final groups = <(String, List<String>)>[
      if (cinema.isNotEmpty) ('Cinema', cinema),
      if (home.isNotEmpty) ('Home release', home),
      if (other.isNotEmpty) (isShow ? 'Series' : 'Age rating', other),
    ];
    return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            border: Border.all(color: context.colors.tabBarBorder),
            borderRadius: BorderRadius.circular(10)),
        child: Wrap(spacing: 20, runSpacing: 12, children: [
          for (final group in groups)
            Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(group.$1, style: Theme.of(context).textTheme.bodyMedium),
                  for (final rating in group.$2) AgeRatingBadge(label: rating)
                ]),
        ]));
  }
}

class _ReleaseRow extends StatelessWidget {
  const _ReleaseRow({required this.release});
  final RegionalRelease release;
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
          border:
              Border(bottom: BorderSide(color: context.colors.tabBarBorder))),
      child: LayoutBuilder(builder: (context, constraints) {
        final label = Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(release.label,
                  style: Theme.of(context).textTheme.bodyMedium),
              if (release.certification != null)
                AgeRatingBadge(label: release.certification!)
            ]);
        final date = Text(
            DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag())
                .format(release.date),
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.bodyMedium);
        if (constraints.maxWidth < 300 ||
            MediaQuery.textScalerOf(context).scale(1) > 1.5) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [label, const SizedBox(height: 6), date]);
        }
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: label),
          const SizedBox(width: 16),
          Expanded(child: date)
        ]);
      }));
}
