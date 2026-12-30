import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import 'package:flixie_app/core/widgets/flixie_wordmark.dart';
import 'package:flixie_app/features/close_friends/models/watchlist_suggestion.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/close_friends_sheet.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/friend_identity.dart';
import 'package:flixie_app/models/friendship.dart';
import '../../models/pair_collection.dart';
import '../controllers/saved_for_us_controller.dart';
import '../pair_actions.dart';
import '../widgets/pair_widgets.dart';
import '../widgets/save_for_us_sheet.dart';

void openPairCollection(BuildContext context, {String? friendId}) {
  final c = context.read<SavedForUsController>();
  final owner = c.owner;
  if (owner == null) return;
  c.load(open: true, friendId: friendId);
  if (context.widget is SavedForUsPage ||
      context.findAncestorWidgetOfExactType<SavedForUsPage>() != null) {
    return;
  }
  Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
      builder: (_) =>
          AccountPromptGuard(owner: owner, child: const SavedForUsPage())));
}

class SavedForUsEntry extends StatelessWidget {
  const SavedForUsEntry({super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.watch<SavedForUsController?>();
    final owner = c?.owner;
    if (owner == null || c == null) return const SizedBox.shrink();
    final friend = c.friends.where((f) => f.incoming > 0).firstOrNull ??
        c.selected ??
        c.friends.firstOrNull;
    final count = c.count;
    return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Material(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () =>
                    openPairCollection(context, friendId: friend?.user.id),
                child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      if (friend != null)
                        PairAvatars(friend.user, size: 32)
                      else
                        Icon(Icons.bookmarks_outlined,
                            color: context.colors.primaryText),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            const Text('Saved for us',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w800)),
                            Text(
                                c.error != null
                                    ? 'Open to retry'
                                    : count > 0
                                        ? count == 1
                                            ? '1 request waiting for you'
                                            : '$count requests waiting for you'
                                        : friend == null
                                            ? 'Choose a Close Friend to watch with'
                                            : 'You & ${friend.user.label}',
                                style: TextStyle(
                                    fontSize: 13, color: context.colors.light))
                          ])),
                      if (count > 0)
                        Badge.count(
                            count: count,
                            backgroundColor: context.colors.primaryText,
                            textColor: context.colors.background),
                      Icon(Icons.chevron_right_rounded,
                          color: context.colors.primaryText)
                    ])))));
  }
}

String _date(PairTitle item) =>
    DateFormat('d MMM yyyy').format(item.watchedOn!);
String _description(PairTitle item, SavedForUsController state) {
  final friend = state.selected!.user.label;
  if (item.watchedOn != null) return _date(item);
  return switch (item.group) {
    PairGroup.both => 'On both Watchlists',
    PairGroup.one => item.watchedBy == state.owner
        ? 'You watched this'
        : '$friend watched this',
    PairGroup.agreed => 'You both said yes',
    _ => ''
  };
}

class SavedForUsPage extends StatefulWidget {
  const SavedForUsPage({super.key, this.initialRequest});
  final String? initialRequest;
  @override
  State<SavedForUsPage> createState() => _SavedForUsPageState();
}

