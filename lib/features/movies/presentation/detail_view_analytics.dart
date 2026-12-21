import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import 'package:flixie_app/core/analytics/detail_source.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';

/// Snapshot the session at navigation, before the asynchronous detail request.
PendingCatalogueOpen? beginDetailView(
  BuildContext context,
  CatalogueKind kind,
  String routeId,
  DetailSource source, {
  String? parentContentType,
}) {
  final analytics = context.read<AnalyticsController?>();
  if (analytics == null || !analytics.isEnabled) return null;
  final status = context.read<AuthProvider>().status;
  return analytics.beginCatalogueOpen(
    kind: kind,
    routeId: routeId,
    source: source,
    parentContentType: parentContentType,
    isAuthenticated: status == AuthStatus.unknown
        ? null
        : status == AuthStatus.authenticated,
  );
}
