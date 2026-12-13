import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_editor_sheet.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import '../../data/overall_show_rating_service.dart';
import 'season_overall_rating_section.dart';

class SeasonRatingSheet extends StatefulWidget {
  const SeasonRatingSheet(
      {super.key,
      required this.showTitle,
      required this.seasonNumber,
      required this.onSave,
      this.initialRating,
      this.overallRating,
      this.showId,
      this.overallService = const OverallShowRatingService(),
      this.onOverallSaved,
      this.showOverallRating = true});
  final String showTitle;
  final int seasonNumber;
  final double? initialRating;
  final int? overallRating;
  final int? showId;
  final OverallShowRatingService overallService;
  final ValueChanged<OverallShowRating>? onOverallSaved;

  /// Hide the score row when this surface has not loaded the overall rating.
  final bool showOverallRating;
  final Future<void> Function(double?) onSave;
  @override
  State<SeasonRatingSheet> createState() => _SeasonRatingSheetState();
}

class _SeasonRatingSheetState extends State<SeasonRatingSheet> {
  late double? _rating = widget.initialRating;
  bool _busy = false;
  bool _overallDirty = false, _overallBusy = false;
  String? _error;

  Future<void> _save({bool remove = false}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSave(remove ? null : _rating);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() =>
            _error = 'Your season rating couldn’t be saved. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    final confirmed = await showFlixiePromptSheet<bool>(
        context: context,
        builder: (sheet) => FlixiePromptSheetContent(
                title: const Text('Remove season rating?'),
                content: Text(
                    'Your rating for Season ${widget.seasonNumber} will be removed.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(sheet, false),
                      child: const Text('Keep rating')),
                  FilledButton(
                      onPressed: () => Navigator.pop(sheet, true),
                      child: const Text('Remove rating')),
                ]));
    if (confirmed == true && mounted) await _save(remove: true);
  }

  @override
  Widget build(BuildContext context) => FlixieEditorSheet(
      title: 'Rate Season ${widget.seasonNumber}',
      dirty: _rating != widget.initialRating || _overallDirty,
      busy: _busy || _overallBusy,
      error: _error,
      saveLabel: 'Save season rating',
      onSave: _rating == null || _overallDirty ? null : () => _save(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(widget.showTitle, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 24),
        Semantics(
            liveRegion: true,
            child: Text(
                _rating == null
                    ? 'Choose a score'
                    : '${_rating!.toStringAsFixed(1)} / 10',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    fontSize: _rating == null ? 24 : 42,
                    color: context.colors.warning))),
        const SizedBox(height: 12),
        Slider(
            value: _rating ?? 5,
            min: 1,
            max: 10,
            divisions: 18,
            label: _rating?.toStringAsFixed(1),
            semanticFormatterCallback: (value) =>
                '${value.toStringAsFixed(1)} out of 10',
            activeColor: context.colors.warning,
            onChanged: (value) => setState(() => _rating = value)),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Flexible(
              child: Text('1 · Not for me',
                  style: Theme.of(context).textTheme.bodySmall)),
          const SizedBox(width: 16),
          Flexible(
              child: Text('10 · Loved it',
                  textAlign: TextAlign.end,
                  style: Theme.of(context).textTheme.bodySmall)),
        ]),
        const SizedBox(height: 24),
        Divider(color: context.colors.tabBarBorder),
        if (widget.showId != null)
          SeasonOverallRatingSection(
              showId: widget.showId!,
              service: widget.overallService,
              onSaved: widget.onOverallSaved,
              onDirtyChanged: (value) => setState(() => _overallDirty = value),
              onBusyChanged: (value) => setState(() => _overallBusy = value))
        else if (widget.showOverallRating)
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    const Text('Your overall show rating'),
                    Text(
                        widget.overallRating == null
                            ? 'Not rated yet'
                            : '${widget.overallRating} / 10',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ])),
        Text('Season ratings are separate from your overall show rating.',
            style: Theme.of(context).textTheme.bodySmall),
        if (_overallDirty)
          const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                  'Save or cancel your overall edit before saving this season.')),
        if (widget.initialRating != null) ...[
          const SizedBox(height: 12),
          TextButton(
              onPressed: _overallDirty || _overallBusy ? null : _remove,
              child: const Text('Remove season rating')),
        ],
        const SizedBox(height: 12),
      ]));
}
