import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';

Future<void> showRatingScoreInfoSheet(BuildContext context,
        {required bool isShow,
        required bool usesFlixScore,
        required bool hasScore}) =>
    showFlixiePromptSheet<void>(
        context: context,
        maxHeightFraction: .9,
        builder: (context) => RatingScoreInfoContent(
            isShow: isShow, usesFlixScore: usesFlixScore, hasScore: hasScore));

class RatingScoreInfoContent extends StatelessWidget {
  const RatingScoreInfoContent(
      {super.key,
      required this.isShow,
      required this.usesFlixScore,
      required this.hasScore});
  final bool isShow, usesFlixScore, hasScore;
  @override
  Widget build(BuildContext context) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Expanded(
                  child: Text('About this score',
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: context.colors.white))),
              IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close_rounded, color: context.colors.light)),
            ]),
            const SizedBox(height: 20),
            _source(context, Icons.language_rounded, 'TMDB',
                'The wider ${isShow ? 'TV' : 'film'} community’s rating.',
                selected: hasScore && !usesFlixScore),
            const SizedBox(height: 24),
            _source(context, Icons.people_rounded, 'FlixScore',
                'Our community’s average, shown from 20 Flixie raters.',
                selected: hasScore && usesFlixScore),
            const SizedBox(height: 20),
            Divider(height: 1, color: context.colors.tabBarBorder),
            const SizedBox(height: 12),
            Text(
                'Each person counts once. Editing your rating updates your score.',
                style: TextStyle(
                    fontSize: 12, height: 1.5, color: context.colors.light)),
            const SizedBox(height: 16),
            FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    textStyle: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700)),
                child: const Text('Got it')),
          ]);

  Widget _source(BuildContext context, IconData icon, String title, String body,
          {required bool selected}) =>
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.colors.primaryTint.withValues(alpha: .12)),
            child: Icon(icon, size: 23, color: context.colors.primaryText)),
        const SizedBox(width: 14),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: context.colors.white)),
                if (selected)
                  Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                          color: context.colors.primaryTint,
                          borderRadius: BorderRadius.circular(20)),
                      child: const Text('Shown now',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF25163D)))),
              ]),
          const SizedBox(height: 5),
          Text(body,
              style: TextStyle(
                  fontSize: 14, height: 1.5, color: context.colors.light)),
        ])),
      ]);
}
