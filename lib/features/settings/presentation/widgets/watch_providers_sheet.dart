import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/features/settings/presentation/controllers/settings_controller.dart';
import 'package:flixie_app/features/settings/data/reference_data_service.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';

/// Opens the existing provider selector without leaving the current task.
Future<void> showWatchProvidersSetup(BuildContext context) async {
  final userId = context.read<AuthProvider>().dbUser?.id;
  if (userId == null) return;
  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => WatchProvidersSheet(userId: userId),
  );
}

class WatchProvidersSheet extends StatefulWidget {
  const WatchProvidersSheet({
    super.key,
    required this.userId,
  });

  final String userId;

  @override
  State<WatchProvidersSheet> createState() => _WatchProvidersSheetState();
}

class _WatchProvidersSheetState extends State<WatchProvidersSheet> {
  final SettingsController _settingsController = SettingsController.instance;
  final TextEditingController _searchController = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  bool _loadFailed = false;

  List<WatchProvider> _providers = [];
  List<WatchProvider> _previous = [];
  int? _countryId;
  String? _region;

  bool get _current {
    final user = context.read<AuthProvider>().dbUser;
    return user != null &&
        user.id == widget.userId &&
        user.countryId == _countryId &&
        user.watchProviderRegion == _region;
  }

  Set<int> _selectedProviderIds = {};