class _SavedForUsPageState extends State<SavedForUsPage>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState status) {
    if (status == AppLifecycleState.resumed) {
      context.read<SavedForUsController>().load(open: true);
    }
  }

  Future<void> _switch(SavedForUsController c) async {
    final id = await pairSheet<String>(
        context,
        c.owner!,
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const PairHeading('Your collections'),
          for (final (i, pair) in c.friends.indexed) ...[
            if (i > 0) const Divider(height: 1),
            InkWell(
                onTap: () => Navigator.pop(context, pair.user.id),
                child: FriendIdentity(pair.user,
                    compactAction: true,
                    action: pair.incoming > 0
                        ? Badge.count(count: pair.incoming)
                        : Icon(pair == c.selected
                            ? Icons.check_circle
                            : Icons.chevron_right)))
          ],
          const SizedBox(height: 14),
          const Text('You’ll see a collection once you’re Close Friends.')
        ]));
    if (mounted && id != null) await c.load(friendId: id, open: true);
  }

  Future<void> _sharing(SavedForUsController c) async {
    final friend = c.selected!.user;
    final enabled = c.collection!.sharing;
    final yes = await pairSheet<bool>(
        context,
        c.owner!,
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const PairHeading('Matching Watchlists'),
          Text(
              'When matching is on for you and ${friend.label}, you’ll see titles you both saved and when one of you has watched something on the other’s list.'),
          const SizedBox(height: 12),
          const Text(
              'Your other titles, ratings and diary notes stay private. Turning this off keeps your agreed titles and shared history.'),
          const SizedBox(height: 16),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(enabled ? 'Stop sharing matches' : 'Share matches')),
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'))
        ]));
    if (!mounted || yes != true || c.selected?.user.id != friend.id) return;
    final failure =
        await c.change(friend.id, () => c.service.sharing(friend.id, !enabled));
    if (mounted && failure != null) pairNotice(context, failure, error: true);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SavedForUsController>();
    final collection = c.collection;
    final user = c.selected?.user;
    final enabled = !c.loading && !c.busy;
    return Scaffold(
        backgroundColor: context.colors.background,
        appBar: AppBar(
            automaticallyImplyLeading: false,
            titleSpacing: 8,
            title: TextButton.icon(
                icon: const Icon(Icons.chevron_left),
                label: Text(widget.initialRequest == null
                    ? 'Watchlist'
                    : 'Notifications'),
                onPressed: () => Navigator.pop(context)),
            actions: const [
              Padding(
                  padding: EdgeInsets.only(right: 16),
                  child: FlixieWordmark(fontSize: 22))
            ]),
        body: SafeArea(
            child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 650),
                    child: RefreshIndicator(
                        onRefresh: () => c.load(open: true),
                        child: ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(18, 14, 18, 32),
                            children: [
                              if (c.loading || c.busy)
                                const LinearProgressIndicator(),
                              if (c.error != null) ...[
                                Text(c.error!),
                                TextButton(
                                    onPressed: () => c.load(open: true),
                                    child: const Text('Retry'))
                              ] else if (user == null ||
                                  collection == null) ...[
                                if (!c.loading) ...[
                                  const SizedBox(height: 20),
                                  const Text(
                                      'Once you’re Close Friends, you can save titles to watch together.',
                                      textAlign: TextAlign.center),
                                  TextButton(
                                      onPressed: () async {
                                        await showCloseFriends(context);
                                        if (mounted) await c.load(open: true);
                                      },
                                      child:
                                          const Text('Manage Close Friends')),
                                ]
                              ] else ...[
                                Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      TextButton(
                                          onPressed:
                                              enabled ? () => _switch(c) : null,
                                          style: TextButton.styleFrom(
                                              padding: EdgeInsets.zero),
                                          child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Flexible(
                                                    child: Text(
                                                        'You & ${user.label}',
                                                        style: Theme.of(context)
                                                            .textTheme
                                                            .titleLarge
                                                            ?.copyWith(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w800))),
                                                const Icon(Icons.expand_more)
                                              ])),
                                      TextButton.icon(
                                          onPressed: enabled
                                              ? () => chooseSavedTitle(context)
                                              : null,
                                          icon: const Icon(Icons.add, size: 18),
                                          label: const Text('Save for us')),
                                      TextButton.icon(
                                          onPressed: enabled
                                              ? () => _sharing(c)
                                              : null,
                                          icon: const Icon(Icons.people_outline,
                                              size: 18),
                                          label: Text(collection.matches
                                              ? 'Matching on'
                                              : collection.sharing
                                                  ? 'Matching pending'
                                                  : 'Matching off')),
                                    ]),
                                if (c.count > c.selected!.incoming)
                                  TextButton(
                                      onPressed: () => _switch(c),
                                      child: const Text(
                                          'View requests from other friends')),
                                const SizedBox(height: 8),
                                for (final invite in [
                                  ...collection.pending.where((r) =>
                                      r.requestId == widget.initialRequest),
                                  ...collection.pending.where((r) =>
                                      r.requestId != widget.initialRequest)
                                ])
                                  _Pending(invite, user),
                                for (final group in PairGroup.values)
                                  if (collection.inGroup(group).isNotEmpty)
                                    _SharedTitles(c, group),
                                if (collection.items.isEmpty &&
                                    collection.pending.isEmpty)
                                  const Padding(
                                      padding:
                                          EdgeInsets.symmetric(vertical: 22),
                                      child: Text(
                                          'Choose Save for us to suggest a title from your Watchlist.')),
                              ]
                            ]))))));
  }
}

