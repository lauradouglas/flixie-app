import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

Future<void> showTitleRatingSheet({
  required BuildContext context,
  required WidgetBuilder builder,
}) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheet) => ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * .85),
        // The modal route protects the top and sides only. Keep Android's
        // navigation bar outside the scrollable area, even on short screens.
        child: SafeArea(
          top: false,
          bottom: !kIsWeb && defaultTargetPlatform == TargetPlatform.android,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: builder(sheet),
          ),
        ),
      ),
    );

/// The same score and recommendation controls in a sheet or a full page.
class TitleRatingEditor extends StatefulWidget {
  const TitleRatingEditor(
      {super.key,
      required this.onSave,
      this.initialRating,
      this.onBusyChanged,
      this.initialRecommendation,
      this.onDirtyChanged,
      this.saveLabel = 'Save rating',
      this.showTitle = true,
      this.title = 'Rate this title',
      this.subtitle,
      this.mediaTitle,
      this.posterPath,
      this.metadata,
      this.onClose});
  final Future<void> Function(int, String?) onSave;
  final ValueChanged<bool>? onBusyChanged;
  final ValueChanged<bool>? onDirtyChanged;
  final String saveLabel;
  final bool showTitle;
  final int? initialRating;
  final String? initialRecommendation, subtitle;
  final String title;
  final String? mediaTitle, posterPath, metadata;
  final VoidCallback? onClose;
  @override
  State<TitleRatingEditor> createState() => _TitleRatingEditorState();
}

