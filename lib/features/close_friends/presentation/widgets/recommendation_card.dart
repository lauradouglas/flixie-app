import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flixie_app/features/sharing/presentation/widgets/media_share_sheet.dart';
import '../../models/watchlist_suggestion.dart';
import '../controllers/close_friends_controller.dart';
import 'friend_identity.dart';

Future<void> showInvitedRecommendation(
    BuildContext context, String owner, WatchlistSuggestion item) async {
  await showMediaShareSheet<void>(
      context: context,
      builder: (sheet) => AccountPromptGuard(
          owner: owner,
          child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      Expanded(
                          child: Text('You’re now Close Friends',
                              style: Theme.of(sheet).textTheme.titleLarge)),
                      IconButton(
                          tooltip: 'Close',
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(sheet)),
                    ]),
                    const SizedBox(height: 8),
                    Consumer<CloseFriendsController>(
                        builder: (context, state, _) {
                      final pick = state.pending
                          .where((p) =>
                              p.id == item.id && p.sender.id == item.sender.id)
                          .firstOrNull;
                      if (pick == null) {
                        return const Text(
                            'This recommendation is no longer pending.');
                      }
                      return RecommendationCard(pick, fromInvite: true);
                    }),
                  ]))));
}

class RecommendationCard extends StatelessWidget {
  const RecommendationCard(this.item, {super.key, this.fromInvite = false});
  final WatchlistSuggestion item;
  final bool fromInvite;

  String _time() {
    final sent = item.sentAt.toLocal();
    final age = DateTime.now().difference(sent);
    if (age.inMinutes < 1) return 'Just now';
    if (age.inHours < 1) return '${age.inMinutes} min ago';
    if (age.inHours < 24) return '${age.inHours}h ago';
    if (age.inDays == 1) return 'Yesterday';
    return DateFormat.yMMMd().format(sent);
  }

  Future<void> _answer(BuildContext context, bool accept) async {
    final state = context.read<CloseFriendsController>();
    final owner = state.owner;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final message = await state.decide(item, accept);
      if (message != null && owner == state.owner && messenger.mounted) {
        if (fromInvite &&
            context.mounted &&
            ModalRoute.of(context)?.isCurrent == true) {
          Navigator.pop(context);
        }
        messenger.showFlixieToast(
            FlixieToast(type: FlixieToastType.info, content: Text(message)));
      }
    } catch (_) {
      if (owner == state.owner && messenger.mounted) {
        messenger.showFlixieToast(FlixieToast(
            type: FlixieToastType.error,
            content: const Text('Couldn’t save your answer. Try again.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CloseFriendsController>();
    final busy = state.answering != null || state.changing != null;
    final m = item.title;
    final info = [
      item.isShow ? 'TV show' : 'Film',
      if (m.releaseDate?.isNotEmpty == true) m.releaseDate!.split('-').first,
      ...m.genres.take(2)
    ].join(' · ');
    return Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(16)),
        child: LayoutBuilder(builder: (context, box) {
          final stacked =
              box.maxWidth < MediaQuery.textScalerOf(context).scale(270);
          final decline = FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: context.colors.surfaceElevated,
                  foregroundColor: context.colors.textPrimary),
              onPressed: busy ? null : () => _answer(context, false),
              child: const Text('Decline'));
          final accept = FilledButton.icon(
              onPressed: busy ? null : () => _answer(context, true),
              icon: const Icon(Icons.bookmark_add_outlined, size: 19),
              label: Text(fromInvite ? 'Accept & add to Watchlist' : 'Accept',
                  textAlign: TextAlign.center));
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  FriendAvatar(item.sender, size: 34),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          alignment: WrapAlignment.spaceBetween,
                          spacing: 8,
                          children: [
                        Text.rich(TextSpan(children: [
                          TextSpan(
                              text: item.sender.label,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 15)),
                          TextSpan(
                              text: ' recommends',
                              style: TextStyle(color: context.colors.light)),
                        ])),
                        Text(_time(),
                            style: TextStyle(
                                color: context.colors.light, fontSize: 12)),
                      ]))
                ]),
                const SizedBox(height: 14),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(
                      width: stacked ? 64 : 86,
                      child: AspectRatio(
                          aspectRatio: 2 / 3,
                          child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: m.posterPath?.isNotEmpty == true
                                  ? CachedNetworkImage(
                                      imageUrl:
                                          'https://image.tmdb.org/t/p/w342${m.posterPath}',
                                      fit: BoxFit.contain,
                                      errorWidget: (_, __, ___) =>
                                          const Icon(Icons.image_outlined))
                                  : const Icon(Icons.image_outlined)))),
                  const SizedBox(width: 14),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(m.title,
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 5),
                        Text(info,
                            style: TextStyle(
                                fontSize: 13, color: context.colors.light)),
                        if (!stacked && item.note != null) ...[
                          const SizedBox(height: 10),
                          Text('“${item.note}”')
                        ],
                      ])),
                ]),
                if (stacked && item.note != null) ...[
                  const SizedBox(height: 12),
                  Text('“${item.note}”')
                ],
                const SizedBox(height: 16),
                Text(
                    '${item.sender.label} will be notified whether you accept or decline.',
                    style: TextStyle(color: context.colors.light)),
                if (fromInvite)
                  const Text('Declining won’t change your friendship.'),
                const SizedBox(height: 12),
                if (state.answering == item.id)
                  const LinearProgressIndicator()
                else if (stacked || fromInvite) ...[
                  accept,
                  const SizedBox(height: 8),
                  decline
                ] else
                  Row(children: [
                    Expanded(flex: 5, child: decline),
                    const SizedBox(width: 10),
                    Expanded(flex: 6, child: accept)
                  ]),
              ]);
        }));
  }
}
