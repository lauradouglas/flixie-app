import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/features/close_friends/presentation/controllers/close_friends_controller.dart';
import 'package:flixie_app/features/saved_for_us/data/saved_for_us_service.dart';
import 'package:flixie_app/features/saved_for_us/models/pair_collection.dart';
import 'package:flixie_app/features/saved_for_us/presentation/pages/saved_for_us_page.dart';
import 'favourite_poster_rail.dart';
import 'package:flixie_app/features/close_friends/presentation/pages/recommendations_page.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/recommend_title_sheet.dart';
import 'package:flixie_app/features/authentication/presentation/pages/auth_ui.dart';
import 'package:flixie_app/features/movies/data/search_service.dart';
import 'package:flixie_app/features/sharing/models/chat_share_media.dart';
import 'package:flixie_app/models/movie_short.dart';

class CloseFriendOverview extends StatelessWidget {
  const CloseFriendOverview(
      {super.key, required this.id, required this.onPlan});
  final String id;
  final VoidCallback onPlan;
  @override
  Widget build(BuildContext context) {
    final state = context.watch<CloseFriendsController?>();
    if (state == null || state.membersError != null || !state.contains(id)) {
      return const SizedBox.shrink();
    }
    return _MutualCollection(id: id, onPlan: onPlan);
  }
}

class _MutualCollection extends StatefulWidget {
  const _MutualCollection({required this.id, required this.onPlan});
  final String id;
  final VoidCallback onPlan;
  @override
  State<_MutualCollection> createState() => _MutualCollectionState();
}

class _MutualCollectionState extends State<_MutualCollection> {
  Future<void> recommend() async {
    final owner = context.read<CloseFriendsController>().owner;
    final title = await showModalBottomSheet<MovieShort>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .86, maxWidth: 600),
        builder: (_) => MovieSearchSheet(
            title: 'Recommend a film or show',
            searchMovies: (q) async {
              final results = await SearchService.search(q, type: 'all');
              return [
                for (final item in results.results)
                  if (!item.isPerson && item.movie != null) item.movie!
              ];
            }));
    if (!mounted ||
        title == null ||
        owner != context.read<CloseFriendsController>().owner) {
      return;
    }
    await showRecommendationComposer(
        context,
        ChatShareMedia(
            id: title.id,
            title: title.name,
            posterPath: title.poster,
            isShow: title.isShow),
        recipientId: widget.id);
  }

  late final Future<PairCollection?> request = _read();
  Future<PairCollection?> _read() async {
    const service = SavedForUsService();
    if (!(await service.friends()).any((p) => p.user.id == widget.id) ||
        !mounted) {
      return null;
    }
    return service.collection(widget.id);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<PairCollection?>(
      future: request,
      builder: (context, snapshot) {
        final pair = snapshot.data;
        if (pair == null) return const SizedBox.shrink();
        final posters = [
          for (final item in pair.items)
            if (item.agreed)
              FavouriteDisplayItem(
                  title: item.media.name,
                  imagePath: item.media.poster,
                  route:
                      '/${item.media.isShow ? 'shows' : 'movies'}/${item.media.id}')
        ];
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FavouritePosterRail(
              title: 'Saved for us',
              items: posters,
              onSeeAll: () => openPairCollection(context, friendId: widget.id)),
          if (posters.isEmpty) const Text('Choose your first title together.'),
          const SizedBox(height: 12),
          Wrap(spacing: 10, runSpacing: 8, children: [
            FilledButton.tonalIcon(
                onPressed: widget.onPlan,
                icon: const Icon(Icons.event_outlined),
                label: const Text('Watch Plan')),
            FilledButton.tonalIcon(
                onPressed: recommend,
                icon: const Icon(Icons.send_outlined),
                label: const Text('Recommend'))
          ]),
          const SizedBox(height: 18),
          const Text('Just between us',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 19)),
          ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.lock_outline),
              title: const Text('Episode messages'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/episode-messages')),
          const RecommendationsEntry(fromFriends: true),
          const SizedBox(height: 16)
        ]);
      });
}
