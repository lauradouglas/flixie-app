import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import '../../data/season_rating_reminder_store.dart';
import '../../data/season_rating_reminder_service.dart';
import '../controllers/season_rating_reminder_controller.dart';
import 'season_rating_reminder_card.dart';
import 'season_rating_sheet.dart';
import '../../data/overall_show_rating_service.dart';

/// A quiet Home invitation; no sheet opens until the viewer chooses Rate.
class HomeSeasonRatingReminder extends StatefulWidget {
  const HomeSeasonRatingReminder(
      {super.key,
      this.store,
      this.service,
      this.overallService = const OverallShowRatingService(),
      this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 20)});
  final SeasonRatingReminderStore? store;
  final SeasonRatingReminderService? service;
  final OverallShowRatingService overallService;
  final EdgeInsetsGeometry padding;
  @override
  State<HomeSeasonRatingReminder> createState() =>
      _HomeSeasonRatingReminderState();
}

class _HomeSeasonRatingReminderState extends State<HomeSeasonRatingReminder> {
  SeasonRatingReminderController? _controller;
  bool _opening = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    _controller = SeasonRatingReminderController(
        auth: context.read<AuthProvider>(),
        store: widget.store,
        service: widget.service ?? const SeasonRatingReminderService());
    unawaited(_controller!.load());
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _rate() async {
    final controller = _controller!, value = _controller!.reminder;
    if (_opening || value == null) return;
    final owner = controller.auth.dbUser?.id;
    if (owner == null) return;
    setState(() => _opening = true);
    BuildContext? sheetContext;
    ModalRoute<dynamic>? route;
    void closeIfAccountChanges() {
      if (controller.auth.dbUser?.id != owner &&
          sheetContext?.mounted == true &&
          route?.isActive == true) {
        Navigator.of(sheetContext!).removeRoute(route!);
      }
    }

    controller.auth.addListener(closeIfAccountChanges);
    try {
      final saved = await showModalBottomSheet<bool>(
          context: context,
          useRootNavigator: true,
          useSafeArea: true,
          isScrollControlled: true,
          isDismissible: false,
          enableDrag: false,
          constraints: const BoxConstraints(maxWidth: 560),
          builder: (sheet) {
            sheetContext = sheet;
            route = ModalRoute.of(sheet);
            return SeasonRatingSheet(
                showTitle: value.showTitle,
                seasonNumber: value.seasonNumber,
                showId: value.showId,
                overallService: widget.overallService,
                onSave: (rating) async {
                  if (rating == null || controller.auth.dbUser?.id != owner) {
                    throw StateError('Your account changed.');
                  }
                  await controller.save(value, rating);
                });
          });
      if (mounted && saved == true && controller.auth.dbUser?.id == owner) {
        ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
            type: FlixieToastType.success,
            content: Text('Season ${value.seasonNumber} rating saved')));
      }
    } finally {
      controller.auth.removeListener(closeIfAccountChanges);
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) return const SizedBox.shrink();
    return ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final value = controller.reminder;
          if (value == null) return const SizedBox.shrink();
          return Padding(
              padding: widget.padding,
              child: SeasonRatingReminderCard(
                  reminder: value,
                  busy: _opening || controller.saving,
                  onRate: _rate,
                  onDismiss: () => unawaited(controller.dismiss())));
        });
  }
}
