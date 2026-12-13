import 'package:flutter/material.dart';
import '../../data/pick_collection_store.dart';

/// A compact reminder inside the existing signup form, never a second gate.
class PickCollectionSignupContext extends StatelessWidget {
  const PickCollectionSignupContext({super.key});
  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>?>(
      future: PickCollectionStore.instance.read(),
      builder: (context, snapshot) {
        final draft = snapshot.data;
        if (draft == null ||
            draft['pending'] != true ||
            draft['owner'] != null) {
          return const SizedBox.shrink();
        }
        final count = (draft['rows'] as Map)
            .values
            .where((r) => r is Map && r['choice'] != 'skip')
            .length;
        return Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(draft['title'] as String? ?? 'Your Flixie Picks',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(
                  '$count titles selected. Your Watchlist and watched choices stay here. Review and save them after creating your account or signing in.'),
            ]));
      });
}
