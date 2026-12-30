import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/app/theme/flixie_pill_style.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/features/close_friends/models/watchlist_suggestion.dart';
import 'package:flixie_app/features/close_friends/presentation/controllers/close_friends_controller.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/friend_identity.dart';
import 'package:flixie_app/features/social/presentation/widgets/friend_search_scope.dart';
import 'package:flixie_app/models/friendship.dart';
import '../../models/watchlist_filters.dart';
import '../controllers/watchlist_controller.dart';

typedef _Choice = ({bool allTitles, String? senderId});

class RecommendationFilterButton extends StatelessWidget {
  const RecommendationFilterButton(
      {super.key, required this.watchlist, this.draft, this.onChanged});
  final WatchlistFilters? draft;
  final ValueChanged<RecommendationFilter?>? onChanged;
  final WatchlistController watchlist;

  Future<void> _choose(
      BuildContext context, CloseFriendsController source) async {
    final owner = source.owner;
    if (owner == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final choice = await showFlixiePromptSheet<_Choice>(
        context: context,
        maxWidth: 520,
        builder: (_) => AccountPromptGuard(
            owner: owner,
            child: _SenderChoices(
                watchlist, (draft ?? watchlist.filters).recommendations)));
    if (choice == null || !context.mounted || source.owner != owner) return;
    final next = choice.allTitles
        ? null
        : RecommendationFilter(
            choice.senderId, source.recommendedTitles(choice.senderId));
    if (onChanged != null) {
      onChanged!(next);
    } else {
      watchlist.updateFilters((filters) => filters.recommendations = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final source = context.watch<CloseFriendsController>();
    if (source.owner == null) return const SizedBox.shrink();
    final filter = (draft ?? watchlist.filters).recommendations;
    final person = filter?.senderId == null
        ? null
        : source
            .recommenders(watchlist.isSaved)
            .where((p) => p.id == filter!.senderId)
            .firstOrNull;
    return FlixiePill.action(
        selected: filter != null,
        tooltip: 'Filter by who recommended a title',
        avatar: Icon(Icons.keyboard_arrow_down_rounded,
            color: filter == null
                ? context.colors.primaryText
                : FlixiePillStyle.selectedText),
        label: Text(person == null ? 'Close Friends' : 'From ${person.label}'),
        onPressed: () => _choose(context, source));
  }
}

class _SenderChoices extends StatelessWidget {
  const _SenderChoices(this.watchlist, this.selected);
  final RecommendationFilter? selected;
  final WatchlistController watchlist;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CloseFriendsController>();

    final people = state.recommenders(watchlist.isSaved);
    Widget choice(
        {String? title,
        IconData? icon,
        FriendshipUser? person,
        bool allTitles = false}) {
      final checked = allTitles
          ? selected == null
          : selected != null && selected!.senderId == person?.id;
      final check = Icon(
          checked ? Icons.check_circle_rounded : Icons.radio_button_off_rounded,
          color: checked ? context.colors.primaryText : context.colors.medium);
      return Semantics(
          button: true,
          selected: checked,
          child: InkWell(
              onTap: () => Navigator.pop<_Choice>(
                  context, (allTitles: allTitles, senderId: person?.id)),
              child: person != null
                  ? FriendIdentity(person, action: check, compactAction: true)
                  : Padding(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      child: Row(children: [
                        SizedBox(
                            width: 44,
                            child:
                                Icon(icon, color: context.colors.primaryText)),
                        const SizedBox(width: 12),
                        Expanded(
                            child: Text(title!,
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700))),
                        const SizedBox(width: 8),
                        check,
                      ]))));
    }

    Widget senders(BuildContext context, List<FriendshipUser> list) =>
        Column(children: [
          for (final (index, person) in list.indexed) ...[
            if (index > 0)
              Divider(height: 1, color: context.colors.tabBarBorder),
            choice(person: person),
          ]
        ]);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
            child: Text('Filter by friend',
                style: Theme.of(context).textTheme.headlineSmall)),
        IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
            tooltip: 'Close')
      ]),
      const SizedBox(height: 8),
      choice(
          title: 'All titles',
          icon: Icons.bookmark_border_rounded,
          allTitles: true),
      if (state.inboxError != null)
        TextButton.icon(
            onPressed: () => state.loadInbox(refresh: true),
            icon: const Icon(Icons.refresh),
            label: const Text('Couldn’t load recommendations. Retry'))
      else if (!state.inboxLoaded)
        const LinearProgressIndicator()
      else if (people.isEmpty)
        const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text(
                'When you accept a recommendation from a Close Friend, you can filter by their name here.'))
      else ...[
        Divider(height: 1, color: context.colors.tabBarBorder),
        choice(title: 'All Close Friends', icon: Icons.favorite_border_rounded),
        Divider(height: 1, color: context.colors.tabBarBorder),
        if (people.length > 6) ...[
          const SizedBox(height: 12),
          FriendSearchScope<FriendshipUser>(
              items: people, userOf: (p) => p, builder: senders)
        ] else
          senders(context, people),
      ]
    ]);
  }
}
