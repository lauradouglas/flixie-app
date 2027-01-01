import 'package:flixie_app/l10n/localization.dart';
import 'package:flixie_app/core/widgets/pip_reaction.dart';
import 'dart:async';
import 'package:flixie_app/features/social/data/activity_state_batch.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flixie_app/models/activity_reaction.dart';
import 'package:flixie_app/features/profile/presentation/widgets/activity_reaction_bubble.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/analytics/detail_source.dart';
import 'package:flixie_app/features/movies/presentation/widgets/review_card.dart';
import 'package:flixie_app/features/profile/presentation/widgets/activity_feed_card.dart';
import 'activity_reaction_controls.dart';
import 'package:flixie_app/features/social/presentation/utils/activity_reply_payload.dart';

/// The shared activity presentation used by Home, friends and profile feeds.
class ActivityTile extends StatefulWidget {
  const ActivityTile(
      {super.key,
      required this.item,
      this.compact = false,
      this.feedStyle = false,
      this.postDetail = false,
      this.secondaryAction,
      this.headerAction,
      this.saveAction,
      this.onOptions,
      this.onViewPost,
      this.openPostOnContent = false,
      this.community = false,
      this.showComments = true,
      this.onCommunityProfile,
      this.embedded = false,
      this.dismissSheetOnNavigate = false,
      this.showMoviePreview = true,
      this.contentBuilder,
      this.detailSource = DetailSource.unknown});
  final ActivityListItem item;
  final Widget Function(BuildContext, Widget?, int?)? contentBuilder;
  final bool compact, showMoviePreview;
  final bool feedStyle, postDetail;
  final bool openPostOnContent;
  final Widget? secondaryAction;
  final Widget? headerAction, saveAction;
  final VoidCallback? onOptions;
  final FutureOr<void> Function()? onViewPost;
  final bool embedded;
  final bool community;
  final bool showComments;
  final VoidCallback? onCommunityProfile;
  final bool dismissSheetOnNavigate;
  final DetailSource detailSource;

  @override
  State<ActivityTile> createState() => _ActivityTileState();
}

