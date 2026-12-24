import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'provider_tab_label.dart';
import 'watch_provider_header.dart';
import 'watch_provider_link.dart';

enum WatchProviderTab { stream, rent, buy }

/// Watch availability, including saved subscriptions and rental/purchase tabs.
class MovieWatchProvidersSection extends StatefulWidget {
  const MovieWatchProvidersSection(
      {super.key,
      this.onAddProviders,
      this.compact = false,
      required this.providers,
      required this.userProviderIds,
      required this.userProviderMatchKeys,
      required this.region,
      required this.onChangeRegion});

  final VoidCallback? onAddProviders;
  final bool compact;
  final List<WatchProvider> providers;
  final Set<int> userProviderIds;
  final Set<String> userProviderMatchKeys;
  final String region;
  final Future<void> Function() onChangeRegion;

  @override
  State<MovieWatchProvidersSection> createState() =>
      _MovieWatchProvidersSectionState();
}

class _MovieWatchProvidersSectionState
    extends State<MovieWatchProvidersSection> {
  WatchProviderTab _watchProviderTab = WatchProviderTab.stream;
  @override
  Widget build(BuildContext context) {
    final options = {
      for (final tab in WatchProviderTab.values) tab: _providersForTab(tab)
    };
    final first =
        options.keys.where((tab) => options[tab]!.isNotEmpty).firstOrNull;
    final setup =
        widget.userProviderIds.isEmpty && widget.userProviderMatchKeys.isEmpty
            ? widget.onAddProviders
            : null;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      WatchProviderHeader(
          region: widget.region,
          onChange: widget.onChangeRegion,
          compact: widget.compact),
      if (widget.compact && first != null)
        _ProviderSummary(
          tab: first,
          providers: options[first]!,
          onTap: () => _showAllProviderOptions(options, first, setup: setup),
        )
      else ...[
        if (setup != null) _setupPrompt(setup),
        _options(context, options, _watchProviderTab,
            (tab) => setState(() => _watchProviderTab = tab),
            expanded: false),
      ],
    ]);
  }

  Widget _setupPrompt(VoidCallback open) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 8),
        const Text(
            'Add your streaming services to spot your options more easily.'),
        const SizedBox(height: 8),
        OutlinedButton.icon(
            onPressed: open,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add watch providers')),
        const SizedBox(height: 12),
      ]);

  Widget _options(
      BuildContext context,
      Map<WatchProviderTab, List<WatchProvider>> options,
      WatchProviderTab selected,
      ValueChanged<WatchProviderTab> onChanged,
      {required bool expanded}) {
    final providers = options[selected]!;
    final visible = expanded ? providers : providers.take(3).toList();
    final available = options.keys.where((tab) => options[tab]!.isNotEmpty);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (available.isNotEmpty)
        Row(children: [
          for (final tab in WatchProviderTab.values)
            Expanded(
                child: _watchProviderTabButton(
                    context,
                    tab,
                    options[tab]!.length,
                    tab == selected,
                    () => onChanged(tab))),
        ]),
      for (var index = 0; index < visible.length; index++)
        _buildCompactProviderCard(context, visible[index], selected,
            showDivider: index < visible.length - 1),
      if (providers.isEmpty) _emptyOptions(context, selected, available),
      if (providers.length > visible.length)
        TextButton(
            onPressed: () => _showAllProviderOptions(options, selected),
            child: Text(
                'See all ${providers.length} ${_providerTabLabel(selected).toLowerCase()} options')),
    ]);
  }

  Widget _emptyOptions(BuildContext context, WatchProviderTab selected,
      Iterable<WatchProviderTab> alternatives) {
    final actions = alternatives
        .map((tab) => switch (tab) {
              WatchProviderTab.stream => 'stream',
              WatchProviderTab.rent => 'rent',
              WatchProviderTab.buy => 'buy',
            })
        .join(' or ');
    final title = switch (selected) {
      WatchProviderTab.stream => 'No streaming options listed',
      WatchProviderTab.rent => 'No rental options listed',
      WatchProviderTab.buy => 'No purchase options listed',
    };
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.ondemand_video_outlined,
              size: 30, color: context.colors.primaryText),
          const SizedBox(width: 14),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: context.colors.white)),
                if (alternatives.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text('You can still $actions this film.',
                      style:
                          TextStyle(fontSize: 13, color: context.colors.light)),
                ],
              ])),
        ]));
  }

  Widget _watchProviderTabButton(BuildContext context, WatchProviderTab tab,
      int count, bool selected, VoidCallback onTap) {
    return Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
            decoration: BoxDecoration(
                border: Border(
                    bottom: BorderSide(
                        color: selected
                            ? context.colors.primaryText
                            : context.colors.tabBarBorder,
                        width: selected ? 3 : 1))),
            alignment: Alignment.center,
            child: ProviderTabLabel(
                label: _providerTabLabel(tab),
                count: count,
                selected: selected),
          ),
        ));
  }

  String _providerTabLabel(WatchProviderTab tab) => switch (tab) {
        WatchProviderTab.stream => 'Stream',
        WatchProviderTab.rent => 'Rent',
        WatchProviderTab.buy => 'Buy',
      };

  List<WatchProvider> _providersForTab(WatchProviderTab tab) {
    final matching = switch (tab) {
      WatchProviderTab.stream =>
        widget.providers.where((provider) => provider.isStreaming),
      WatchProviderTab.rent =>
        widget.providers.where((provider) => provider.isRental),
      WatchProviderTab.buy =>
        widget.providers.where((provider) => provider.isPurchase),
    };
    return _sortedProviders(
      _dedupeProviders(matching),
      prioritiseSavedProviders: tab == WatchProviderTab.stream,
    );
  }

  Widget _buildCompactProviderCard(
      BuildContext context, WatchProvider provider, WatchProviderTab tab,
      {bool showDivider = false}) {
    final owned = _isUserProvider(provider) && tab == WatchProviderTab.stream;
    final label = tab == WatchProviderTab.rent
        ? 'Available to rent'
        : tab == WatchProviderTab.buy
            ? 'Available to buy'
            : owned
                ? 'Your subscription'
                : provider.isAddOn
                    ? 'Separate add-on required'
                    : 'Subscription required';
    return WatchProviderLink(
        provider: provider,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: showDivider
              ? BoxDecoration(
                  border: Border(
                      bottom: BorderSide(color: context.colors.tabBarBorder)))
              : null,
          child: Row(children: [
            Container(
                width: 40,
                height: 40,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                        color: owned
                            ? context.colors.success
                            : context.colors.tabBarBorder,
                        width: owned ? 2 : 1)),
                child: _ProviderLogo(provider)),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(provider.providerName,
                      style: TextStyle(
                          color: context.colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 14)),
                  const SizedBox(height: 4),
                  Text(label,
                      style: TextStyle(
                          color: owned
                              ? context.colors.success
                              : context.colors.light,
                          fontSize: 12)),
                ])),
            if (owned)
              Padding(
                  padding: const EdgeInsets.only(left: 10),
                  child: Icon(Icons.check_circle,
                      color: context.colors.success, size: 20)),
            if (provider.verifiedWatchUri != null)
              Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Icon(Icons.open_in_new,
                      color: context.colors.primaryText, size: 18)),
          ]),
        ));
  }

  Future<void> _showAllProviderOptions(
      Map<WatchProviderTab, List<WatchProvider>> options,
      WatchProviderTab initial,
      {VoidCallback? setup}) async {
    var selected = initial;
    final openSetup = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: context.colors.background,
      showDragHandle: true,
      builder: (sheetContext) => ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * .8),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            child: StatefulBuilder(
                builder: (context, update) => Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                            widget.compact
                                ? 'Where to watch'
                                : '${_providerTabLabel(selected)} options',
                            style: TextStyle(
                                color: context.colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 12),
                        _options(context, options, selected,
                            (tab) => update(() => selected = tab),
                            expanded: true),
                        if (setup != null)
                          _setupPrompt(() => Navigator.pop(sheetContext, true)),
                        Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                                'Availability by JustWatch · Opens TMDB',
                                style: TextStyle(
                                    color: context.colors.light,
                                    fontSize: 12))),
                      ],
                    )),
          ),
        ),
      ),
    );
    if (mounted && openSetup == true) setup?.call();
  }

  Iterable<WatchProvider> _dedupeProviders(Iterable<WatchProvider> providers) {
    final byId = <int, WatchProvider>{};
    for (final provider in providers) {
      byId.putIfAbsent(provider.id, () => provider);
    }
    return byId.values;
  }

  List<WatchProvider> _sortedProviders(
    Iterable<WatchProvider> providers, {
    required bool prioritiseSavedProviders,
  }) {
    return providers.toList()
      ..sort((a, b) {
        if (!prioritiseSavedProviders) {
          return a.displayPriority.compareTo(b.displayPriority);
        }
        final aMatches = _isUserProvider(a);
        final bMatches = _isUserProvider(b);
        if (aMatches != bMatches) return aMatches ? -1 : 1;
        return a.displayPriority.compareTo(b.displayPriority);
      });
  }

  bool _isUserProvider(WatchProvider provider) =>
      widget.userProviderIds.contains(provider.id) ||
      widget.userProviderMatchKeys.contains(provider.matchKey);
}

