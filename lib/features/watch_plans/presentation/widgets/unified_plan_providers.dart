import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/models/watch_request.dart';
import '../../data/unified_watch_plan_service.dart';
import '../../models/unified_watch_plan.dart';

/// Only the viewer's subscriptions are read. Other people's private or unknown
/// access is never inferred from an empty list or compared without permission.
class UnifiedPlanProviders extends StatefulWidget {
  const UnifiedPlanProviders(
      {super.key,
      required this.place,
      required this.movieId,
      required this.viewer,
      required this.service,
      required this.people});
  final PlanPlace place;
  final int movieId;
  final String viewer;
  final UnifiedWatchPlanService service;
  final List<WatchRequestUser> people;
  @override
  State<UnifiedPlanProviders> createState() => _UnifiedPlanProvidersState();
}

class _UnifiedPlanProvidersState extends State<UnifiedPlanProviders> {
  List<WatchProvider>? movie, own;
  bool failed = false, loading = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.place.kind == 'home' && widget.place.hostId != widget.viewer) {
      setState(() => loading = false);
      return;
    }
    setState(() {
      loading = true;
      failed = false;
    });
    final region =
        context.read<AuthProvider>().dbUser?.watchProviderRegion ?? 'GB';
    try {
      final result = await Future.wait([
        widget.service.movieProviders(widget.movieId, region),
        widget.service.userProviders(widget.viewer)
      ]);
      if (mounted) {
        movie = result[0];
        own = result[1];
      }
    } catch (_) {
      if (mounted) failed = true;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final otherHost =
        widget.place.kind == 'home' && widget.place.hostId != widget.viewer;
    final ids = own?.map((p) => p.id).toSet() ?? {};
    final matches = movie
            ?.where((p) => p.isStreaming && ids.contains(p.id))
            .map((p) => p.providerName)
            .toSet() ??
        {};
    final host = widget.people
            .where((p) => p.id == widget.place.hostId)
            .firstOrNull
            ?.displayName ??
        'the host';
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(otherHost ? 'Host’s watch options' : 'Your watch options',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (otherHost)
            Text(
                'Check with $host about their access. Their subscriptions aren’t shared here.')
          else if (loading)
            const LinearProgressIndicator()
          else if (failed) ...[
            const Text('Couldn’t check your watch options.'),
            TextButton(onPressed: _load, child: const Text('Try again'))
          ] else
            Text(matches.isEmpty
                ? 'No included option was found among your saved providers. Other streaming, rental or purchase options may be available.'
                : 'Included with your saved providers: ${matches.join(', ')}. Availability can change.'),
          if (widget.place.kind == 'separately')
            const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                    'Everyone checks their own access. You can use different providers.')),
        ]));
  }
}