class _SharedTitles extends StatelessWidget {
  const _SharedTitles(this.state, this.group);
  final SavedForUsController state;
  final PairGroup group;

  @override
  Widget build(BuildContext context) {
    final collection = state.collection!;
    final titles = collection.inGroup(group);
    final agreed = group == PairGroup.agreed;
    final title = switch (group) {
      PairGroup.agreed => 'You both said yes',
      PairGroup.both => 'On both Watchlists',
      PairGroup.one => 'One of you has watched',
      PairGroup.together => 'Watched together',
    };
    return Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 12),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(title,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontSize: 17, fontWeight: FontWeight.w800)),
                if (titles.length > 3)
                  TextButton(
                      onPressed: () => _group(context, group),
                      child: Text('See all ${titles.length}')),
              ]),
          for (final (i, item) in titles.take(3).indexed) ...[
            if (i > 0) Divider(height: 1, color: context.colors.tabBarBorder),
            Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(children: [
                  InkWell(
                      onTap: () => _openTitle(context, item),
                      child: PairPoster(item.media, width: 60)),
                  const SizedBox(width: 14),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        InkWell(
                            onTap: () => _actions(context, item),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.media.name,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                              fontWeight: FontWeight.w800)),
                                  Text(
                                      [
                                        if (item.media.releaseDate
                                                ?.isNotEmpty ==
                                            true)
                                          item.media.releaseDate!
                                              .split('-')
                                              .first,
                                        item.media.isShow ? 'TV show' : 'Film'
                                      ].join(' · '),
                                      style: TextStyle(
                                          color: context.colors.light,
                                          fontSize: 13)),
                                  if (!agreed && group != PairGroup.both)
                                    Text(
                                        group == PairGroup.one
                                            ? '${item.watchedBy == state.owner ? 'You' : state.selected!.user.label} watched ${item.media.name}'
                                            : _date(item),
                                        style: TextStyle(
                                            color: context.colors.light,
                                            fontSize: 13)),
                                ])),
                        if (agreed)
                          TextButton(
                              style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero),
                              onPressed: () => collection.waiting(item.media)
                                  ? _viewRequest(context, item)
                                  : openPairPlan(context, item),
                              child: Text(collection.waiting(item.media)
                                  ? 'View request'
                                  : item.planAction))
                      ])),
                  IconButton(
                      tooltip: 'Shared actions for ${item.media.name}',
                      onPressed: () => _actions(context, item),
                      icon: const Icon(Icons.more_horiz)),
                ])),
          ]
        ]));
  }
}

class _Pending extends StatelessWidget {
  const _Pending(this.item, this.peer, {this.inSheet = false});
  final bool inSheet;
  final PairTitle item;
  final FriendshipUser peer;

  Future<void> _answer(BuildContext context, String decision) async {
    final c = context.read<SavedForUsController>();
    final error = await c.change(
        peer.id, () => c.service.answer(peer.id, item.requestId!, decision));
    if (!context.mounted) return;
    if (inSheet && error == null && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context);
    } else if (error != null) {
      pairNotice(context, error, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SavedForUsController>();
    final busy = c.loading || c.busy;
    final log = item.watchedOn != null;
    return Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(16)),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            FriendAvatar(peer, size: 34),
            const SizedBox(width: 9),
            Expanded(
                child: Text(
                    item.mine
                        ? 'Waiting for ${peer.label} to ${log ? 'confirm your watch on ${_date(item)}' : 'reply'}'
                        : log
                            ? 'Did you watch this with ${peer.label} on ${_date(item)}?'
                            : '${peer.label} wants to watch this with you.',
                    style: const TextStyle(fontWeight: FontWeight.w800)))
          ]),
          PairMediaRow(item.media,
              width: 64, onTap: () => _openTitle(context, item)),
          if (item.note != null)
            Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text('“${item.note}”')),
          if (item.mine)
            TextButton(
                onPressed: busy ? null : () => _answer(context, 'cancel'),
                child: const Text('Cancel request'))
          else ...[
            Text(
                log
                    ? 'Confirm to add this date to your shared history. Your diary won’t change.'
                    : 'Accept to add this to Saved for us. Your own Watchlist won’t change.',
                style: TextStyle(color: context.colors.light)),
            const SizedBox(height: 12),
            Wrap(
                alignment: WrapAlignment.end,
                spacing: 12,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                      onPressed:
                          busy ? null : () => _answer(context, 'decline'),
                      child: Text(log ? 'No' : 'Decline')),
                  FilledButton.icon(
                      onPressed: busy ? null : () => _answer(context, 'accept'),
                      icon: const Icon(Icons.check, size: 18),
                      label: Text(log ? 'Confirm' : 'Accept'))
                ])
          ]
        ]));
  }
}

