import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/features/settings/data/reference_data_service.dart';

class WatchlistServicesSheet extends StatefulWidget {
  const WatchlistServicesSheet(
      {super.key,
      required this.providers,
      required this.selected,
      required this.saved,
      required this.rentals,
      required this.region,
      required this.onApply});
  final List<WatchProvider> providers;
  final Set<int> selected, saved;
  final bool rentals;
  final String region;
  final void Function(List<WatchProvider>, Set<int>, bool, bool) onApply;
  @override
  State<WatchlistServicesSheet> createState() => _WatchlistServicesSheetState();
}

class _WatchlistServicesSheetState extends State<WatchlistServicesSheet> {
  late Set<int> selected = {...widget.selected};
  late bool rentals = widget.rentals;
  bool loading = true, failed = false, adding = false;
  String query = '';
  late List<WatchProvider> catalog = [...widget.providers];
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      final all =
          await ReferenceDataService.streamingProvidersForRegion(widget.region);
      if (!mounted) return;
      setState(() {
        catalog = {
          for (final p in all) p.id: p,
          for (final p in widget.providers)
            if (selected.contains(p.id) || widget.saved.contains(p.id)) p.id: p,
        }.values.toList();
        loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          loading = false;
          failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = catalog
        .where((p) =>
            (selected.contains(p.id) ||
                widget.saved.contains(p.id) ||
                (adding && p.isVisible)) &&
            p.providerName.toLowerCase().contains(query.toLowerCase()))
        .toList();
    return SizedBox(
        height: MediaQuery.sizeOf(context).height * .8,
        child: Column(children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 16, 8),
              child: Row(children: [
                Expanded(
                    child: Text('Where are you watching?',
                        style: Theme.of(context).textTheme.titleLarge)),
                IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close)),
              ])),
          Expanded(
              child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  children: [
                Text('For this search only · ${widget.region}',
                    style: TextStyle(color: context.colors.secondary)),
                const SizedBox(height: 8),
                const Text(
                    'At a friend’s house? Add their services here. Your saved subscriptions stay unchanged.'),
                const SizedBox(height: 12),
                Wrap(spacing: 8, children: [
                  TextButton.icon(
                      onPressed: () => setState(() => adding = !adding),
                      icon: const Icon(Icons.add),
                      label: Text(adding
                          ? 'Show selected services'
                          : 'Add another service')),
                  TextButton(
                      onPressed: () =>
                          setState(() => selected = {...widget.saved}),
                      child: const Text('Use my services')),
                ]),
                if (adding)
                  TextField(
                      decoration: const InputDecoration(
                          labelText: 'Search services',
                          prefixIcon: Icon(Icons.search)),
                      onChanged: (value) => setState(() => query = value)),
                if (loading) const LinearProgressIndicator(),
                if (failed)
                  TextButton(
                      onPressed: _load,
                      child:
                          const Text('Couldn’t load other services · Retry')),
                for (final provider in visible)
                  CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(provider.logoUrl,
                            width: 42,
                            height: 42,
                            fit: BoxFit.contain,
                            excludeFromSemantics: true,
                            errorBuilder: (_, __, ___) => Container(
                                width: 42,
                                height: 42,
                                color: context.colors.surfaceElevated,
                                child: Icon(Icons.tv_outlined,
                                    color: context.colors.medium))),
                      ),
                      title: Text(provider.providerName),
                      subtitle: Text(widget.saved.contains(provider.id)
                          ? 'Your saved service'
                          : 'Just for this search${provider.isAddOn ? ' · Separate add-on subscription' : ''}'),
                      value: selected.contains(provider.id),
                      onChanged: (_) => setState(() {
                            if (!selected.remove(provider.id)) {
                              selected.add(provider.id);
                            }
                          })),
                if (!loading && visible.isEmpty)
                  const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                          'No services here. Try adding another service.')),
                SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Include paid rentals'),
                    subtitle: const Text(
                        'Also include rentals on other services. Fees apply.'),
                    value: rentals,
                    onChanged: (v) => setState(() => rentals = v)),
                Text(
                    'Titles only need to be available on one selected service. Availability follows the country above.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.colors.light)),
                const SizedBox(height: 16),
              ])),
          Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  children: [
                    TextButton(
                        onPressed: () {
                          widget.onApply(catalog, selected, false, false);
                          Navigator.pop(context);
                        },
                        child: const Text('Any service')),
                    FilledButton(
                        onPressed: selected.isEmpty && !rentals
                            ? null
                            : () {
                                widget.onApply(
                                    catalog, selected, true, rentals);
                                Navigator.pop(context);
                              },
                        child: const Text('Use for this search')),
                  ])),
        ]));
  }
}
