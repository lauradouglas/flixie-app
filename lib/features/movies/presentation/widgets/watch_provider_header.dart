import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';

class WatchProviderHeader extends StatelessWidget {
  const WatchProviderHeader(
      {super.key,
      this.compact = false,
      required this.region,
      required this.onChange});
  final bool compact;
  final String region;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
              child: Text('Where to watch',
                  style: TextStyle(
                      color: context.colors.white,
                      fontSize: compact ? 18 : 20,
                      fontWeight: FontWeight.w700))),
          const SizedBox(width: 8),
          Semantics(
            label: 'Change watch provider country, $region',
            child: TextButton(
              onPressed: onChange,
              style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 8)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (compact) ...[
                  Icon(Icons.language_rounded,
                      color: context.colors.light, size: 16),
                  const SizedBox(width: 5),
                ],
                Text(region == 'GB' ? 'UK' : region,
                    style: TextStyle(
                        color: compact
                            ? context.colors.light
                            : context.colors.primaryText,
                        fontSize: compact ? 13 : null,
                        fontWeight: FontWeight.w700)),
                if (!compact) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.keyboard_arrow_down_rounded,
                      color: context.colors.primaryText, size: 22)
                ],
              ]),
            ),
          ),
        ],
      );
}
