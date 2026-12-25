import 'dart:math' as math;

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

const _home = (label: 'Home', icon: Icons.home_outlined);
const _search = (label: 'Search', icon: Icons.search);
const _tabs = [
  _home,
  _search,
  (label: 'Watchlist', icon: Icons.bookmark_outline),
  (label: 'Social', icon: Icons.people_outline),
  (label: 'Profile', icon: Icons.person_outline),
];
const _guestTabs = [_home, _search, (label: 'You', icon: Icons.person_outline)];

/// Used on Android, older iPhones and when the fixed UIKit titles cannot fit.
class FlixiePhoneNavigation extends StatelessWidget {
  const FlixiePhoneNavigation({
    super.key,
    required this.selectedIndex,
    required this.guest,
    required this.unread,
    required this.onSelected,
  });

  final int selectedIndex;
  final bool guest;
  final int unread;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final tabs = guest ? _guestTabs : _tabs;
    final colors = context.colors;
    final style = DefaultTextStyle.of(context).style.copyWith(
          fontSize: 12,
          fontWeight: MediaQuery.boldTextOf(context)
              ? FontWeight.bold
              : FontWeight.w500,
          color: colors.light,
        );
    final selectedStyle = style.copyWith(
      fontWeight: FontWeight.bold,
      color: colors.textPrimary,
    );
    // Reserve both weights before laying out the row. Selecting a tab must
    // never move its neighbours or switch to a different layout.
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
    );
    double labelWidth(String label, TextStyle textStyle) {
      painter.text = TextSpan(text: label, style: textStyle);
      painter.layout();
      return painter.width.ceilToDouble();
    }

    final minimums = [
      for (final tab in tabs)
        math.max(
            kMinInteractiveDimension,
            math.max(labelWidth(tab.label, style),
                    labelWidth(tab.label, selectedStyle)) +
                10),
    ];
    painter.dispose();
    final requiredWidth = minimums.reduce((a, b) => a + b);
    final minRow = tabs.length * kMinInteractiveDimension;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 8),
        child: LayoutBuilder(builder: (context, constraints) {
          // Keep the usual 20px gutters and 4px capsule inset whenever possible.
          // On narrow screens only borrow as much margin as the labels need.
          final available =
              math.max(minRow, math.min(412.0, constraints.maxWidth - 24));
          final labelled = requiredWidth <= available;
          final rowWidth = math.min(
              available,
              math.max(constraints.maxWidth - 48,
                  labelled ? requiredWidth + 12 : minRow));
          final widths = labelled
              ? _tabWidths(rowWidth, minimums)
              : List.filled(tabs.length, rowWidth / tabs.length);
          final row = Row(mainAxisSize: MainAxisSize.min, children: [
            for (final (i, tab) in tabs.indexed)
              SizedBox(
                width: widths[i],
                child: _PhoneTab(
                  icon: selectedIndex == i && tab.icon == Icons.bookmark_outline
                      ? Icons.bookmark
                      : tab.icon,
                  label: tab.label,
                  showLabel: labelled,
                  selected: selectedIndex == i,
                  style: selectedIndex == i ? selectedStyle : style,
                  unread: tab.icon == Icons.people_outline ? unread : 0,
                  onTap: () => onSelected(i),
                ),
              ),
          ]);
          return Align(
            heightFactor: 1,
            child: Container(
              width: rowWidth + 8,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: colors.tabBarBackground.withValues(alpha: .98),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (rowWidth + 8 > constraints.maxWidth)
                  SingleChildScrollView(
                      scrollDirection: Axis.horizontal, child: row)
                else
                  row,
                if (!labelled &&
                    selectedIndex >= 0 &&
                    selectedIndex < tabs.length)
                  ExcludeSemantics(
                      child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
                    child: Text(tabs[selectedIndex].label,
                        textAlign: TextAlign.center, style: selectedStyle),
                  )),
              ]),
            ),
          );
        }),
      ),
    );
  }
}

/// Keep equal widths until a label needs more than its share. Allocate the
/// longest labels first and split the space left equally among shorter ones.
List<double> _tabWidths(double width, List<double> minimums) {
  final order = List.generate(minimums.length, (i) => i)
    ..sort((a, b) => minimums[b].compareTo(minimums[a]));
  final widths = List.filled(order.length, 0.0);
  for (final (rank, i) in order.indexed) {
    widths[i] = math.max(minimums[i], width / (order.length - rank));
    width -= widths[i];
  }
  return widths;
}

class _PhoneTab extends StatelessWidget {
  const _PhoneTab({
    required this.label,
    required this.icon,
    required this.style,
    required this.showLabel,
    required this.selected,
    required this.unread,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final TextStyle style;
  final bool showLabel;
  final bool selected;
  final int unread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final button = InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: showLabel ? 6 : 8),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: selected ? context.colors.surfaceElevated : null,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Badge(
              isLabelVisible: unread > 0,
              backgroundColor: FlixieColors.notificationBadge,
              smallSize: 9,
              offset: const Offset(3, -3),
              child: Icon(icon, size: 22, color: style.color),
            ),
          ),
          if (showLabel) ...[
            const SizedBox(height: 3),
            Text(label, textAlign: TextAlign.center, style: style),
          ],
        ]),
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      label: unread > 0 ? '$label, $unread unread messages' : label,
      onTap: onTap,
      excludeSemantics: true,
      child: showLabel
          ? button
          : Tooltip(
              message: label,
              excludeFromSemantics: true,
              preferBelow: false,
              child: button),
    );
  }
}