class _ActivityTileState extends State<ActivityTile>
    with WidgetsBindingObserver {
  ActivityListItem get item => widget.item;
  DetailSource get detailSource => widget.detailSource;
  ActivityReactionSummary _reactions = const ActivityReactionSummary();
  int? _commentCount;
  bool _saving = false;
  int _generation = 0;
  static final _reactionChanges = ValueNotifier<
      ({
        String actor,
        String owner,
        String key,
        ActivityReactionSummary summary
      })?>(null);
  void _reactionChanged() {
    final change = _reactionChanges.value;
    if (!mounted ||
        _saving ||
        change == null ||
        change.actor != context.read<AuthProvider?>()?.dbUser?.id ||
        change.owner != item.userId ||
        change.key != (_reactionKey ?? _key)) {
      return;
    }
    ++_generation;
    setState(() => _reactions = change.summary);
  }

  String? _reactionKey;
  String get _key => '${item.type.value}:${item.id}';
  String get _path => widget.community
      ? '/community/reactions/${item.userId}/${item.type.value}/${item.id}'
      : '/friends/activity-reactions/${item.userId}';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reactionChanges.addListener(_reactionChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  @override
  void didUpdateWidget(covariant ActivityTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item != item) {
      if (oldWidget.item.id != item.id ||
          oldWidget.item.type != item.type ||
          oldWidget.item.userId != item.userId) {
        ++_generation;
        _reactions = const ActivityReactionSummary();
        _saving = false;
        _commentCount = null;
        _reactionKey = null;
      }
      _load();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _reactionChanges.removeListener(_reactionChanged);
    super.dispose();
  }

  Future<void> _load({bool force = false}) async {
    final actor = context.read<AuthProvider?>()?.dbUser?.id;
    if (actor == null || item.userId.isEmpty || _saving) return;
    final generation = ++_generation;
    try {
      final data = await ActivityStateBatch.load(
          viewer: actor,
          owner: item.userId,
          type: item.type.value,
          id: item.id,
          community: widget.community,
          force: force);
      if (mounted &&
          generation == _generation &&
          !_saving &&
          actor == context.read<AuthProvider?>()?.dbUser?.id) {
        setState(() {
          _reactions = ActivityReactionSummary.fromJson(
              Map<String, dynamic>.from(data['reactions'] as Map));
          _reactionKey = switch (data['reactionTarget']) {
            {
              'ownerId': String owner,
              'activityType': String type,
              'activityId': String id
            }
                when owner == item.userId =>
              '$type:$id',
            _ => null,
          };
          _commentCount = (data['commentCount'] as num?)?.toInt();
        });
      }
    } catch (_) {
      // Reaction failures do not hide an otherwise available activity card.
    }
  }

  Future<void> _save(String? emoji) async {
    if (_saving || !mounted) return;
    final target = item;
    final previous = _reactions;
    final reactionKey = _reactionKey ?? _key;
    final key = _key;
    final owner = item.userId;
    final actor = context.read<AuthProvider?>()?.dbUser?.id ?? '';
    if (actor.isEmpty || actor == owner) return;
    bool current() =>
        mounted &&
        _key == key &&
        item.userId == owner &&
        context.read<AuthProvider?>()?.dbUser?.id == actor;
    ++_generation;
    setState(() {
      _saving = true;
      _reactions = previous.selecting(emoji);
    });
    try {
      final data = await ApiClient.put(_path, body: {
        'activityId': item.id,
        'activityType': item.type.value,
        'reaction': emoji
      });
      ActivityStateBatch.invalidate(
          viewer: actor, owner: owner, type: target.type.value, id: target.id);
      if (mounted && context.read<AuthProvider?>()?.dbUser?.id == actor) {
        _reactionChanges.value = (
          actor: actor,
          owner: owner,
          key: reactionKey,
          summary:
              ActivityReactionSummary.fromJson(Map<String, dynamic>.from(data))
        );
      }
      if (current()) {
        setState(() => _reactions =
            ActivityReactionSummary.fromJson(Map<String, dynamic>.from(data)));
      }
    } catch (_) {
      if (mounted && current()) {
        setState(() => _reactions = previous);
        ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
            type: FlixieToastType.error,
            content: const Text('Couldn’t save your reaction'),
            action: SnackBarAction(
                label: 'Retry',
                onPressed: () {
                  if (current()) _save(emoji);
                })));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _react(BuildContext anchor) async {
    final actor = context.read<AuthProvider?>()?.dbUser?.id;
    final key = _key;
    final chosen = await showActivityReactionBubble(context, anchor,
        current: _reactions.mine,
        canReply: !widget.community &&
            item.userId != context.read<AuthProvider?>()?.dbUser?.id);
    if (!mounted ||
        actor != context.read<AuthProvider?>()?.dbUser?.id ||
        key != _key) {
      return;
    }
    if (chosen == 'reply') {
      final payload = ActivityReplyPayload.fromActivity(item);
      context.push('/chat/${item.userId}',
          extra: payload.isUsable ? payload : null);
    }
    if (chosen is ActivityReaction) {
      await _save(chosen.emoji == _reactions.mine ? null : chosen.emoji);
    }
  }

  String? _mediaRoute() {
    final isPerson = item.type == ActivityListType.favoritePerson;
    if (isPerson && item.personId != null) {
      return personDetailPath(item.personId!, source: detailSource);
    }
    if (item.movieId != null) {
      return movieDetailPath(item.movieId!, source: detailSource);
    }
    if (item.showId != null) {
      return showDetailPath(item.showId!, source: detailSource);
    }
    return null;
  }

  void _openList(BuildContext context) {
    final listId = item.listId;
    final ownerId = item.listOwnerId;
    if (listId == null || ownerId == null) return;
    final name = Uri.encodeComponent(item.listName ?? 'List');
    context.push(
      '/movie-lists/$listId?name=$name&owner=$ownerId&isOwner=false&canEdit=false',
    );
  }

  void _navigate(String route, {Object? extra}) {
    final router = GoRouter.of(context);
    if (widget.dismissSheetOnNavigate) Navigator.of(context).pop();
    router.push(route, extra: extra).then((_) {
      if (mounted) _load(force: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.read<AuthProvider?>()?.dbUser?.id;
    if (widget.contentBuilder case final builder?) {
      final supported = !item.type.value.startsWith('watch-request') &&
          item.type != ActivityListType.unknown;
      final canReact =
          supported && currentUserId != null && currentUserId != item.userId;
      final controls =
          supported && (canReact || _reactions.counts.values.any((n) => n > 0))
              ? ActivityReactionControls(
                  reactions: _reactions,
                  busy: _saving,
                  onReact: canReact ? _react : null,
                  onSelected: canReact ? _save : null)
              : null;
      return builder(context, controls, _commentCount);
    }
    final route = _mediaRoute();
    final payload = ActivityReplyPayload.fromActivity(item);
    final VoidCallback? viewPost = widget.onViewPost == null
        ? null
        : () async {
            await widget.onViewPost!();
            if (mounted) await _load(force: true);
          };
    if (widget.compact) {
      final label = item.watchLogged &&
              item.mediaRating != null &&
              (item.type == ActivityListType.movieWatched ||
                  item.type == ActivityListType.showWatched)
          ? (item.isRewatch ? 'Watched again and rated' : 'Watched and rated')
          : switch (item.type) {
              ActivityListType.showProgress => item.progressLabel,
              ActivityListType.movieRating ||
              ActivityListType.showRating =>
                'Rated',
              ActivityListType.movieReview ||
              ActivityListType.showReview =>
                'Wrote a review',
              ActivityListType.movieWatched ||
              ActivityListType.showWatched =>
                item.isRewatch ? 'Watched again' : 'Watched',
              ActivityListType.movieWatchlist ||
              ActivityListType.showWatchlist =>
                'Added to watchlist',
              ActivityListType.favoriteMovie ||
              ActivityListType.favoriteShow ||
              ActivityListType.favoritePerson =>
                context.l10n.addedToFavourites,
              _ => item.type.value.replaceAll('-', ' '),
            };
      return InkWell(
        onTap: () => showModalBottomSheet<void>(
            context: context,
            sheetAnimationStyle: const AnimationStyle(
                reverseDuration: Duration(milliseconds: 180)),
            useRootNavigator: true,
            useSafeArea: true,
            isScrollControlled: true,
            builder: (context) => ConstrainedBox(
                constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * .85),
                child: SafeArea(
                    top: false,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      SizedBox(
                          height: 48,
                          child: Stack(children: [
                            Center(
                                child: Container(
                                    width: 36,
                                    height: 4,
                                    decoration: BoxDecoration(
                                        color: context.colors.medium,
                                        borderRadius:
                                            BorderRadius.circular(2)))),
                            Positioned(
                                right: 8,
                                top: 0,
                                child: IconButton(
                                    tooltip: 'Close activity',
                                    onPressed: () => Navigator.pop(context),
                                    icon: const Icon(Icons.close, size: 22))),
                          ])),
                      Flexible(
                          child: SingleChildScrollView(
                              child: ActivityTile(
                                  item: item,
                                  embedded: true,
                                  community: widget.community,
                                  showComments: widget.showComments,
                                  dismissSheetOnNavigate: true,
                                  detailSource: detailSource))),
                    ])))),
        child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                      width: 48,
                      height: 72,
                      child: item.mediaPosterPath == null
                          ? const Icon(Icons.movie_outlined)
                          : Image.network(
                              item.mediaPosterPath!.startsWith('http')
                                  ? item.mediaPosterPath!
                                  : 'https://image.tmdb.org/t/p/w185${item.mediaPosterPath}',
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  const Icon(Icons.movie_outlined)))),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(item.mediaTitle ?? item.listName ?? 'Activity',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(label),
                    if (item.notes?.isNotEmpty == true &&
                        item.reviewData?.containsSpoilers != true)
                      Text(item.notes!,
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                    Wrap(spacing: 8, children: [
                      if (item.mediaRating != null &&
                          !hideMovieRatings(context, item.movieId,
                              isShow: item.showId != null,
                              ownerId: item.userId))
                        Text(
                            '★ ${item.mediaRating!.toStringAsFixed(item.mediaRating! % 1 == 0 ? 0 : 1)}/10',
                            style: TextStyle(color: context.colors.warning)),
                      if (item.recommended == true)
                        Text('Recommends',
                            style: TextStyle(color: context.colors.success)),
                      for (final reaction in _reactions.counts.entries
                          .where((entry) => entry.value > 0))
                        PipReactionCount(reaction.key, reaction.value),
                    ]),
                  ])),
              const Icon(Icons.chevron_right, size: 20),
            ])),
      );
    }
    return ActivityFeedCard(
      item: item,
      commentCount: _commentCount ?? item.commentCount,
      feedStyle: widget.feedStyle,
      postDetail: widget.postDetail,
      secondaryAction: widget.secondaryAction,
      publicPost: widget.community,
      headerAction: widget.headerAction,
      saveAction: widget.saveAction,
      onOptions: widget.onOptions,
      embedded: widget.embedded,
      reactions: _reactions,
      busy: _saving,
      onReact:
          currentUserId == null || item.userId == currentUserId ? null : _react,
      onReactionSelected:
          currentUserId == null || item.userId == currentUserId ? null : _save,
      onOpen: widget.openPostOnContent
          ? viewPost
          : route == null
              ? null
              : () => _navigate(route),
      onProfile: widget.community
          ? widget.onCommunityProfile
          : () => _navigate(item.userId == currentUserId
              ? '/profile'
              : '/friends/${item.userId}'),
      onViewPost: viewPost,
      onComment: widget.community || !widget.showComments || item.userId.isEmpty
          ? null
          : () => _navigate(
              '/friends/activity/${Uri.encodeComponent(item.userId)}/${item.type.value}/${Uri.encodeComponent(item.id)}'),
      onReply: widget.community ||
              item.userId.isEmpty ||
              item.userId == currentUserId
          ? null
          : () => _navigate('/chat/${item.userId}',
              extra: payload.isUsable ? payload : null),
      onOpenList: widget.openPostOnContent
          ? viewPost
          : item.listId == null || item.listOwnerId == null
              ? null
              : () => _openList(context),
      onReview: item.reviewData == null
          ? null
          : () => showModalBottomSheet<void>(
                context: context,
                useRootNavigator: true,
                useSafeArea: true,
                isScrollControlled: true,
                builder: (context) => SizedBox(
                    height: MediaQuery.sizeOf(context).height * .8,
                    child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: ReviewCard(
                            review: item.reviewData!,
                            currentUserId: currentUserId))),
              ),
    );
  }
}
