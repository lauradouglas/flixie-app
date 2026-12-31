import 'package:flixie_app/features/close_friends/presentation/controllers/close_friends_controller.dart';
import 'package:flixie_app/features/referrals/presentation/social_invite_empty_state.dart';
import 'package:flixie_app/core/widgets/flixie_refresh.dart';
import 'package:flixie_app/core/utils/skeleton.dart';
import '../widgets/people_directory.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/profile/presentation/widgets/add_friend_sheet.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/social/presentation/widgets/pending_friend_card.dart';

import '../controllers/social_people_controller.dart';

class SocialPeopleView extends StatefulWidget {
  const SocialPeopleView(
      {super.key, this.active = true, this.refreshRevision = 0});
  final int refreshRevision;
  final bool active;

  @override
  State<SocialPeopleView> createState() => _SocialPeopleViewState();
}

class _SocialPeopleViewState extends State<SocialPeopleView> {
  late final SocialPeopleController _controller;
  FriendsData? get _friendsData => _controller.data;
  bool get _loading => _controller.loading;
  String? get _error => _controller.error;
  late int _loadedRevision;
  @override
  void didUpdateWidget(covariant SocialPeopleView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && _loadedRevision != widget.refreshRevision) {
      _loadedRevision = widget.refreshRevision;
      _controller.load();
    }
  }

  @override
  void initState() {
    super.initState();
    _loadedRevision = widget.refreshRevision;
    _controller = SocialPeopleController(auth: context.read<AuthProvider>());
    _controller.addListener(_changed);
    _controller.load();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    final close = context.read<CloseFriendsController?>();
    await Future.wait([
      _controller.load(),
      if (close != null && close.owner == _controller.viewer) ...[
        close.loadMembers(refresh: true),
        close.loadInbox(refresh: true),
      ]
    ]);
  }

  @override
  void dispose() {
    _controller.removeListener(_changed);
    _controller.dispose();
    super.dispose();
  }

  void _showAddFriendSheet() {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: context.colors.tabBarBackgroundFocused,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const AddFriendSheet(),
    );
  }

  Future<void> _acceptRequest(Friendship friendship) async {
    final success = await _controller.respond(friendship, accept: true);
    if (!mounted || success == null) return;
    ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
        type: success ? FlixieToastType.success : FlixieToastType.error,
        content: Text(success
            ? 'Now friends with ${friendship.friendUser?.username ?? 'user'}'
            : 'Failed to accept friend request')));
  }

  Future<void> _declineRequest(Friendship friendship) async {
    final success = await _controller.respond(friendship, accept: false);
    if (!mounted || success != false) return;
    ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
        type: FlixieToastType.error,
        content: const Text('Failed to decline friend request')));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const ContentListSkeleton();
    }

    if (_error != null) {
      return FlixieRefresh(
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text(_error!,
                    style: TextStyle(color: context.colors.medium)),
              ),
            ),
          ],
        ),
      );
    }

    final data = _friendsData;
    final friends = data?.friendships
            .map((f) => f.friendUser)
            .whereType<FriendshipUser>()
            .toList() ??
        const <FriendshipUser>[];

    return FlixieRefresh(
      onRefresh: _load,
      color: FlixieColors.primary,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
            16, 8, 16, 8 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (friends.isEmpty &&
                (data?.pendingFriends.isEmpty ?? true) &&
                (data?.requestedFriends.isEmpty ?? true))
              const SocialInviteEmptyState(),
            PeopleDirectory(
              actions: LayoutBuilder(builder: (context, box) {
                final buttons = [
                  FilledButton.tonalIcon(
                      style: Theme.of(context).outlinedButtonTheme.style,
                      onPressed: _showAddFriendSheet,
                      icon: Icon(Icons.person_search_outlined,
                          size: 19, color: context.colors.primaryText),
                      label: const Text('Find friends',
                          style: TextStyle(fontSize: 14))),
                  FilledButton.tonalIcon(
                      style: Theme.of(context).outlinedButtonTheme.style,
                      onPressed: () =>
                          context.push('/invite-friend?from=social'),
                      icon: Icon(Icons.person_add_alt_1_outlined,
                          size: 19, color: context.colors.primaryText),
                      label: Text(
                          friends.isEmpty ? 'Invite' : 'Invite to Flixie',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 14))),
                ];
                final styled = buttons
                    .map((button) => FilledButtonTheme(
                        data: FilledButtonThemeData(
                            style: FilledButton.styleFrom(
                                backgroundColor: context.colors.surface,
                                foregroundColor: context.colors.white,
                                minimumSize: const Size(0, 44),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)))),
                        child: button))
                    .toList();
                if (MediaQuery.textScalerOf(context).scale(1) > 1.4 ||
                    box.maxWidth < 300) {
                  return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        styled.first,
                        const SizedBox(height: 8),
                        styled.last
                      ]);
                }
                return Row(children: [
                  Expanded(child: styled.first),
                  const SizedBox(width: 12),
                  Expanded(child: styled.last)
                ]);
              }),
              active: widget.active,
              userId: context.read<AuthProvider>().dbUser?.id ?? '',
              friends: friends,
            ),
            const SizedBox(height: 16),
            // Pending requests section
            if (data != null &&
                (data.pendingFriends.isNotEmpty ||
                    data.requestedFriends.isNotEmpty)) ...[
              _PendingSocialSummary(
                incomingCount: data.pendingFriends.length,
                outgoingCount: data.requestedFriends.length,
                onAddFriend: _showAddFriendSheet,
              ),
              const SizedBox(height: 8),
              ...data.pendingFriends.map(
                (f) => PendingFriendCard(
                  friendship: f,
                  onAccept: () => _acceptRequest(f),
                  onDecline: () => _declineRequest(f),
                  onTap: () {
                    final userId = f.friendUser?.id;
                    if (userId != null) context.push('/friends/$userId');
                  },
                ),
              ),
              const SizedBox(height: 14),
            ],
            TextButton.icon(
              onPressed: () => context.go('/social?tab=activity'),
              icon: const Icon(Icons.dynamic_feed_outlined),
              label: const Text('Explore activity'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Friends widgets
// ---------------------------------------------------------------------------

class _PendingSocialSummary extends StatelessWidget {
  const _PendingSocialSummary({
    required this.incomingCount,
    required this.outgoingCount,
    required this.onAddFriend,
  });

  final int incomingCount;
  final int outgoingCount;
  final VoidCallback onAddFriend;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: FlixieColors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: FlixieColors.primary.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          const Icon(Icons.inbox_outlined, color: FlixieColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              [
                if (incomingCount > 0)
                  '$incomingCount friend request${incomingCount == 1 ? '' : 's'}',
                if (outgoingCount > 0)
                  '$outgoingCount sent invite${outgoingCount == 1 ? '' : 's'}',
              ].join(' · '),
              style: TextStyle(
                color: context.colors.light,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          TextButton(
            onPressed: onAddFriend,
            style: TextButton.styleFrom(
              foregroundColor: context.colors.primaryText,
              minimumSize: Size.zero,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            ),
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}
