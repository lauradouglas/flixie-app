import 'dart:async';

import 'package:flixie_app/core/analytics/analytics_consent.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/guides/presentation/widgets/guide_sheet.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/whats_new_store.dart';
import '../../models/app_update.dart';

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

  unawaited(showUpdate(context, update, owner: owner));
  return true;
}

Future<void> showUpdate(BuildContext context, AppUpdate update,
    {String? owner, GuideStart start = GuideStart.guide}) async {
  final lesson = update.walkthrough;
  if (lesson == null) return;
  final sheet = showGuide(context, lesson,
      announcement: update.title, owner: owner, start: start);
  context.read<WhatsNewStore?>()?.shown(update);
  await sheet;
}
