import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/close_friends/models/watchlist_suggestion.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/friend_identity.dart';

import '../../models/pair_collection.dart';

/// The row stays mounted while the selected pair's titles are being fetched.
class CollectionFriends extends StatefulWidget {
  const CollectionFriends({
    super.key,
    required this.friends,
    required this.selectedId,
    required this.onSelect,
  });

  final List<PairFriend> friends;
  final String? selectedId;
  final ValueChanged<String>? onSelect;

  @override
  State<CollectionFriends> createState() => _CollectionFriendsState();
}

class _CollectionFriendsState extends State<CollectionFriends> {
  final _selected = GlobalKey();

  @override
  void initState() {
    super.initState();
    _revealSelection();
  }

  @override
  void didUpdateWidget(CollectionFriends oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedId != widget.selectedId ||
        oldWidget.friends.indexWhere((f) => f.user.id == widget.selectedId) !=
            widget.friends.indexWhere((f) => f.user.id == widget.selectedId)) {
      _revealSelection();
    }
  }

  void _revealSelection() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _selected.currentContext;
      if (!mounted || target == null) return;
      // Only move the friends row. The parent owns vertical refresh and scroll.
      final position = Scrollable.of(target, axis: Axis.horizontal).position;
      position.ensureVisible(target.findRenderObject()!,
          alignment: .5,
          duration: MediaQuery.disableAnimationsOf(target)
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: Curves.easeOut);
    });
  }

  @override
  Widget build(BuildContext context) {
    final labels = <String, int>{};
    for (final pair in widget.friends) {
      final label = pair.user.label.toLowerCase();
      labels[label] = (labels[label] ?? 0) + 1;
    }
    return LayoutBuilder(builder: (context, box) {
      final maxWidth = (box.maxWidth * .6).clamp(80.0, 220.0);
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        primary: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            for (final pair in widget.friends)
              _friend(context, pair, maxWidth,
                  labels[pair.user.label.toLowerCase()]! > 1),
          ],
        ),
      );
    });
  }

  Widget _friend(
      BuildContext context, PairFriend pair, double maxWidth, bool showHandle) {
    final user = pair.user;
    final selected = user.id == widget.selectedId;
    final colors = context.colors;
    final count = pair.incoming;
    final action = widget.onSelect;
    final radius = BorderRadius.circular(14);
    return Semantics(
      key: ValueKey(user.id),
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: [
        user.label,
        '@${user.username}',
        if (count > 0) '$count ${count == 1 ? 'request' : 'requests'}',
      ].join(', '),
      child: Material(
        color: selected ? colors.surfaceElevated : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: action == null || selected ? null : () => action(user.id),
          child: ExcludeSemantics(
            child: Container(
              constraints: BoxConstraints(minWidth: 76, maxWidth: maxWidth),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Badge.count(
                    isLabelVisible: count > 0,
                    count: count,
                    backgroundColor: colors.primaryText,
                    textColor: colors.background,
                    child: FriendAvatar(user, size: 48)),
                const SizedBox(height: 4),
                Text(user.label,
                    key: selected ? _selected : null,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w600,
                        color: selected ? colors.primaryText : colors.light)),
                if (showHandle)
                  Text('@${user.username}',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: colors.light)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
