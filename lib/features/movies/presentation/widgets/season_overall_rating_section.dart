import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import '../../data/overall_show_rating_service.dart';
import 'title_rating_editor.dart';

/// Optional independent editing below the season score. Never copies a score.
class SeasonOverallRatingSection extends StatefulWidget {
  const SeasonOverallRatingSection(
      {super.key,
      required this.showId,
      required this.onDirtyChanged,
      required this.onBusyChanged,
      this.onSaved,
      this.service = const OverallShowRatingService()});
  final int showId;
  final OverallShowRatingService service;
  final ValueChanged<bool> onDirtyChanged, onBusyChanged;
  final ValueChanged<OverallShowRating>? onSaved;
  @override
  State<SeasonOverallRatingSection> createState() =>
      _SeasonOverallRatingSectionState();
}

class _SeasonOverallRatingSectionState
    extends State<SeasonOverallRatingSection> {
  AuthProvider? _auth;
  String? _viewer;
  OverallShowRating? _value;
  bool _loading = true, _failed = false, _editing = false, _busy = false;
  int _read = 0;
  bool get _current =>
      mounted && _auth?.dbUser?.id == _viewer && _viewer != null;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_auth != null) return;
    _auth = context.read<AuthProvider>();
    _viewer = _auth!.dbUser?.id;
    _auth!.addListener(_accountChanged);
    unawaited(_load());
  }

  void _accountChanged() {
    if (!_current && mounted) {
      setState(() {
        _value = null;
        _editing = false;
      });
    }
  }

  Future<void> _load() async {
    final read = ++_read;
    if (!_current) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final value = await widget.service
          .load(widget.showId, _viewer!)
          .timeout(const Duration(seconds: 10));
      if (_current && read == _read) setState(() => _value = value);
    } catch (_) {
      if (_current && read == _read) setState(() => _failed = true);
    } finally {
      if (_current && read == _read) setState(() => _loading = false);
    }
  }

  Future<void> _save(int score, String? recommendation) async {
    if (!_current || _busy) throw StateError('Your account changed.');
    setState(() => _busy = true);
    widget.onBusyChanged(true);
    try {
      await widget.service
          .save(widget.showId, _viewer!, score, recommendation: recommendation);
      if (!_current) throw StateError('Your account changed.');
      final value =
          OverallShowRating(score: score, recommendation: recommendation);
      setState(() {
        _value = value;
        _editing = false;
      });
      widget.onDirtyChanged(false);
      widget.onSaved?.call(value);
      _auth!.markChanged(ActivityArea.recommendations);
    } finally {
      if (_current) {
        setState(() => _busy = false);
        widget.onBusyChanged(false);
      }
    }
  }

  @override
  void dispose() {
    _read++;
    _auth?.removeListener(_accountChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_current) return const SizedBox.shrink();
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Your overall show rating',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          const Text(
              'What you think of the show so far. Updating it is optional.'),
          if (_loading)
            const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('Loading overall rating…'))
          else if (_failed) ...[
            const SizedBox(height: 8),
            const Text(
                'Your overall rating couldn’t load. You can still rate this season.'),
            TextButton(
                onPressed: _load, child: const Text('Retry overall rating')),
          ] else if (_editing) ...[
            const SizedBox(height: 16),
            TitleRatingEditor(
                showTitle: false,
                title: 'Rate the show overall',
                initialRating: _value?.score,
                initialRecommendation: _value?.recommendation,
                saveLabel: 'Save overall rating',
                onDirtyChanged: widget.onDirtyChanged,
                onSave: _save),
            TextButton(
                onPressed: _busy
                    ? null
                    : () {
                        setState(() => _editing = false);
                        widget.onDirtyChanged(false);
                      },
                child: const Text('Cancel overall edit')),
          ] else
            Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 4,
                children: [
                  Text(
                      _value?.score == null
                          ? 'Not rated yet'
                          : '${_value!.score} / 10',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  TextButton(
                      onPressed: () => setState(() => _editing = true),
                      child: Text(_value?.score == null
                          ? 'Rate the show overall'
                          : 'Update overall rating')),
                ]),
        ]));
  }
}
