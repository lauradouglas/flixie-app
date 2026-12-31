import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'community_poll_artwork.dart';
import 'community_poll_deadline.dart';

/// Read-only results in the feed; voting remains in the full discussion.
class CommunityPollPreview extends StatelessWidget {
  const CommunityPollPreview(
      {super.key,
      required this.poll,
      required this.onOpen,
      this.question,
      this.joined = true});
  final String? question;
  final bool joined;
  final Map<String, dynamic> poll;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final count = poll['optionCount'] as int?;
    var options = (poll['options'] as List? ?? []).cast<Map<String, dynamic>>();
    // Older servers return every option in nomination order. Rank a copy
    // once per preview build, outside the deadline's periodic updates.
    if (count == null) {
      options = options.toList()
        ..sort((a, b) {
          final votes = (b['votes'] as int).compareTo(a['votes'] as int);
          return votes != 0
              ? votes
              : '${a['title']}'.compareTo('${b['title']}');
        });
    }
    return CommunityPollDeadline(
        poll: poll,
        builder: (closed, label) =>
            _content(context, closed, label, options, count ?? options.length));
  }

  Widget _content(BuildContext context, bool closed, Widget label,
      List<Map<String, dynamic>> options, int optionCount) {
    final total = poll['totalVotes'] as int? ?? 0;
    final leaders = options.take(3).toList();
    final action = switch ((closed, joined)) {
      (true, _) => 'View results',
      (false, false) => 'View poll',
      _ => optionCount >= 30 ? 'Vote' : 'Vote or add a title',
    };
    return Material(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
            onTap: onOpen,
            child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(mainAxisSize: MainAxisSize.min, children: [
                              Icon(Icons.poll_outlined,
                                  size: 17, color: context.colors.primaryText),
                              const SizedBox(width: 6),
                              Text('Poll',
                                  style: TextStyle(
                                      color: context.colors.primaryText,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700)),
                            ]),
                            label,
                          ]),
                      if (question != null) ...[
                        const SizedBox(height: 6),
                        Text(question!,
                            style: TextStyle(
                                fontSize: 18,
                                height: 1.3,
                                fontWeight: FontWeight.w800,
                                color: context.colors.white)),
                      ],
                      const SizedBox(height: 12),
                      LayoutBuilder(builder: (context, box) {
                        final gallery = leaders.length > 1 &&
                            box.maxWidth >= 84 * leaders.length &&
                            MediaQuery.textScalerOf(context).scale(14) <= 18 &&
                            leaders.every((o) =>
                                pollPosterUrl(o['posterPath'] as String?) !=
                                null);
                        if (!gallery) {
                          return Column(children: [
                            for (final option in leaders)
                              Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Row(children: [
                                    if (pollPosterUrl(
                                            option['posterPath'] as String?) !=
                                        null) ...[
                                      CommunityPollPoster(
                                          path: option['posterPath']),
                                      const SizedBox(width: 12)
                                    ],
                                    Expanded(
                                        child: _result(context, option, total,
                                            gallery: false)),
                                  ])),
                          ]);
                        }
                        return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final option in leaders)
                                Expanded(
                                    child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 5),
                                        child: Column(children: [
                                          CommunityPollPoster(
                                              path: option['posterPath'],
                                              previewWidth: (box.maxWidth /
                                                          leaders.length -
                                                      10)
                                                  .clamp(1.0, 84.0)),
                                          const SizedBox(height: 6),
                                          _result(context, option, total,
                                              gallery: true),
                                        ]))),
                            ]);
                      }),
                      if (optionCount > 3)
                        Text('+${optionCount - 3} more titles',
                            style: TextStyle(
                                color: context.colors.light, fontSize: 13)),
                      for (final option in options.skip(3))
                        if (option['id'] == poll['selectedOptionId'])
                          Text('Your pick: ${option['title']}',
                              style: TextStyle(
                                  color: context.colors.secondary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700)),
                      Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                                total == 0
                                    ? 'No votes yet'
                                    : '$total ${total == 1 ? 'vote' : 'votes'}',
                                style: TextStyle(
                                    fontSize: 13, color: context.colors.light)),
                            ConstrainedBox(
                                constraints:
                                    const BoxConstraints(minHeight: 48),
                                child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                          child: Text(action,
                                              style: TextStyle(
                                                  color: context
                                                      .colors.primaryText,
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 14))),
                                      Icon(Icons.chevron_right,
                                          size: 17,
                                          color: context.colors.primaryText),
                                    ])),
                          ]),
                    ]))));
  }

  Widget _result(BuildContext context, Map<String, dynamic> option, int total,
      {required bool gallery}) {
    final share = total == 0 ? 0.0 : (option['votes'] as int) / total;
    final picked = poll['selectedOptionId'] != null &&
        option['id'] == poll['selectedOptionId'];
    final title = Text(option['title'] ?? 'Unavailable title',
        textAlign: gallery ? TextAlign.center : TextAlign.start,
        style: TextStyle(
            fontSize: gallery ? 12 : 14,
            fontWeight: FontWeight.w700,
            height: 1.35));
    final percent = Text('${(share * 100).round()}%',
        style: const TextStyle(fontWeight: FontWeight.w800));
    return Column(
        crossAxisAlignment:
            gallery ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          if (gallery)
            percent
          else
            Row(children: [
              Expanded(child: title),
              const SizedBox(width: 8),
              percent
            ]),
          const SizedBox(height: 5),
          ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                  value: share,
                  minHeight: 5,
                  color: picked
                      ? context.colors.secondary
                      : context.colors.primaryText,
                  backgroundColor: context.colors.surfaceElevated,
                  semanticsLabel: "${option['title']} share of votes")),
          if (gallery) ...[const SizedBox(height: 5), title],
          if (picked)
            Text('Your pick',
                style: TextStyle(
                    color: context.colors.secondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700)),
        ]);
  }
}
