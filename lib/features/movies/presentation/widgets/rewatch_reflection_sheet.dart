import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';

String reflectionDate(String? value) {
  final date = DateTime.tryParse(value ?? '')?.toLocal();
  if (date == null) return 'Date not recorded';
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December'
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

String reflectionRating(double? value) => value == null
    ? 'Not rated'
    : '${value.toStringAsFixed(value % 1 == 0 ? 0 : 1)} / 10';

class RewatchReflectionSheet extends StatefulWidget {
  const RewatchReflectionSheet(
      {super.key,
      required this.previous,
      required this.current,
      required this.onSave,
      this.initialBody = '',
      this.movieTitle,
      this.onHistory});
  final MovieWatchEntry previous, current;
  final Future<void> Function(String body) onSave;
  final String initialBody;
  final String? movieTitle;
  final VoidCallback? onHistory;
  @override
  State<RewatchReflectionSheet> createState() => _RewatchReflectionSheetState();
}

class _RewatchReflectionSheetState extends State<RewatchReflectionSheet> {
  late final TextEditingController _note =
      TextEditingController(text: widget.initialBody);
  bool _saving = false, _saved = false;
  String? _error;
  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final body = _note.text.trim();
    if (body.isEmpty) {
      setState(() => _error = 'Add a few words, or skip this reflection.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(body);
      if (mounted) setState(() => _saved = true);
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'Your watch is saved. Couldn’t save the reflection. Your text is still here—try again.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors,
        same = widget.previous.rating != null &&
            widget.previous.rating == widget.current.rating;
    final oldNote = widget.previous.notes?.trim();
    return PopScope(
        canPop: !_saving,
        child: Padding(
            padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom),
            child: Container(
                height: (MediaQuery.sizeOf(context).height -
                        MediaQuery.viewInsetsOf(context).bottom) *
                    .9,
                decoration: BoxDecoration(
                    color: colors.background,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(28))),
                child: Column(children: [
                  const SizedBox(height: 10),
                  Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                          color: colors.medium.withValues(alpha: .4),
                          borderRadius: BorderRadius.circular(4))),
                  Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 12, 0),
                      child: Row(children: [
                        Expanded(
                            child: Text(widget.movieTitle ?? 'Then & now',
                                style: TextStyle(
                                    color: colors.medium, fontSize: 14))),
                        IconButton(
                            onPressed: _saving
                                ? null
                                : () => Navigator.of(context).pop(),
                            tooltip: 'Close reflection',
                            icon: const Icon(Icons.close))
                      ])),
                  Expanded(
                      child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (_saved) ...[
                                  Icon(Icons.check_circle_outline,
                                      color: colors.primaryText, size: 36),
                                  const SizedBox(height: 16),
                                  Text('Another chapter with this film.',
                                      style: TextStyle(
                                          fontSize: 26,
                                          fontWeight: FontWeight.w800,
                                          color: colors.light)),
                                  const SizedBox(height: 12),
                                  Text(
                                      'Reflection saved privately. Your earlier watch and rating stay in your history.',
                                      style: TextStyle(
                                          color: colors.medium,
                                          fontSize: 14,
                                          height: 1.5)),
                                  const SizedBox(height: 24),
                                  Text(_note.text.trim(),
                                      style: TextStyle(
                                          color: colors.light,
                                          fontSize: 14,
                                          height: 1.5))
                                ] else ...[
                                  Text(
                                      widget.previous.rating == null
                                          ? 'How did it feel this time?'
                                          : same
                                              ? 'Same rating. Same feeling?'
                                              : 'A different watch this time?',
                                      style: TextStyle(
                                          fontSize: 26,
                                          fontWeight: FontWeight.w800,
                                          color: colors.light,
                                          height: 1.2)),
                                  const SizedBox(height: 12),
                                  Text(
                                      'Your earlier reaction, alongside how it felt this time.',
                                      style: TextStyle(
                                          color: colors.medium,
                                          fontSize: 14,
                                          height: 1.5)),
                                  const SizedBox(height: 24),
                                  Container(
                                      padding: const EdgeInsets.all(20),
                                      decoration: BoxDecoration(
                                          color: const Color(0xfff4edf9),
                                          borderRadius:
                                              BorderRadius.circular(18)),
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            LayoutBuilder(
                                                builder: (context, box) {
                                              final cells = [
                                                _score(
                                                    reflectionDate(widget
                                                        .previous.watchedAt),
                                                    widget.previous.rating),
                                                _score(
                                                    reflectionDate(widget
                                                        .current.watchedAt),
                                                    widget.current.rating)
                                              ];
                                              return box.maxWidth < 260 ||
                                                      MediaQuery.textScalerOf(
                                                                  context)
                                                              .scale(1) >
                                                          1.5
                                                  ? Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment.start,
                                                      children: [
                                                          cells[0],
                                                          const SizedBox(
                                                              height: 18),
                                                          cells[1]
                                                        ])
                                                  : Row(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                          Expanded(
                                                              child: cells[0]),
                                                          const SizedBox(
                                                              width: 20),
                                                          Expanded(
                                                              child: cells[1])
                                                        ]);
                                            }),
                                            if (oldNote?.isNotEmpty ==
                                                true) ...[
                                              const SizedBox(height: 18),
                                              const Divider(
                                                  color: Color(0xffd6c7e5)),
                                              const SizedBox(height: 12),
                                              const Text('You wrote then',
                                                  style: TextStyle(
                                                      color: Color(0xff67547d),
                                                      fontSize: 12)),
                                              const SizedBox(height: 8),
                                              Text(oldNote!,
                                                  style: const TextStyle(
                                                      color: Color(0xff302044),
                                                      fontSize: 14,
                                                      height: 1.5))
                                            ]
                                          ])),
                                  const SizedBox(height: 24),
                                  Text(
                                      same
                                          ? 'Did anything land differently?'
                                          : 'What felt different?',
                                      style: TextStyle(
                                          color: colors.light,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 10),
                                  TextField(
                                      controller: _note,
                                      enabled: !_saving,
                                      minLines: 3,
                                      maxLines: 6,
                                      maxLength: 1000,
                                      style: TextStyle(
                                          color: colors.light,
                                          fontSize: 14,
                                          height: 1.5),
                                      decoration: InputDecoration(
                                          hintText:
                                              'A scene you noticed. A feeling that changed…',
                                          filled: true,
                                          fillColor: colors.surfaceElevated,
                                          border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(14)))),
                                  Row(children: [
                                    Icon(Icons.lock_outline,
                                        size: 15, color: colors.medium),
                                    const SizedBox(width: 8),
                                    Expanded(
                                        child: Text(
                                            'Private reflection · only you',
                                            style: TextStyle(
                                                color: colors.medium,
                                                fontSize: 12)))
                                  ]),
                                  const SizedBox(height: 16),
                                  Text(
                                      'Your rewatch is already logged. This part is optional.',
                                      style: TextStyle(
                                          color: colors.medium,
                                          fontSize: 14,
                                          height: 1.5)),
                                  if (_error != null) ...[
                                    const SizedBox(height: 12),
                                    Text(_error!,
                                        style: TextStyle(
                                            color: colors.danger,
                                            fontSize: 14,
                                            height: 1.5))
                                  ]
                                ]
                              ]))),
                  Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            FilledButton(
                                style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xffbd98f7),
                                    foregroundColor: const Color(0xff23172f)),
                                onPressed: _saving
                                    ? null
                                    : _saved
                                        ? () {
                                            Navigator.of(context).pop();
                                            widget.onHistory?.call();
                                          }
                                        : _save,
                                child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12),
                                    child: Text(_saving
                                        ? 'Saving…'
                                        : _saved
                                            ? 'See watch history'
                                            : 'Save reflection'))),
                            if (!_saved)
                              TextButton(
                                  onPressed: _saving
                                      ? null
                                      : () => Navigator.of(context).pop(),
                                  child: const Text('Skip reflection'))
                          ]))
                ]))));
  }

  Widget _score(String date, double? rating) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(date,
            style: const TextStyle(color: Color(0xff67547d), fontSize: 12)),
        const SizedBox(height: 7),
        Text(reflectionRating(rating),
            style: const TextStyle(
                color: Color(0xff302044),
                fontSize: 27,
                fontWeight: FontWeight.w800))
      ]);
}
