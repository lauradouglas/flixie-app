import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'pick_group_viewer_row.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/models/group_member.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import '../models/pick_for_us_result.dart';
import '../domain/group_availability.dart';

class PickGroupAvailability extends StatefulWidget {
  const PickGroupAvailability(
      {super.key,
      required this.viewers,
      required this.groupName,
      required this.userId,
      required this.loadMembers,
      this.rule,
      this.loadProviderLogos});
  final List<PickViewerAvailability> viewers;
  final String groupName, userId;
  final String? rule;
  final Future<Map<int, String>> Function()? loadProviderLogos;
  final Future<List<GroupMember>> Function() loadMembers;
  @override
  State<PickGroupAvailability> createState() => _PickGroupAvailabilityState();
}

class _PickGroupAvailabilityState extends State<PickGroupAvailability> {
  Future<List<GroupMember>>? _members;
  Future<Map<int, String>>? _logos;
  Future<void> _open() async {
    await showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        showDragHandle: true,
        backgroundColor: context.colors.surface,
        builder: (_) => PickGroupAvailabilitySheet(
            viewers: widget.viewers,
            groupName: widget.groupName,
            userId: widget.userId,
            members: _members ??= widget.loadMembers(),
            providerLogos: _logos ??= (widget.loadProviderLogos?.call() ??
                    Future.value(<int, String>{}))
                .catchError((_) => <int, String>{}),
            onRetry: () {
              final next = widget.loadMembers();
              next.ignore();
              return _members = next;
            }));
  }

  @override
  Widget build(BuildContext context) {
    final groups = groupPickOffers(widget.viewers);
    final allAccess = widget.viewers.every(pickViewerHasAccess);
    return Container(
        margin: const EdgeInsets.only(top: 16),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
        decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: context.colors.tabBarBorder)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Viewing options',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(
                        color: const Color(0xffb694f5).withValues(alpha: .16),
                        borderRadius: BorderRadius.circular(8)),
                    child: Text(pickGroupCheckLabel(widget.viewers),
                        style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xffb694f5),
                            fontWeight: FontWeight.w600))),
              ]),
          const SizedBox(height: 8),
          Text(
              widget.rule == 'any_participant'
                  ? 'Access found on a participating viewer’s saved service.'
                  : allAccess && widget.rule == 'common_provider'
                      ? 'A shared service in every viewer’s country.'
                      : 'See each person’s checked viewing options below.',
              style: TextStyle(
                  fontSize: 14, height: 1.5, color: context.colors.medium)),
          for (final group in groups.take(2))
            Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.live_tv_outlined,
                          size: 22, color: Color(0xffb694f5)),
                      const SizedBox(width: 10),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(group.offer.label,
                                style: const TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 3),
                            Text(
                                '${group.viewers.length} ${group.viewers.length == 1 ? 'person' : 'people'} · ${(group.regions.toList()..sort()).join(' & ')}',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: context.colors.medium)),
                          ])),
                    ])),
          if (groups.length > 2)
            Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('+${groups.length - 2} more services',
                    style: const TextStyle(fontSize: 12))),
          const Padding(
              padding: EdgeInsets.only(top: 12), child: Divider(height: 1)),
          TextButton(
              onPressed: _open,
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              child: Row(children: [
                Expanded(
                    child: Text('View everyone (${widget.viewers.length})',
                        style: const TextStyle(fontSize: 14))),
                const Icon(Icons.chevron_right, size: 20)
              ])),
        ]));
  }
}

class PickGroupAvailabilitySheet extends StatefulWidget {
  const PickGroupAvailabilitySheet(
      {super.key,
      required this.viewers,
      required this.groupName,
      required this.userId,
      required this.members,
      required this.onRetry,
      this.providerLogos});
  final List<PickViewerAvailability> viewers;
  final String groupName, userId;
  final Future<List<GroupMember>> members;
  final Future<Map<int, String>>? providerLogos;
  final Future<List<GroupMember>> Function() onRetry;
  @override
  State<PickGroupAvailabilitySheet> createState() =>
      _PickGroupAvailabilitySheetState();
}

