import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';

/// Switches between saved titles and the complete watched collection.
class WatchlistLibrarySwitch extends StatelessWidget {
  const WatchlistLibrarySwitch({
    super.key,
    required this.watched,
    required this.onChanged,
  });

  final bool watched;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final icons = box.maxWidth >= 360 &&
            MediaQuery.textScalerOf(context).scale(14) <= 20;
        return Semantics(
          container: true,
          label: 'Your viewing library',
          child: DecoratedBox(
            decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Row(children: [
                for (final (value, label, icon) in [
                  (false, 'Watchlist', Icons.bookmark_outline_rounded),
                  (true, 'Watched', Icons.history_rounded),
                ])
                  Expanded(
                    child: Semantics(
                      selected: value == watched,
                      child: TextButton(
                        key: ValueKey(value
                            ? 'watchlist-view-watched'
                            : 'watchlist-view-saved'),
                        onPressed: () => onChanged(value),
                        style: TextButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 12),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(9)),
                            foregroundColor: value == watched
                                ? context.colors.background
                                : context.colors.light,
                            backgroundColor: value == watched
                                ? context.colors.primaryText
                                : Colors.transparent,
                            textStyle: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (icons) ...[
                              Icon(icon, size: 20),
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                                child:
                                    Text(label, textAlign: TextAlign.center)),
                          ],
                        ),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        );
      });
}
