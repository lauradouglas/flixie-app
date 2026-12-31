import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import '../controllers/close_friends_controller.dart';
import '../widgets/close_friends_sheet.dart';
import '../widgets/recommendation_card.dart';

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
    if (fromFriends && !compact) {
      return TextButton(
          style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              minimumSize: const Size(44, 44)),
          onPressed: () => _open(context, state),
          child: Wrap(
              spacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Recommendations',
                    style:
                        TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                if (count > 0)
                  Badge.count(
                      count: count,
                      backgroundColor: context.colors.primaryText,
                      textColor: context.colors.background),
              ]));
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
                    ? (fromFriends
                        ? Icons.inbox_outlined
                        : Icons.mail_outline_rounded)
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
                                return RecommendationCard(items[i - 1],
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
