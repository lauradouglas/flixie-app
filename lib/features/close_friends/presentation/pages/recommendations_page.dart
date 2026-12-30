import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import '../../models/watchlist_suggestion.dart';
import '../controllers/close_friends_controller.dart';
import '../widgets/close_friends_sheet.dart';
import '../widgets/friend_identity.dart';

class RecommendationsEntry extends StatelessWidget {
  const RecommendationsEntry(
      {super.key, this.fromFriends = false, this.compact = false});
  final bool fromFriends, compact;

  Future<void> _open(BuildContext context, CloseFriendsController state) async {
    final owner = state.owner;
    if (owner == null) return;
    state.loadInbox(refresh: true);
    final saved = await Navigator.of(context, rootNavigator: true).push<bool>(
        MaterialPageRoute(
            builder: (_) => AccountPromptGuard(
                owner: owner,
                child: RecommendationsPage(fromFriends: fromFriends))));
    if (saved == true &&
        fromFriends &&
        context.mounted &&
        state.owner == owner) {
      context.go('/watchlist');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CloseFriendsController?>();
    if (state == null || state.owner == null) return const SizedBox.shrink();
    final count = state.pending.length;
    if (fromFriends) {
      return Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
              onPressed: () => _open(context, state),
              icon: const Icon(Icons.inbox_outlined),
              label: const Text('Recommendations')));
    }
    final subtitle = state.inboxError != null
        ? 'Open to retry'
        : !state.inboxLoaded
            ? 'Checking for recommendations…'
            : count == 0
                ? 'You’re all caught up'
                : count == 1
                    ? '1 title waiting for you'
                    : '$count titles waiting for you';
    if (compact) {
      return IconButton(
        tooltip: 'Recommendations · $subtitle',
        onPressed: () => _open(context, state),
        icon: Badge.count(
            count: count,
            isLabelVisible: count > 0,
            backgroundColor: context.colors.primaryText,
            textColor: context.colors.background,
            child: Icon(
                state.inboxError == null
                    ? Icons.mail_outline_rounded
                    : Icons.error_outline_rounded,
                size: 22)),
      );
    }
    return Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Material(
            borderRadius: BorderRadius.circular(14),
            color: context.colors.surface,
            child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _open(context, state),
                child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      Icon(Icons.inbox_outlined,
                          color: context.colors.primaryText),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            const Text('Recommendations',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 3),
                            Text(subtitle,
                                style: TextStyle(
                                    color: context.colors.light, fontSize: 13)),
                          ])),
                      if (count > 0) ...[
                        const SizedBox(width: 6),
                        Badge.count(
                            count: count,
                            backgroundColor: context.colors.primaryText,
                            textColor: context.colors.background)
                      ],
                      Icon(Icons.chevron_right_rounded,
                          color: context.colors.primaryText),
                    ])))));
  }
}

class RecommendationsPage extends StatelessWidget {
  const RecommendationsPage(
      {super.key, this.fromFriends = false, this.initialId});
  final bool fromFriends;
  final String? initialId;
  @override
  Widget build(BuildContext context) {
    final state = context.watch<CloseFriendsController>();
    final items = [...state.pending];
    final index = items.indexWhere((i) => i.id == initialId);
    if (index > 0) items.insert(0, items.removeAt(index));
    return Scaffold(
        backgroundColor: context.colors.background,
        body: SafeArea(
            child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: RefreshIndicator(
                        onRefresh: () => state.loadInbox(refresh: true),
                        child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            physics: const AlwaysScrollableScrollPhysics(),
                            itemCount: 1 + items.length,
                            itemBuilder: (context, i) {
                              if (i > 0) {
                                return _SuggestionCard(items[i - 1],
                                    key: ValueKey(items[i - 1].id));
                              }
                              return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Wrap(
                                        alignment: WrapAlignment.spaceBetween,
                                        children: [
                                          TextButton.icon(
                                              onPressed: () => initialId !=
                                                          null &&
                                                      !Navigator.canPop(context)
                                                  ? context.go('/notifications')
                                                  : Navigator.pop(context),
                                              icon: const Icon(
                                                  Icons.chevron_left_rounded),
                                              label: Text(initialId != null
                                                  ? 'Notifications'
                                                  : fromFriends
                                                      ? 'Friends'
                                                      : 'Watchlist')),
                                          TextButton.icon(
                                              onPressed: () =>
                                                  showCloseFriends(context),
                                              icon: const Icon(
                                                  Icons.people_outline_rounded),
                                              label:
                                                  const Text('Close Friends')),
                                        ]),
                                    const SizedBox(height: 12),
                                    Text(
                                        MediaQuery.sizeOf(context).width - 32 <
                                                MediaQuery.textScalerOf(context)
                                                    .scale(230)
                                            ? 'From friends'
                                            : 'Recommendations',
                                        semanticsLabel: 'Recommendations',
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineMedium),
                                    const SizedBox(height: 6),
                                    Text(
                                        'Accept a title to save it to your Watchlist.',
                                        style: TextStyle(
                                            color: context.colors.light)),
                                    const SizedBox(height: 14),
                                    if (state.inboxLoading)
                                      const LinearProgressIndicator(),
                                    if (!state.inboxLoading &&
                                        state.inboxError == null &&
                                        initialId != null &&
                                        index == -1 &&
                                        items.isNotEmpty)
                                      const Text(
                                          'That recommendation is no longer pending. Your other recommendations are below.'),
                                    if (state.inboxError != null)
                                      TextButton.icon(
                                          onPressed: () =>
                                              state.loadInbox(refresh: true),
                                          icon: const Icon(Icons.refresh),
                                          label:
                                              Text('${state.inboxError} Retry'))
                                    else if (!state.inboxLoading &&
                                        items.isEmpty) ...[
                                      const SizedBox(height: 38),
                                      Icon(Icons.inbox_outlined,
                                          size: 40,
                                          color: context.colors.primaryText),
                                      const SizedBox(height: 14),
                                      Text('You’re all caught up',
                                          textAlign: TextAlign.center,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleLarge),
                                      const SizedBox(height: 8),
                                      const Text(
                                          'New recommendations from your Close Friends will appear here.',
                                          textAlign: TextAlign.center),
                                      const SizedBox(height: 12),
                                      Center(
                                          child: OutlinedButton(
                                              onPressed: () => initialId != null
                                                  ? context.go('/watchlist')
                                                  : Navigator.pop(
                                                      context, true),
                                              child: const Text(
                                                  'View Watchlist'))),
                                    ],
                                  ]);
                            }))))));
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard(this.item, {super.key});
  final WatchlistSuggestion item;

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
              label: const Text('Accept'));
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
                if (state.answering == item.id)
                  const LinearProgressIndicator()
                else if (stacked) ...[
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
