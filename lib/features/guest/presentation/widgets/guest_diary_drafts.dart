import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import '../../models/guest_diary_draft.dart';
import 'guest_diary_preview.dart';

/// Device-local diary entry points; examples are never inserted here.
class GuestDiaryDrafts extends StatelessWidget {
  const GuestDiaryDrafts(
      {super.key,
      required this.drafts,
      required this.onOpen,
      required this.onFindFilm});
  final List<GuestDiaryDraft> drafts;
  final ValueChanged<GuestDiaryDraft> onOpen;
  final VoidCallback onFindFilm;

  @override
  Widget build(BuildContext context) {
    final empty = drafts.isEmpty;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (empty) ...[
        const SizedBox(height: 48),
        Center(
            child: Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                    color: context.colors.surface,
                    borderRadius: BorderRadius.circular(24)),
                child: Icon(Icons.auto_stories_outlined,
                    size: 52, color: context.colors.primaryText))),
        const SizedBox(height: 24),
        const Text('Every film has a story.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Text('Keep your ratings, watch dates and little memories together.',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 14, height: 1.5, color: context.colors.light)),
        const SizedBox(height: 28),
      ] else ...[
        Row(children: [
          const Flexible(
              child: Text('Your drafts',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700))),
          const SizedBox(width: 8),
          Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color: context.colors.primaryText,
                  borderRadius: BorderRadius.circular(20)),
              child: Text('${drafts.length}',
                  style: const TextStyle(
                      color: Color(0xFF171326),
                      fontSize: 12,
                      fontWeight: FontWeight.w700))),
        ]),
        const SizedBox(height: 6),
        Text('Pick up where you left off.',
            style: TextStyle(fontSize: 14, color: context.colors.light)),
        const SizedBox(height: 16),
        for (final draft in drafts) ...[
          _DraftCard(draft: draft, onTap: () => onOpen(draft)),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 4),
      ],
      FilledButton.icon(
          onPressed: onFindFilm,
          style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              backgroundColor: FlixieColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12))),
          icon: Icon(empty ? Icons.edit_note_rounded : Icons.add, size: 22),
          label: Text(empty ? 'Find a film to log' : 'Log another film',
              style:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
      const SizedBox(height: 16),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.phone_iphone_outlined,
            size: 17, color: context.colors.light),
        const SizedBox(width: 8),
        Flexible(
            child: Text(
                empty
                    ? 'Drafts are saved on this device.'
                    : 'Only saved on this device for now.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 12, height: 1.4, color: context.colors.light))),
      ]),
      const SizedBox(height: 24),
    ]);
  }
}

class _DraftCard extends StatelessWidget {
  const _DraftCard({required this.draft, required this.onTap});
  final GuestDiaryDraft draft;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GuestDiaryPreview(
        draft: draft,
        onEdit: onTap,
        actionLabel: 'Continue entry',
        actionIcon: Icons.arrow_forward_rounded,
      );
}