class _ProviderSummary extends StatelessWidget {
  const _ProviderSummary(
      {required this.providers, required this.tab, required this.onTap});

  final List<WatchProvider> providers;
  final WatchProviderTab tab;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final preview = providers.take(2).toList();
    final names = preview
        .map((p) => p.providerName == 'Amazon Prime Video'
            ? 'Prime Video'
            : p.providerName)
        .join(', ');
    final type = switch (tab) {
      WatchProviderTab.stream => 'streaming',
      WatchProviderTab.rent => 'rental',
      WatchProviderTab.buy => 'purchase',
    };
    final label = providers.length == 1
        ? 'View $type option'
        : 'See all ${providers.length} $type options';
    return Semantics(
      button: true,
      child: Material(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 68),
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              ExcludeSemantics(
                  child: Stack(children: [
                for (var i = 0; i < preview.length; i++)
                  Padding(
                      padding: EdgeInsets.only(left: 30.0 * i),
                      child: SizedBox.square(
                          dimension: 38, child: _ProviderLogo(preview[i]))),
              ])),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(names,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: context.colors.textPrimary)),
                    const SizedBox(height: 3),
                    Text(label,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: context.colors.primaryText)),
                  ])),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded,
                  color: context.colors.primaryText, size: 20),
            ]),
          ),
        ),
      ),
    );
  }
}

class _ProviderLogo extends StatelessWidget {
  const _ProviderLogo(this.provider);
  final WatchProvider provider;
  @override
  Widget build(BuildContext context) {
    final fallback = Icon(Icons.tv, color: context.colors.light);
    return ClipRRect(
      borderRadius: BorderRadius.circular(7),
      child: ColoredBox(
        color: context.colors.surfaceElevated,
        child: provider.logoPath.isEmpty
            ? fallback
            : CachedNetworkImage(
                imageUrl: provider.logoUrl,
                fit: BoxFit.contain,
                errorWidget: (_, __, ___) => fallback),
      ),
    );
  }
}
