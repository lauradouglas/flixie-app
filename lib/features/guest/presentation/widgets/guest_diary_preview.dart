import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flixie_app/features/profile/presentation/diary/diary_calendar_sheet.dart'
    show diaryPaper, diaryInk;
import '../../models/guest_diary_draft.dart';

const diarySecondaryInk = Color(0xFF715E83);
const diaryActionInk = Color(0xFF7341BD);

class GuestDiaryPreview extends StatelessWidget {
  const GuestDiaryPreview(
      {super.key,
      required this.draft,
      required this.onEdit,
      this.actionLabel = 'Edit entry',
      this.actionIcon = Icons.edit_outlined});
  final GuestDiaryDraft draft;
  final VoidCallback? onEdit;
  final String actionLabel;
  final IconData actionIcon;

  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse(draft.date);
    final metadata =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(draft.title,
          style: const TextStyle(
              fontSize: 18, fontWeight: FontWeight.w700, color: diaryInk)),
      const SizedBox(height: 12),
      _detail(
          Icons.calendar_today_outlined,
          !draft.logWatch
              ? 'Rating entry'
              : date == null
                  ? 'Watch date not set'
                  : DateFormat('d MMMM yyyy').format(date),
          diarySecondaryInk),
      if (draft.rating != null) ...[
        const SizedBox(height: 10),
        _detail(
            Icons.star_rounded, '${draft.rating}/10', const Color(0xFFAD7500),
            textColor: diaryInk),
      ],
      if (draft.recommended != null) ...[
        const SizedBox(height: 10),
        _detail(
            draft.recommended!
                ? Icons.thumb_up_outlined
                : Icons.thumb_down_outlined,
            draft.recommended! ? 'Recommended' : 'Not recommended',
            draft.recommended!
                ? const Color(0xFF216747)
                : const Color(0xFF934553)),
      ],
    ]);
    final poster = SizedBox(
        width: 88,
        height: 132,
        child: draft.poster == null
            ? const ColoredBox(
                color: Color(0xFFE6DCED),
                child: Icon(Icons.movie_outlined, color: diarySecondaryInk))
            : Image.network(
                draft.poster!.startsWith('http')
                    ? draft.poster!
                    : 'https://image.tmdb.org/t/p/w185${draft.poster}',
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const ColoredBox(
                    color: Color(0xFFE6DCED),
                    child:
                        Icon(Icons.movie_outlined, color: diarySecondaryInk))));
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      decoration: BoxDecoration(
          color: diaryPaper, borderRadius: BorderRadius.circular(14)),
      child: DefaultTextStyle(
          style: const TextStyle(
              fontFamily: 'Manrope',
              fontSize: 14,
              height: 1.45,
              color: diaryInk),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Dear film diary,',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            LayoutBuilder(
                builder: (context, constraints) => constraints.maxWidth < 280 ||
                        MediaQuery.textScalerOf(context).scale(14) > 22
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                            poster,
                            const SizedBox(height: 16),
                            metadata
                          ])
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                            poster,
                            const SizedBox(width: 16),
                            Expanded(child: metadata)
                          ])),
            if (draft.note.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Divider(color: Color(0xFFD5C6E0), height: 1),
              const SizedBox(height: 12),
              const Text('Your note',
                  style: TextStyle(fontSize: 12, color: diarySecondaryInk)),
              const SizedBox(height: 4),
              Text(draft.note),
            ],
            const SizedBox(height: 8),
            Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                    onPressed: onEdit,
                    style:
                        TextButton.styleFrom(foregroundColor: diaryActionInk),
                    icon: Icon(actionIcon, size: 18),
                    label: Text(actionLabel,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600)))),
          ])),
    );
  }

  Widget _detail(IconData icon, String label, Color color,
          {Color? textColor}) =>
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 8),
        Expanded(
            child: Text(label,
                style: TextStyle(fontSize: 14, color: textColor ?? color))),
      ]);
}