class _PickGroupAvailabilitySheetState
    extends State<PickGroupAvailabilitySheet> {
  late Future<List<GroupMember>> _members = widget.members;
  String _query = '';
  String? _region;
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider?>();
    if (auth != null && auth.dbUser?.id != widget.userId) {
      return const Padding(
          padding: EdgeInsets.all(24),
          child: Text('Your account changed. Close this sheet to continue.'));
    }
    return SizedBox(
        height: MediaQuery.sizeOf(context).height * .8,
        child: FutureBuilder<List<GroupMember>>(
            future: _members,
            builder: (context, snapshot) {
              final members = {
                for (final member in snapshot.data ?? <GroupMember>[])
                  member.memberId: member
              };
              String name(PickViewerAvailability viewer) => viewer.userId ==
                      widget.userId
                  ? 'You'
                  : members[viewer.userId]?.username?.trim().isNotEmpty == true
                      ? members[viewer.userId]!.username!
                      : 'Group member';
              final visible = widget.viewers
                  .where((viewer) =>
                      (_region == null || viewer.region == _region) &&
                      name(viewer)
                          .toLowerCase()
                          .contains(_query.trim().toLowerCase()))
                  .toList()
                ..sort((a, b) {
                  final access = (pickViewerHasAccess(a) ? 1 : 0)
                      .compareTo(pickViewerHasAccess(b) ? 1 : 0);
                  if (access != 0) return access;
                  if (a.userId == widget.userId) return -1;
                  if (b.userId == widget.userId) return 1;
                  return name(a).compareTo(name(b));
                });
              final regions = widget.viewers
                  .map((v) => v.region)
                  .whereType<String>()
                  .toSet()
                  .toList()
                ..sort();
              return Column(children: [
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(children: [
                      const Expanded(
                          child: Text('Everyone’s viewing options',
                              style: TextStyle(
                                  fontSize: 22, fontWeight: FontWeight.w800))),
                      IconButton(
                          tooltip: 'Close viewing options',
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close)),
                    ])),
                Expanded(
                    child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  '${widget.groupName} · ${widget.viewers.length} people',
                                  style: TextStyle(
                                      fontSize: 14,
                                      color: context.colors.medium)),
                              const SizedBox(height: 12),
                              Wrap(spacing: 8, runSpacing: 8, children: [
                                FlixiePill.choice(
                                    label: Text('All ${widget.viewers.length}'),
                                    showCheckmark: false,
                                    theme: ChipThemeData(
                                        selectedColor: const Color(0xffb694f5),
                                        labelStyle: TextStyle(
                                            fontSize: 13,
                                            color: _region == null
                                                ? const Color(0xff181323)
                                                : Theme.of(context)
                                                    .colorScheme
                                                    .onSurface)),
                                    selected: _region == null,
                                    onSelected: (_) =>
                                        setState(() => _region = null)),
                                for (final region in regions)
                                  FlixiePill.choice(
                                      label: Text(
                                          '${pickRegionLabel(region)} ${widget.viewers.where((v) => v.region == region).length}'),
                                      showCheckmark: false,
                                      theme: ChipThemeData(
                                          selectedColor:
                                              const Color(0xffb694f5),
                                          labelStyle: TextStyle(
                                              fontSize: 13,
                                              color: _region == region
                                                  ? const Color(0xff181323)
                                                  : Theme.of(context)
                                                      .colorScheme
                                                      .onSurface)),
                                      selected: _region == region,
                                      onSelected: (_) =>
                                          setState(() => _region = region)),
                              ]),
                              const SizedBox(height: 12),
                              TextField(
                                  decoration: InputDecoration(
                                      hintText: 'Find someone',
                                      prefixIcon: const Icon(Icons.search),
                                      enabledBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          borderSide: BorderSide(
                                              color:
                                                  context.colors.tabBarBorder)),
                                      focusedBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          borderSide: const BorderSide(
                                              color: Color(0xff96bdf3)))),
                                  onChanged: (value) =>
                                      setState(() => _query = value)),
                              if (snapshot.connectionState !=
                                  ConnectionState.done)
                                const Padding(
                                    padding: EdgeInsets.only(top: 12),
                                    child: LinearProgressIndicator()),
                              if (snapshot.hasError) ...[
                                const SizedBox(height: 12),
                                const Text(
                                    'Names and avatars couldn’t load. Viewing checks are still shown.',
                                    style: TextStyle(fontSize: 14)),
                                TextButton(
                                    onPressed: () {
                                      final next = widget.onRetry();
                                      setState(() {
                                        _members = next;
                                      });
                                    },
                                    child: const Text('Retry names')),
                              ],
                              const SizedBox(height: 12),
                              if (visible.isEmpty)
                                const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 16),
                                    child:
                                        Text('No people match your search.')),
                              if (snapshot.connectionState ==
                                  ConnectionState.done)
                                for (final viewer in visible)
                                  PickGroupViewerRow(
                                      viewer: viewer,
                                      providerLogos: widget.providerLogos,
                                      name: name(viewer),
                                      avatar: members[viewer.userId] != null ||
                                              (viewer.userId == widget.userId &&
                                                  auth?.dbUser != null)
                                          ? ProfileAvatarView(
                                              avatar: members[viewer.userId]
                                                      ?.avatar ??
                                                  (viewer.userId == widget.userId
                                                      ? auth?.dbUser?.avatar
                                                      : null),
                                              profileBadges: members[viewer.userId]
                                                      ?.profileBadges ??
                                                  (viewer.userId == widget.userId
                                                      ? auth?.dbUser?.profileBadges ??
                                                          []
                                                      : []),
                                              fallbackText: name(viewer),
                                              fallbackColor:
                                                  FlixieColors.primary,
                                              size: 36)
                                          : const SizedBox(
                                              width: 36,
                                              height: 36,
                                              child: Icon(Icons.person_outline))),
                              const SizedBox(height: 8),
                              Text(
                                  '${widget.viewers.where(pickViewerHasAccess).length} of ${widget.viewers.length} have a viewing option',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: widget.viewers
                                              .every(pickViewerHasAccess)
                                          ? pickAccessMint
                                          : pickCheckAmber)),
                            ]))),
                Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                            style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 48),
                                backgroundColor: const Color(0xffb694f5),
                                foregroundColor: const Color(0xff181323)),
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Done')))),
              ]);
            }));
  }
}
