import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import '../../models/watchlist_suggestion.dart';
import '../controllers/close_friends_controller.dart';
import 'friend_identity.dart';

/// Only accepted personal suggestions count, even if the film was already saved.
class RecommendedBy extends StatelessWidget {
  const RecommendedBy({super.key, required this.titleId, this.isShow = false});
  final int titleId;
  final bool isShow;
  @override
  Widget build(BuildContext context) {
    final credits =
        context.select<CloseFriendsController?, List<WatchlistCredit>>(
            (state) => state?.credits(isShow, titleId) ?? const []);
    if (credits.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final credit in credits) ...[
        Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(children: [
              FriendAvatar(credit.sender, size: 28),
              const SizedBox(width: 7),
              Expanded(
                  child: Text('Recommended by ${credit.label}',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: context.colors.primaryText))),
            ])),
        if (credit.note case final message?)
          Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 4),
              child: Text('“$message”',
                  style: Theme.of(context).textTheme.bodyMedium)),
      ],
    ]);
  }
}