class _TitleRatingEditorState extends State<TitleRatingEditor> {
  late int? _rating = widget.initialRating;
  late String? _recommendation = widget.initialRecommendation;
  bool _busy = false;
  String? _error;
  void _changed(VoidCallback change) {
    setState(change);
    widget.onDirtyChanged?.call(_rating != widget.initialRating ||
        (_recommendation ?? 'neutral') !=
            (widget.initialRecommendation ?? 'neutral'));
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    widget.onBusyChanged?.call(true);
    try {
      await widget.onSave(_rating!, _recommendation);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Your rating couldn’t be saved. Try again.');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        widget.onBusyChanged?.call(false);
      }
    }
  }

  Widget _scoreButton(int score) => TextButton(
      onPressed: _busy ? null : () => _changed(() => _rating = score),
      style: TextButton.styleFrom(
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(vertical: 12),
          backgroundColor: score == _rating
              ? context.colors.primaryText
              : context.colors.surfaceElevated,
          foregroundColor:
              score == _rating ? const Color(0xFF271140) : context.colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
      child: Semantics(
          selected: score == _rating,
          label: '$score out of 10',
          excludeSemantics: true,
          child: score <= (_rating ?? 0)
              ? Icon(Icons.star_rounded,
                  key: ValueKey('rating-star-$score'),
                  size: 20,
                  color: context.colors.warning)
              : Text('$score',
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700))));

  Widget _recommendationButton((String, String, IconData) option) {
    final selected = (_recommendation ?? 'neutral') == option.$1;
    final accent = option.$1 == 'recommend'
        ? context.colors.success
        : option.$1 == 'avoid'
            ? context.colors.danger
            : context.colors.primaryText;
    return TextButton(
        onPressed:
            _busy ? null : () => _changed(() => _recommendation = option.$1),
        style: TextButton.styleFrom(
            minimumSize: const Size(44, 44),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
            foregroundColor: selected ? accent : context.colors.light,
            backgroundColor: selected
                ? accent.withValues(alpha: .12)
                : context.colors.surfaceElevated,
            shape: const RoundedRectangleBorder(),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap),
        child: Semantics(
            selected: selected,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(option.$3, size: 16),
              const SizedBox(width: 5),
              Flexible(
                  child: Text(option.$2,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600))),
            ])));
  }

  @override
  Widget build(BuildContext context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.onClose != null) ...[
              Center(
                  child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                          color: context.colors.medium,
                          borderRadius: BorderRadius.circular(4)))),
              const SizedBox(height: 8),
            ],
            if (widget.showTitle) ...[
              Row(children: [
                if (widget.onClose != null) const SizedBox(width: 48),
                Expanded(
                    child: Text(widget.title,
                        textAlign: widget.onClose != null
                            ? TextAlign.center
                            : TextAlign.start,
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w700))),
                if (widget.onClose != null)
                  IconButton(
                      onPressed: widget.onClose,
                      tooltip: 'Close',
                      icon: const Icon(Icons.close)),
              ]),
              const SizedBox(height: 16),
            ],
            if (widget.mediaTitle != null) ...[
              Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                if (widget.posterPath?.isNotEmpty == true) ...[
                  ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: CachedNetworkImage(
                          imageUrl:
                              'https://image.tmdb.org/t/p/w342${widget.posterPath}',
                          width: 80,
                          height: 120,
                          fit: BoxFit.contain,
                          errorWidget: (_, __, ___) => const SizedBox(
                              width: 80, height: 120, child: Icon(Icons.tv)))),
                  const SizedBox(width: 14),
                ],
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(widget.mediaTitle!,
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w700)),
                      if (widget.metadata?.isNotEmpty == true) ...[
                        const SizedBox(height: 4),
                        Text(widget.metadata!,
                            style: TextStyle(
                                fontSize: 12, color: context.colors.light)),
                      ],
                      if (widget.subtitle != null) ...[
                        const SizedBox(height: 12),
                        Text(widget.subtitle!,
                            style: TextStyle(
                                fontSize: 14, color: context.colors.light)),
                      ],
                    ])),
              ]),
              const SizedBox(height: 16),
              Divider(height: 1, color: context.colors.tabBarBorder),
              const SizedBox(height: 16),
            ] else if (widget.subtitle != null) ...[
              Text(widget.subtitle!),
              const SizedBox(height: 16),
            ],
            Row(children: [
              const Expanded(
                  child: Text('Your rating',
                      style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700))),
              Icon(Icons.star_rounded, color: context.colors.warning, size: 22),
              const SizedBox(width: 5),
              Text(_rating == null ? '— / 10' : '$_rating / 10',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 12),
            for (var row = 0; row < 2; row++) ...[
              Row(children: [
                for (var column = 0; column < 5; column++) ...[
                  if (column > 0) const SizedBox(width: 8),
                  Expanded(child: _scoreButton(row * 5 + column + 1)),
                ],
              ]),
              if (row == 0) const SizedBox(height: 8),
            ],
            const SizedBox(height: 20),
            Row(children: [
              const Expanded(
                  child: Text('Would you recommend it?',
                      style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600))),
              Text('Optional',
                  style: TextStyle(fontSize: 12, color: context.colors.light)),
            ]),
            const SizedBox(height: 10),
            LayoutBuilder(builder: (context, constraints) {
              final stack = constraints.maxWidth < 300 ||
                  MediaQuery.textScalerOf(context).scale(1) > 1.4;
              final options = [
                for (final option in [
                  ('recommend', 'Yes', Icons.thumb_up_alt_outlined),
                  ('neutral', 'No opinion', Icons.remove_rounded),
                  ('avoid', 'No', Icons.thumb_down_alt_outlined)
                ])
                  _recommendationButton(option),
              ];
              return Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: context.colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: context.colors.tabBarBorder),
                ),
                child: stack
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                            for (var i = 0; i < options.length; i++) ...[
                              if (i > 0)
                                Divider(
                                    height: 1,
                                    color: context.colors.tabBarBorder),
                              options[i],
                            ],
                          ])
                    : IntrinsicHeight(
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                            for (var i = 0; i < options.length; i++) ...[
                              if (i > 0)
                                VerticalDivider(
                                    width: 1,
                                    thickness: 1,
                                    color: context.colors.tabBarBorder),
                              Expanded(child: options[i]),
                            ],
                          ])),
              );
            }),
            const SizedBox(height: 16),
            if (_error != null) Text(_error!, semanticsLabel: _error),
            FilledButton(
                style: FilledButton.styleFrom(
                    disabledBackgroundColor: context.colors.surfaceElevated,
                    disabledForegroundColor: context.colors.medium),
                onPressed: _busy || _rating == null ? null : _save,
                child: Text(_busy ? 'Saving…' : widget.saveLabel)),
          ]);
}
