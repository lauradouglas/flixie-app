import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/color_utils.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import '../../models/offline_library_snapshot.dart';
import '../controllers/offline_library_controller.dart';
import '../offline_library_selection.dart';
import 'offline_library_cards.dart';

/// Re-resolves saved data on every update; an old account's open sheet goes blank
/// immediately and then dismisses. No online routes or writes are available here.
Future<void> _savedSheet(
    BuildContext context,
    OfflineLibraryController controller,
    Widget? Function(BuildContext, OfflineLibrarySnapshot?) content) async {
  final owner = controller.snapshot;
  await showFlixiePromptSheet<void>(
      context: context,
      maxWidth: 680,
      maxHeightFraction: .88,
      builder: (sheet) => ListenableBuilder(
          listenable: controller,
          builder: (_, __) {
            final saved = controller.snapshot;
            final current = owner == null ||
                (owner.identity == saved?.identity &&
                    owner.scope == saved?.scope &&
                    owner.userId == saved?.userId);
            final child = current ? content(sheet, saved) : null;
            if (child != null) return child;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (sheet.mounted && (ModalRoute.isCurrentOf(sheet) ?? false)) {
                Navigator.of(sheet).pop();
              }
            });
            return const SizedBox.shrink();
          }));
}

Widget _heading(BuildContext context, String title) => Row(children: [
      Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
      IconButton(
          tooltip: 'Close',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close)),
    ]);

Widget _paragraph(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Text(text, style: Theme.of(context).textTheme.bodyMedium));

Future<void> showOfflineTitleDetails(BuildContext context,
        OfflineLibraryController controller, String titleKey) =>
    _savedSheet(context, controller, (sheet, saved) {
      final title = saved?.titles.where((e) => e.key == titleKey).firstOrNull;
      if (saved == null || title == null) return null;
      final offers = offlineTitleAvailability(saved, title);
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _heading(sheet, 'Saved title details'),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          OfflinePoster(
              path: title.posterPath, store: controller.posters, width: 78),
          const SizedBox(width: 16),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title.title,
                    style: Theme.of(sheet).textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text(offlineTitleMetadata(title),
                    style: Theme.of(sheet).textTheme.bodySmall),
                _paragraph(sheet, 'In your saved watchlist'),
              ])),
        ]),
        const SizedBox(height: 20),
        Text('Saved watch options',
            style: Theme.of(sheet).textTheme.titleMedium),
        if (offers == null)
          _paragraph(sheet,
              'Provider details weren’t saved for this title. Check them when you’re connected.')
        else ...[
          if (offers.offers.isEmpty)
            _paragraph(sheet,
                'No provider offers were returned when this copy was saved.')
          else
            for (var i = 0; i < offers.offers.length; i++) ...[
              Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(offers.offers[i].providerName,
                            style: Theme.of(sheet).textTheme.titleSmall),
                        if (offlineOfferOnYourServices(saved, offers.offers[i]))
                          Text('Your service',
                              style: Theme.of(sheet)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: sheet.colors.primaryText)),
                        Text(offlineOfferType(offers.offers[i]),
                            style: Theme.of(sheet).textTheme.bodyMedium),
                      ])),
              if (i < offers.offers.length - 1) const Divider(height: 1),
            ],
          _paragraph(sheet,
              'Checked ${offlineSavedDate(sheet, offers.savedAt)} · ${offers.region}. Availability may have changed.'),
        ],
        _paragraph(sheet,
            'You’re browsing saved details. Films and episodes aren’t downloaded in Flixie.'),
      ]);
    });

