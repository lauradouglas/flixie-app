import 'package:flutter/material.dart';

/// Home's tablet reading columns share one scroll surface. Narrow windows and
/// large text retain the phone reading order and full-width controls.
class HomeTabletLayout extends StatelessWidget {
  const HomeTabletLayout(
      {super.key,
      required this.greeting,
      required this.discovery,
      required this.cinemas,
      required this.plans,
      required this.community,
      this.personal = const SizedBox.shrink(),
      this.pickActions = const SizedBox.shrink(),
      this.continuation = const SizedBox.shrink()});
  final Widget greeting,
      personal,
      pickActions,
      discovery,
      continuation,
      cinemas,
      community,
      plans;

  static bool trendingActive(BuildContext context) =>
      active(context) ||
      (MediaQuery.sizeOf(context).shortestSide >= 600 &&
          MediaQuery.sizeOf(context).height >
              MediaQuery.sizeOf(context).width &&
          MediaQuery.sizeOf(context).width >= 700 &&
          MediaQuery.textScalerOf(context).scale(1) <= 1.4);

  static bool portrait(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HomeTabletScope>()?.portrait ??
      false;

  static bool active(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HomeTabletScope>() != null;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final wide = box.maxWidth >= 680 &&
            MediaQuery.textScalerOf(context).scale(14) <= 19;
        final portrait =
            MediaQuery.orientationOf(context) == Orientation.portrait;
        final body = Column(
            key: wide
                ? ValueKey(portrait
                    ? 'home-tablet-portrait-layout'
                    : 'home-tablet-layout')
                : null,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              greeting,
              if (wide)
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                      flex: 45,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [personal, pickActions])),
                  const SizedBox(width: 28),
                  Expanded(flex: 55, child: discovery),
                ])
              else ...[discovery, personal, pickActions],
              continuation,
              cinemas,
              community,
              plans,
            ]);
        if (!wide) return body;
        return HomeTabletScope(
            portrait: portrait,
            child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: body));
      });
}

class HomeTabletScope extends InheritedWidget {
  const HomeTabletScope(
      {super.key, required super.child, this.portrait = false});
  final bool portrait;
  @override
  bool updateShouldNotify(HomeTabletScope oldWidget) =>
      portrait != oldWidget.portrait;
}