  @override
  void initState() {
    super.initState();
    _loadProviders();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProviders() async {
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final user = context.read<AuthProvider>().dbUser;
      if (user == null || user.id != widget.userId) {
        throw StateError('Account changed');
      }
      final id = _countryId = user.countryId;
      final region = _region = user.watchProviderRegion;
      final (allProviders, selectedProviders) = await (
        id == null
            ? ReferenceDataService.streamingProvidersForRegion(region)
            : ReferenceDataService.streamingProviders(id,
                expectedRegion:
                    user.countryAbbreviation == null ? null : region),
        _settingsController.getUserWatchProviders(widget.userId),
      ).wait;

      if (!mounted) return;

      if (!_current) throw StateError('Country changed');
      final available = allProviders.map((p) => p.id).toSet();
      setState(() {
        _providers = allProviders;
        _previous =
            selectedProviders.where((p) => !available.contains(p.id)).toList();
        _selectedProviderIds = selectedProviders.map((p) => p.id).toSet();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  void _toggleProvider(int providerId) {
    if (_saving || _loading || _loadFailed) return;
    setState(() {
      if (_selectedProviderIds.contains(providerId)) {
        _selectedProviderIds.remove(providerId);
      } else {
        _selectedProviderIds.add(providerId);
      }
    });
  }

  Future<void> _save() async {
    if (_saving || _loading || _loadFailed) return;
    if (!_current) return _loadProviders();
    setState(() => _saving = true);

    final messenger = ScaffoldMessenger.of(context);

    try {
      await _settingsController.updateUserWatchProviders(
        widget.userId,
        _selectedProviderIds.toList(),
      );

      if (!mounted) return;

      if (!_current) {
        Navigator.pop(context);
        return;
      }
      context
          .read<AuthProvider>()
          .updateCachedUserWatchProviderIds(_selectedProviderIds);

      Navigator.pop(context);

      messenger.showFlixieToast(
        FlixieToast(
          type: FlixieToastType.success,
          content: const Text('Watch providers updated'),
          backgroundColor: context.colors.surfaceElevated,
        ),
      );
    } catch (_) {
      if (!mounted) return;

      setState(() => _saving = false);

      messenger.showFlixieToast(
        FlixieToast(
          type: FlixieToastType.error,
          content: const Text('Failed to update watch providers'),
          backgroundColor: context.colors.danger,
        ),
      );
    }
  }

  Widget _row(WatchProvider provider) {
    final selected = _selectedProviderIds.contains(provider.id);
    final fallback = Icon(Icons.tv_outlined, color: context.colors.medium);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected
            ? FlixieColors.primary.withValues(alpha: 0.18)
            : context.colors.tabBarBackgroundFocused,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
              color:
                  selected ? context.colors.primaryTint : Colors.transparent),
        ),
        child: CheckboxListTile(
          value: selected,
          onChanged: _saving || (!selected && _selectedProviderIds.length >= 50)
              ? null
              : (_) => _toggleProvider(provider.id),
          activeColor: FlixieColors.primary,
          secondary: provider.logoPath.isEmpty
              ? fallback
              : ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(provider.logoUrl,
                      width: 42,
                      height: 42,
                      errorBuilder: (_, __, ___) => fallback),
                ),
          title: Text(provider.providerName,
              style: TextStyle(
                  color: context.colors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final query = _searchController.text.trim().toLowerCase();
    bool matches(WatchProvider p) =>
        p.providerName.toLowerCase().contains(query);
    final providers = _providers.where(matches).toList();
    final previous = _previous.where(matches).toList();
    final secondary =
        TextStyle(color: context.colors.medium, fontSize: 14, height: 1.5);
    final save = SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: _saving ||
                _loading ||
                _loadFailed ||
                _selectedProviderIds.length > 50
            ? null
            : _save,
        style: FilledButton.styleFrom(backgroundColor: FlixieColors.primary),
        child: _saving
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white))
            : const Text('Save Providers'),
      ),
    );
    return Container(
      height: MediaQuery.sizeOf(context).height * .9,
      padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + bottom),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        child: LayoutBuilder(builder: (context, constraints) {
          final pinSave = constraints.maxHeight >
              160 + MediaQuery.textScalerOf(context).scale(32);
          final list = CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverList.list(children: [
                Center(
                    child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                            color: context.colors.medium,
                            borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 16),
                Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    children: [
                      Text('Watch Providers',
                          style: TextStyle(
                              color: context.colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold)),
                      Text('${_selectedProviderIds.length} selected',
                          style: secondary),
                    ]),
                const SizedBox(height: 8),
                Text(
                    'Choose the streaming services you use. Flixie can then show what you can watch now.',
                    style: secondary),
                if (_selectedProviderIds.length >= 50)
                  Text('You can select up to 50 services.', style: secondary),
                const SizedBox(height: 16),
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(color: context.colors.white),
                  decoration: InputDecoration(
                    hintText: 'Search providers...',
                    hintStyle: TextStyle(color: context.colors.medium),
                    prefixIcon:
                        Icon(Icons.search, color: context.colors.medium),
                    filled: true,
                    fillColor: context.colors.tabBarBackgroundFocused,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 14),
              ]),
              if (_loading)
                const SliverToBoxAdapter(
                    child: Center(
                        child: CircularProgressIndicator(
                            color: FlixieColors.primary)))
              else if (_loadFailed)
                SliverToBoxAdapter(
                    child: TextButton(
                        onPressed: _loadProviders,
                        child:
                            const Text('Couldn’t load your services. Retry')))
              else ...[
                if (providers.isEmpty)
                  SliverToBoxAdapter(
                      child: Text(
                          query.isEmpty
                              ? 'No streaming services listed for your country.'
                              : 'No providers found',
                          style: secondary)),
                SliverList.builder(
                    itemCount: providers.length,
                    itemBuilder: (_, i) => _row(providers[i])),
                if (previous.isNotEmpty) ...[
                  SliverToBoxAdapter(
                      child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                              'Previously saved services aren’t currently listed for your country. Untick any you want to remove.',
                              style: secondary))),
                  SliverList.builder(
                      itemCount: previous.length,
                      itemBuilder: (_, i) => _row(previous[i])),
                ],
                SliverToBoxAdapter(
                    child: Text('Availability by JustWatch via TMDB',
                        style: secondary)),
              ],
              if (!pinSave) SliverToBoxAdapter(child: save),
            ],
          );
          if (!pinSave) return list;
          return Column(children: [
            Expanded(child: list),
            const SizedBox(height: 12),
            save
          ]);
        }),
      ),
    );
  }
}
