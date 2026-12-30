import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/watch_request.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/unified_plan_composer.dart';
import 'package:flixie_app/features/watch_plans/data/unified_watch_plan_service.dart';

class MovieWatchRequestSheet extends StatefulWidget {
  const MovieWatchRequestSheet({
    super.key,
    this.service = const UnifiedWatchPlanService(),
    required this.movieId,
    required this.movieTitle,
    this.moviePoster,
    required this.requesterId,
    required this.friends,
    required this.onSuccess,
    required this.onError,
    this.initialFriendId,
    this.initialGroupId,
    this.initialGroupMode = false,
    this.fromMovieMatch = false,
    this.initialCinema = false,
  });

  final UnifiedWatchPlanService service;
  final int? movieId;
  final String? movieTitle;
  final String? moviePoster;
  final String requesterId;
  final List<Friendship> friends;
  final VoidCallback onSuccess;
  final VoidCallback onError;
  final String? initialFriendId;
  final String? initialGroupId;
  final bool initialGroupMode;
  final bool fromMovieMatch;
  final bool initialCinema;

  @override
  State<MovieWatchRequestSheet> createState() => _MovieWatchRequestSheetState();
}

class _MovieWatchRequestSheetState extends State<MovieWatchRequestSheet> {
  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().dbUser;
    if (user == null || user.id != widget.requesterId) {
      final route = ModalRoute.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && route != null && route.isActive && !route.isFirst) {
          route.navigator?.removeRoute(route);
        }
      });
      return const SizedBox.shrink();
    }
    return UnifiedPlanComposer(
      guided: true,
      service: widget.service,
      viewer: WatchRequestUser(
          id: user.id,
          username: user.username,
          avatar: user.avatar,
          profileBadges: user.profileBadges),
      initialMovie: widget.movieId == null
          ? null
          : MovieShort(
              id: widget.movieId!,
              name: widget.movieTitle ?? 'Film',
              poster: widget.moviePoster),
      initialFriendId: widget.initialFriendId,
      initialGroupMode: widget.initialGroupMode,
      initialGroupId: widget.initialGroupId,
      initialCinema: widget.initialCinema,
      onSaved: (plan) {
        final router = GoRouter.maybeOf(context);
        Navigator.pop(context);
        widget.onSuccess();
        if (widget.movieId != null || plan.openInvite) {
          router?.push('/plans/${plan.id}');
        }
      },
    );
  }
}
