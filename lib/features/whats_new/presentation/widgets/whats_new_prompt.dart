import 'dart:async';

import 'package:flixie_app/core/analytics/analytics_consent.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import 'package:flixie_app/features/guides/presentation/widgets/guide_sheet.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/whats_new_store.dart';
import '../../models/app_update.dart';
import 'update_highlights.dart';

/// Called by the shell only for a foreground, idle, unobstructed Home.
bool maybeShowWhatsNew(BuildContext context, String owner) {
  final update = context.read<WhatsNewStore?>()?.pending;
  if (update == null) return false;
  final auth = context.read<AuthProvider>();
  if (!auth.isAuthenticated ||
      auth.recoveryError != null ||
      context.read<AnalyticsController?>()?.consent ==
          AnalyticsConsent.unknown ||
      Navigator.of(context, rootNavigator: true).canPop()) {
    return false;
  }

  if (update.highlights.isEmpty) {
    unawaited(showUpdate(context, update, owner: owner));
  } else {
    unawaited(showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: BoxConstraints(
          maxWidth: 540, maxHeight: MediaQuery.sizeOf(context).height * .93),
      builder: (_) => AccountPromptGuard(
          owner: owner, child: _UpdateSheet(update: update, owner: owner)),
    ));
    context.read<WhatsNewStore>().shown(update);
  }
  return true;
}

class _UpdateSheet extends StatelessWidget {
  const _UpdateSheet({required this.update, required this.owner});
  final AppUpdate update;
  final String owner;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 12, 8),
              child: Row(children: [
                Image.asset('assets/icon/flixie_f_transparent.png',
                    width: 24, height: 24, excludeFromSemantics: true),
                const SizedBox(width: 12),
                Expanded(
                    child: Text('What’s new',
                        style: Theme.of(context).textTheme.titleLarge)),
                const CloseButton(),
              ])),
          Flexible(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        UpdateHighlights(
                            update: update,
                            onStart: (lesson, start) => showGuide(
                                context, lesson,
                                owner: owner, start: start)),
                        UpdateNotes(update: update),
                      ]))),
        ]));
  }
}

Future<void> showUpdate(BuildContext context, AppUpdate update,
    {String? owner,
    GuideStart start = GuideStart.guide,
    Walkthrough? lesson}) async {
  final selected = lesson ?? update.walkthrough;
  if (selected == null) return;
  final sheet = showGuide(context, selected,
      announcement: selected == update.walkthrough ? update.title : null,
      owner: owner,
      start: start);
  context.read<WhatsNewStore?>()?.shown(update);
  await sheet;
}
