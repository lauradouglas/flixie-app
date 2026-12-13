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
      required this.picker,
      required this.community,
      required this.games,
      this.curatedLists = const SizedBox.shrink(),
      this.flixiePicks = const SizedBox.shrink(),
      this.personal = const SizedBox.shrink(),
      this.pickActions = const SizedBox.shrink(),
      this.continuation = const SizedBox.shrink(),
      this.footer = const SizedBox.shrink()});
  final Widget personal, pickActions, continuation, footer, flixiePicks;
  final Widget greeting,
      discovery,
      cinemas,
      plans,
      picker,
      community,
      games,
      curatedLists;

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
        final portrait = box.maxWidth >= 700 &&
            MediaQuery.sizeOf(context).shortestSide >= 600 &&
            MediaQuery.sizeOf(context).height >
                MediaQuery.sizeOf(context).width &&
            MediaQuery.textScalerOf(context).scale(1) <= 1.4;
        final tablet = MediaQuery.sizeOf(context).shortestSide >= 600 &&
            box.maxWidth >= 900 &&
            MediaQuery.textScalerOf(context).scale(1) <= 1.4;
        if (portrait) {
          return HomeTabletScope(
              portrait: true,
              child: Column(
                  key: const ValueKey('home-tablet-portrait-layout'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    greeting,
                    personal,
                    Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              pickActions,
                              discovery,
                              picker,
                              continuation,
                              curatedLists,
                              cinemas,
                              flixiePicks,
                              const SizedBox(height: 16),
                              plans,
                              community,
                              games,
                              footer,
                            ])),
                  ]));
        }
        if (!tablet) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                greeting,
                personal,
                pickActions,
                discovery,
                picker,
                continuation,
                curatedLists,
                cinemas,
                flixiePicks,
                plans,
                community,
                games,
                footer,
              ]);
        }
        return HomeTabletScope(
            child: Column(
                key: const ValueKey('home-tablet-layout'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
              greeting,
              const SizedBox(height: 4),
              Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                            flex: 13,
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  personal,
                                  pickActions,
                                  discovery,
                                  picker,
                                  continuation,
                                  curatedLists,
                                  cinemas,
                                  flixiePicks
                                ])),
                        const SizedBox(width: 16),
                        Expanded(
                            flex: 7,
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  plans,
                                  const SizedBox(height: 12),
                                  community,
                                  const SizedBox(height: 12),
                                  games,
                                  footer,
                                ]))
                      ]))
            ]));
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