Future<void> showOfflineDiaryDetails(BuildContext context,
        OfflineLibraryController controller, String entryId) =>
    _savedSheet(context, controller, (sheet, saved) {
      final entry = saved == null
          ? null
          : selectOfflineDiary(saved).where((e) => e.id == entryId).firstOrNull;
      if (saved == null || entry == null) return null;
      final date = offlineDiaryDay(entry);
      final people = {
        for (final person in [...entry.allCompanions, ...entry.groupCompanions])
          if (person.id != entry.userId) person.id: person,
      }.values.toList();
      final guest = saved.guestNames[entry.id];
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _heading(sheet, 'Your diary entry'),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          OfflinePoster(
              path: entry.movie?.posterPath,
              store: controller.posters,
              width: 78),
          const SizedBox(width: 16),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(entry.movie?.title ?? 'Film ${entry.movieId}',
                    style: Theme.of(sheet).textTheme.headlineSmall),
                const SizedBox(height: 5),
                Text(
                    date == null
                        ? 'Date not recorded'
                        : MaterialLocalizations.of(sheet).formatFullDate(date),
                    style: Theme.of(sheet).textTheme.bodySmall),
                const SizedBox(height: 10),
                OfflineDiaryRating(rating: entry.rating),
              ])),
        ]),
        const SizedBox(height: 16),
        Text(
            [
              entry.watchedAtCinema ? 'Cinema' : 'At home',
              if (offlineRewatchIds(selectOfflineDiary(saved))
                  .contains(entry.id))
                'Rewatch',
            ].join(' · '),
            style: Theme.of(sheet).textTheme.titleMedium),
        if (people.isNotEmpty || guest?.trim().isNotEmpty == true) ...[
          const SizedBox(height: 18),
          Text('Watched with', style: Theme.of(sheet).textTheme.titleMedium),
          for (final person in people)
            Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(children: [
                  ProfileAvatarView(
                      avatar: person.avatar,
                      fallbackText:
                          person.username.isEmpty ? '?' : person.username[0],
                      fallbackColor: avatarColorFromIconColor(person.iconColor),
                      profileBadges: person.profileBadges,
                      size: 36),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(person.username,
                          style: Theme.of(sheet).textTheme.bodyMedium)),
                ])),
          if (guest?.trim().isNotEmpty == true)
            _paragraph(sheet, guest!.trim()),
        ],
        const SizedBox(height: 18),
        Text('Your note', style: Theme.of(sheet).textTheme.titleMedium),
        const SizedBox(height: 8),
        SelectableText(
            entry.notes?.trim().isNotEmpty == true
                ? entry.notes!.trim()
                : 'No note recorded for this watch.',
            style: Theme.of(sheet).textTheme.bodyMedium),
        _paragraph(sheet,
            'Diary saved ${offlineSavedDate(sheet, saved.diarySavedAt)}. Editing is available when you’re connected.'),
      ]);
    });

Future<void> showOfflineCopyDetails(
        BuildContext context, OfflineLibraryController controller,
        {required VoidCallback onClear}) =>
    _savedSheet(
        context,
        controller,
        (sheet, saved) =>
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _heading(sheet, 'Your saved copy'),
              if (saved == null)
                _paragraph(sheet,
                    'Open Flixie while connected to save your watchlist and film diary on this device.')
              else ...[
                _paragraph(sheet,
                    'Your saved library is stored on this device, ready to browse without internet.'),
                const SizedBox(height: 16),
                for (final row in [
                  ('Watchlist', offlineSavedDate(sheet, saved.savedAt)),
                  ('Film diary', offlineSavedDate(sheet, saved.diarySavedAt)),
                  ('Provider region', saved.region),
                ])
                  Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Wrap(spacing: 12, runSpacing: 2, children: [
                        Text(row.$1,
                            style: Theme.of(sheet).textTheme.titleSmall),
                        Text(row.$2,
                            style: Theme.of(sheet).textTheme.bodyMedium),
                      ])),
                _paragraph(sheet,
                    'Browse only. Provider availability may have changed since it was saved.'),
                _paragraph(sheet,
                    'Connect to update your saved copy, log a watch or make changes.'),
              ],
              if (controller.syncing) ...[
                const SizedBox(height: 16),
                const LinearProgressIndicator(),
                if (controller.providersTotal > 0)
                  _paragraph(sheet,
                      'Provider details · ${controller.providersDone} of ${controller.providersTotal}'),
              ],
              if (controller.notice != null)
                _paragraph(sheet, controller.notice!),
              const SizedBox(height: 16),
              if (controller.canRefresh)
                OutlinedButton.icon(
                    onPressed: controller.syncing ? null : controller.refresh,
                    icon: const Icon(Icons.sync),
                    label: Text(controller.syncing
                        ? 'Updating saved copy…'
                        : 'Update saved copy')),
              if (saved != null)
                TextButton(
                    onPressed: () {
                      Navigator.of(sheet).pop();
                      onClear();
                    },
                    child: Text('Clear saved copy',
                        style: TextStyle(color: sheet.colors.danger))),
            ]));
