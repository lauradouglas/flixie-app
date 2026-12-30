import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/friendship_films/presentation/pages/friendship_films_page.dart';
import 'package:flixie_app/features/saved_for_us/presentation/controllers/saved_for_us_controller.dart';
import 'package:flixie_app/features/saved_for_us/presentation/pages/saved_for_us_page.dart';
import '../controllers/close_friends_controller.dart';
import 'recommendations_page.dart';

/// Use fresh, account-owned data when opening a push or inbox card. The
/// notification itself never contains the private note or the recap.
class CloseFriendActivityPage extends StatefulWidget {
  const CloseFriendActivityPage({super.key, required this.uri});
  final Uri uri;

  @override
  State<CloseFriendActivityPage> createState() => _ActivityState();
}

class _ActivityState extends State<CloseFriendActivityPage> {
  String get page => widget.uri.pathSegments.last;
  String? get friend => widget.uri.queryParameters['friend'];
  String? get owner => widget.uri.queryParameters['owner'];
  String? get item => widget.uri.queryParameters['item'];
  bool ready = false;
  bool unavailable = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted ||
        owner == null ||
        owner != context.read<AuthProvider>().dbUser?.id ||
        friend == null ||
        item == null) {
      return;
    }
    if (page == 'recommendations') {
      await context.read<CloseFriendsController>().loadInbox(refresh: true);
    } else if (page == 'together') {
      final state = context.read<SavedForUsController>();
      await state.load(friendId: friend, open: true, requireFriend: true);
      unavailable = state.error == null && state.collection?.friendId != friend;
    }
    if (mounted) setState(() => ready = true);
  }

  @override
  Widget build(BuildContext context) {
    final current = context.watch<AuthProvider>().dbUser?.id;
    if (owner != null &&
        current == owner &&
        friend != null &&
        item != null &&
        !unavailable) {
      if (!ready) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (page == 'recommendations') {
        return RecommendationsPage(initialId: item);
      }
      if (page == 'together') return SavedForUsPage(initialRequest: item);
      if (page == 'recap') {
        return FriendshipFilmsPage(
            owner: owner!,
            initialFriend: friend,
            recapYear: int.tryParse(widget.uri.queryParameters['year'] ?? ''));
      }
    }
    return Scaffold(
        appBar: AppBar(),
        body: Center(
            child: TextButton(
                onPressed: () => context.go('/notifications'),
                child: const Text('Return to Notifications'))));
  }
}
