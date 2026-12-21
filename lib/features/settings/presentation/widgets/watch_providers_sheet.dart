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
  List<WatchProvider> _filteredProviders = [];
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
      final (allProviders, selectedProviders) = await (
        ReferenceDataService.getWatchProviders(),
        _settingsController.getUserWatchProviders(widget.userId),
      ).wait;

      if (!mounted) return;

      setState(() {
        _providers = allProviders;
        _filteredProviders = allProviders;
        final visibleProviderIds = allProviders.map((p) => p.id).toSet();
        _selectedProviderIds = selectedProviders
            .map((provider) => provider.id)
            .where(visibleProviderIds.contains)
            .toSet();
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

  void _onSearch(String query) {
    final q = query.trim().toLowerCase();

    setState(() {
      _filteredProviders = q.isEmpty
          ? _providers
          : _providers
              .where(
                  (provider) => provider.providerName.toLowerCase().contains(q))
              .toList();
    });
  }

  Future<void> _save() async {
    if (_saving || _loading || _loadFailed) return;
    setState(() => _saving = true);

    final messenger = ScaffoldMessenger.of(context);

    try {
      await _settingsController.updateUserWatchProviders(
        widget.userId,
        _selectedProviderIds.toList(),
      );

      if (!mounted) return;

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

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.85,
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottom),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.colors.medium,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Watch Providers',
                    style: TextStyle(
                      color: context.colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '${_selectedProviderIds.length} selected',
                  style: TextStyle(
                    color: context.colors.medium,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Choose the streaming services you use. Flixie can then show what you can watch now.',
              style: TextStyle(
                color: context.colors.medium,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              onChanged: _onSearch,
              style: TextStyle(color: context.colors.white),
              decoration: InputDecoration(
                hintText: 'Search providers...',
                hintStyle: TextStyle(color: context.colors.medium),
                prefixIcon: Icon(Icons.search, color: context.colors.medium),
                filled: true,
                fillColor: context.colors.tabBarBackgroundFocused,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: FlixieColors.primary,
                      ),
                    )
                  : _loadFailed
                      ? Center(
                          child: TextButton(
                              onPressed: _loadProviders,
                              child: const Text(
                                  'Couldn’t load your services. Retry')))
                      : _filteredProviders.isEmpty
                          ? Center(
                              child: Text(
                                'No providers found',
                                style: TextStyle(
                                  color: context.colors.medium,
                                  fontSize: 14,
                                ),
                              ),
                            )
                          : ListView.separated(
                              itemCount: _filteredProviders.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 4),
                              itemBuilder: (context, index) {
                                final provider = _filteredProviders[index];
                                final selected =
                                    _selectedProviderIds.contains(provider.id);

                                return InkWell(
                                  onTap: () => _toggleProvider(provider.id),
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? FlixieColors.primary
                                              .withValues(alpha: 0.18)
                                          : context
                                              .colors.tabBarBackgroundFocused,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: selected
                                            ? context.colors.primaryTint
                                            : Colors.transparent,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          child: Image.network(
                                            provider.logoUrl,
                                            width: 42,
                                            height: 42,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                Container(
                                              width: 42,
                                              height: 42,
                                              decoration: BoxDecoration(
                                                color: context.colors.surface,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Icon(
                                                Icons.tv_outlined,
                                                color: context.colors.medium,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Text(
                                            provider.providerName,
                                            style: TextStyle(
                                              color: context.colors.textPrimary,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        Checkbox(
                                          value: selected,
                                          onChanged: (_) =>
                                              _toggleProvider(provider.id),
                                          activeColor: FlixieColors.primary,
                                          checkColor: Colors.white,
                                          side: BorderSide(
                                            color: context.colors.medium,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving || _loading || _loadFailed ? null : _save,
                style: FilledButton.styleFrom(
                  backgroundColor: FlixieColors.primary,
                ),
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Save Providers'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
