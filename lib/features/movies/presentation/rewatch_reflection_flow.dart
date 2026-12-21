import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import '../data/rewatch_reflection_service.dart';
import '../models/rewatch_reflection.dart';
import 'widgets/rewatch_reflection_sheet.dart';
import 'widgets/rewatch_history_sheet.dart';

bool _current(BuildContext context, String userId) =>
    context.mounted && context.read<AuthProvider>().dbUser?.id == userId;
Widget _ownerGate(String userId, Widget child) => Consumer<AuthProvider>(
    builder: (context, auth, _) => auth.dbUser?.id == userId
        ? child
        : const SafeArea(
            child: Material(
                child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                        'Your session changed. Close this sheet and reopen your history.')))));

Future<void> _showReflection(BuildContext context,
    {required String userId,
    required MovieWatchEntry current,
    required MovieWatchEntry previous,
    String? title,
    String initialBody = '',
    bool offerHistory = true}) async {
  if (!context.mounted || !_current(context, userId)) return;
  var openHistory = false;
  await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => _ownerGate(
          userId,
          RewatchReflectionSheet(
              previous: previous,
              current: current,
              movieTitle: title,
              initialBody: initialBody,
              onHistory: offerHistory ? () => openHistory = true : null,
              onSave: (body) async {
                if (!context.mounted || !_current(context, userId)) {
                  throw StateError('Session changed');
                }
                await const RewatchReflectionService()
                    .save(userId, current.id, previous.id, body);
                if (!context.mounted || !_current(context, userId)) {
                  throw StateError('Session changed');
                }
              })));
  if (openHistory && context.mounted && _current(context, userId)) {
    await showRewatchHistory(context,
        userId: userId,
        movieId: current.movieId,
        movieTitle: title ?? 'Watch history');
  }
}

/// A failure here must never turn a committed watch into a failed log.
Future<bool> offerRewatchReflection(BuildContext context,
    {required String userId,
    required MovieWatchEntry saved,
    List<MovieWatchEntry>? history,
    String? movieTitle}) async {
  if (!_current(context, userId) || saved.userId != userId) return false;
  try {
    history ??= await UserService.getMovieWatchHistory(userId, saved.movieId);
    if (!context.mounted || !_current(context, userId)) return false;
    final current =
        history.where((entry) => entry.id == saved.id).firstOrNull ?? saved;
    final previous = previousWatchFor(current, history);
    if (previous == null) return false;
    await _showReflection(context,
        userId: userId,
        current: current,
        previous: previous,
        title: movieTitle);
    return true;
  } catch (_) {
    if (context.mounted && _current(context, userId)) {
      ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
          type: FlixieToastType.error,
          content: const Text(
              'Watch saved. You can revisit Then & now from watch history.')));
    }
    return false;
  }
}

Future<void> showRewatchHistory(BuildContext context,
    {required String userId,
    required int movieId,
    required String movieTitle}) async {
  if (!context.mounted || !_current(context, userId)) return;
  await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (sheetContext) => _ownerGate(
          userId,
          RewatchHistorySheet(
              movieTitle: movieTitle,
              loadHistory: () =>
                  UserService.getMovieWatchHistory(userId, movieId),
              loadReflections: () =>
                  const RewatchReflectionService().load(userId, movieId),
              onReflect: (current, previous, body) => _showReflection(context,
                  userId: userId,
                  current: current,
                  previous: previous,
                  title: movieTitle,
                  initialBody: body,
                  offerHistory: false))));
}