Future<void> _viewRequest(BuildContext context, PairTitle item) async {
  final c = context.read<SavedForUsController>();
  final owner = c.owner, peer = c.selected?.user;
  if (owner == null || peer == null) return;
  await pairSheet<void>(context, owner, Builder(builder: (context) {
    final state = context.watch<SavedForUsController>();
    final request = state.collection?.pending
        .where((p) => p.media.homeKey == item.media.homeKey)
        .firstOrNull;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const PairHeading('Request'),
      if (request != null && state.selected?.user.id == peer.id)
        _Pending(request, peer, inSheet: true)
      else
        const Text('This request is no longer pending.')
    ]);
  }));
}

Future<void> _openTitle(BuildContext context, PairTitle item) async {
  final c = context.read<SavedForUsController>();
  final owner = c.owner;
  await GoRouter.maybeOf(context)
      ?.push('/${item.media.isShow ? 'shows' : 'movies'}/${item.media.id}');
  if (context.mounted && owner == c.owner) await c.load(open: true);
}

void _group(BuildContext context, PairGroup group) {
  final c = context.read<SavedForUsController>();
  final peer = c.selected!.user.id;
  pairSheet<void>(context, c.owner!,
      Consumer<SavedForUsController>(builder: (context, state, _) {
    final collection = state.collection;
    if (collection == null || collection.friendId != peer) {
      return const Text('This collection has changed.');
    }
    final rows = collection.inGroup(group);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PairHeading(group.label),
      Text(switch (group) {
        PairGroup.both => 'You each saved these titles independently.',
        PairGroup.agreed => 'You agreed to watch these together.',
        PairGroup.one => 'Only one of you has seen each of these titles.',
        PairGroup.together => 'You both confirmed these watches.',
      }),
      if (rows.isEmpty)
        const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('Nothing here yet.')),
      for (final (i, item) in rows.indexed) ...[
        if (i > 0) const Divider(height: 1),
        PairMediaRow(item.media,
            subtitle: _description(item, state),
            onTap: () => _actions(context, item))
      ]
    ]);
  }));
}

Future<void> _actions(BuildContext context, PairTitle item) async {
  final c = context.read<SavedForUsController>();
  final peer = c.selected!.user.id;
  final waiting = c.collection!.waiting(item.media);
  final action =
      await pairSheet<String>(context, c.owner!, Builder(builder: (sheet) {
    final state = sheet.watch<SavedForUsController>();
    if (state.selected?.user.id != peer ||
        !state.collection!.inGroup(item.group!).any((i) =>
            i.media.homeKey == item.media.homeKey &&
            i.watchedOn == item.watchedOn)) {
      return const PairHeading('This collection has changed.');
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PairHeading(item.media.name),
      PairMediaRow(item.media,
          subtitle: _description(item, c),
          onTap: () => Navigator.pop(sheet, 'details')),
      if (item.note != null)
        Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text('“${item.note}”')),
      if (!waiting && item.group == PairGroup.both)
        FilledButton(
            onPressed: () => Navigator.pop(sheet, 'invite'),
            child: const Text('Save this for us')),
      OutlinedButton.icon(
          onPressed: () => Navigator.pop(sheet, 'plan'),
          icon: const Icon(Icons.calendar_month),
          label: Text(item.planAction)),
      if (!waiting)
        TextButton(
            onPressed: () => Navigator.pop(sheet, 'log'),
            child: Text(item.group == PairGroup.together
                ? 'Log another watch'
                : 'Log a watch'))
      else
        TextButton(
            onPressed: () => Navigator.pop(sheet, 'request'),
            child: const Text('View request'))
    ]);
  }));
  if (!context.mounted || c.selected?.user.id != peer) return;
  switch (action) {
    case 'request':
      await _viewRequest(context, item);
    case 'invite':
      await showSaveForUs(context, item.media, friendId: peer);
    case 'plan':
      await openPairPlan(context, item);
    case 'log':
      await logPairWatch(context, item.media);
    case 'details':
      await _openTitle(context, item);
  }
}
