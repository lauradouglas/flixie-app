import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_wordmark.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/features/guest/data/first_open_store.dart';
import '../widgets/first_open_slide.dart';

/// Four swipeable benefits, shown once to a fresh guest on a normal app launch.
class FirstOpenIntroScreen extends StatefulWidget {
  const FirstOpenIntroScreen({super.key, this.onShown});
  final VoidCallback? onShown;
  @override
  State<FirstOpenIntroScreen> createState() => _FirstOpenIntroScreenState();
}

class _FirstOpenIntroScreenState extends State<FirstOpenIntroScreen> {
  final _pages = PageController();
  int _page = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onShown?.call();
      // A cancelled redirect has not shown anything. Persist only after a real
      // frame; an unavailable preferences store must not block the intro.
      unawaited(FirstOpenStore().markWelcomeSeen().catchError((Object _) {}));
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _signup() {
    GuestAccess.beginGeneralSignup('home');
    context.push('/auth/signup?entry=first_open');
  }

  void _showPage(int index) => _pages.animateToPage(index,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic);

  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: context.colors.background,
      body: SafeArea(
          child: Center(
              child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 14, 0),
              child: Row(children: [
                const Expanded(
                    child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: FlixieWordmark(fontSize: 29)))),
                TextButton(
                    onPressed: () => context.push('/auth/login'),
                    child: const Text('Sign in')),
              ])),
          Expanded(
              child: PageView.builder(
                  controller: _pages,
                  itemCount: FirstOpenSlide.values.length,
                  onPageChanged: (page) => setState(() => _page = page),
                  itemBuilder: (_, index) => SingleChildScrollView(
                      key: PageStorageKey('first-open-$index'),
                      padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
                      child: FirstOpenSlideContent(
                          slide: FirstOpenSlide.values[index])))),
          Padding(
              padding: const EdgeInsets.fromLTRB(22, 4, 22, 8),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                        liveRegion: true,
                        label: 'Slide ${_page + 1} of 4',
                        child: LayoutBuilder(builder: (context, constraints) {
                          final showPosition = constraints.maxWidth >= 340 ||
                              MediaQuery.textScalerOf(context).scale(12) <= 18;
                          return Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                if (showPosition)
                                  ExcludeSemantics(
                                      child: Text('${_page + 1} / 4',
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelMedium)),
                                Row(mainAxisSize: MainAxisSize.min, children: [
                                  for (final (index, slide)
                                      in FirstOpenSlide.values.indexed)
                                    Semantics(
                                        selected: index == _page,
                                        child: IconButton(
                                            tooltip:
                                                'Slide ${index + 1}: ${slide.label}',
                                            constraints: const BoxConstraints(
                                                minWidth: 44, minHeight: 48),
                                            padding: EdgeInsets.zero,
                                            onPressed: () => _showPage(index),
                                            icon: Container(
                                                width: index == _page ? 22 : 6,
                                                height: 6,
                                                decoration: BoxDecoration(
                                                    color: index == _page
                                                        ? context
                                                            .colors.primaryText
                                                        : context.colors
                                                            .surfaceElevated,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6)))))
                                ]),
                                IconButton.outlined(
                                    tooltip: 'Next',
                                    onPressed: _page < 3
                                        ? () => _showPage(_page + 1)
                                        : null,
                                    icon: const Icon(
                                        Icons.arrow_forward_rounded)),
                              ]);
                        })),
                    const SizedBox(height: 8),
                    FilledButton(
                        style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14))),
                        onPressed: _signup,
                        child: const Text('Create account')),
                    TextButton(
                        onPressed: () => context.go('/'),
                        child: Text('Keep exploring',
                            style: TextStyle(color: context.colors.light))),
                  ])),
        ]),
      ))));
}
