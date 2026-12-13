import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';

/// Ten explicit scores in two balanced rows, with accessible tile targets.
class ReviewRatingTiles extends StatelessWidget {
  const ReviewRatingTiles(
      {super.key, required this.rating, required this.onSelected});
  final int? rating;
  final ValueChanged<int>? onSelected;

  @override
  Widget build(BuildContext context) => Column(children: [
        for (var row = 0; row < 2; row++) ...[
          if (row > 0) const SizedBox(height: 8),
          Row(children: [
            for (var column = 0; column < 5; column++) ...[
              if (column > 0) const SizedBox(width: 8),
              Expanded(child: _tile(context, row * 5 + column + 1)),
            ],
          ]),
        ],
      ]);

  Widget _tile(BuildContext context, int value) {
    final selected = rating == value;
    return Semantics(
        button: true,
        selected: selected,
        label: 'Rate $value out of 10',
        child: Material(
            key: ValueKey('review-rating-$value'),
            color: selected
                ? context.colors.primaryTint
                : context.colors.surfaceElevated,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(
                    color: selected
                        ? context.colors.primaryTint
                        : context.colors.tabBarBorder)),
            child: InkWell(
                onTap: onSelected == null ? null : () => onSelected!(value),
                borderRadius: BorderRadius.circular(10),
                child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Center(
                        child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Text('$value',
                                style: TextStyle(
                                    fontSize: 14,
                                    color: selected
                                        ? const Color(0xFF25163D)
                                        : context.colors.white,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500))))))));
  }
}
