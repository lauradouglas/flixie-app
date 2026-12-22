import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import 'package:flixie_app/features/movies/models/watch_log_details.dart';
import 'package:flixie_app/features/movies/presentation/widgets/rewatch_log_sheet.dart';
import 'package:flixie_app/features/profile/data/diary_entry_service.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import '../../models/flixie_pick.dart';

class PickLogWatchButton extends StatefulWidget {
  const PickLogWatchButton(
      {super.key,
      required this.film,
      this.rating,
      this.diary = const DiaryEntryService()});
  final FlixiePickFilm film;
  final int? rating;
  final DiaryEntryService diary;
  @override
  State<PickLogWatchButton> createState() => _PickLogWatchButtonState();
}

class _PickLogWatchButtonState extends State<PickLogWatchButton> {
  bool _open = false;

  Future<void> _log() async {
    final auth = context.read<AuthProvider>(), owner = auth.dbUser?.id;
    if (owner == null || _open) return;
    final film = widget.film, diary = widget.diary, draftId = const Uuid().v4();
    var details = const WatchLogDetails();
    setState(() => _open = true);
    try {
      await showMovieWatchLogSheet<void>(
          context: context,
          movieId: film.mediaId,
          movieTitle: film.title,
          builder: (_) => AccountPromptGuard(
              owner: owner,
              child: RewatchLogSheet(
                movieTitle: film.title,
                initialRating: widget.rating?.toDouble(),
                loadFriends: () => diary.friends(owner),
                onDetailsChanged: (value) => details = value,
                onSubmit: (
                    {required watchedAt,
                    required rating,
                    required recommended,
                    required notes}) async {
                  if (!mounted || auth.dbUser?.id != owner) {
                    throw StateError(
                        'Your account changed. Reopen the watch log.');
                  }
                  await diary.log(
                      owner,
                      LogMovieWatchRequest(
                        draftId: draftId,
                        movieId: film.mediaId,
                        watchedAt: watchedAt,
                        rating: rating,
                        recommended: recommended,
                        notes: notes,
                        watchedAtCinema: details.watchedAtCinema,
                        companionId: details.companion?.id,
                        companionIds: details.companions
                            .map((friend) => friend.id)
                            .toList(),
                        externalCompanionName: details.externalCompanionName,
                      ));
                  if (mounted && auth.dbUser?.id == owner) {
                    auth.markWatchLogged(libraryUpdated: false);
                  }
                },
              )));
    } finally {
      if (mounted) setState(() => _open = false);
    }
  }

  @override
  Widget build(BuildContext context) => TextButton.icon(
        key: ValueKey('picks-log-${widget.film.id}'),
        onPressed: _open ? null : _log,
        icon: const Icon(Icons.event_note_rounded, size: 18),
        label: const Text('Log a watch'),
      );
}
