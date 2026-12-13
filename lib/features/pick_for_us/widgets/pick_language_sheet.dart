import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/original_language.dart';

/// A choice changes only the originating picker session, never account settings.
class PickLanguageSheet extends StatefulWidget {
  const PickLanguageSheet({super.key, this.selected = const []});
  final List<String> selected;
  @override
  State<PickLanguageSheet> createState() => _PickLanguageSheetState();
}

class _PickLanguageSheetState extends State<PickLanguageSheet> {
  String query = '';
  late final selected = widget.selected.toSet();
  @override
  Widget build(BuildContext context) {
    final languages = originalLanguages.entries
        .where((entry) =>
            entry.value.toLowerCase().contains(query.toLowerCase()) ||
            entry.key == query.toLowerCase())
        .toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .75,
      child: Column(children: [
        Expanded(
            child: CustomScrollView(slivers: [
          SliverToBoxAdapter(
              child: Column(children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(children: [
                const Expanded(
                    child: Text('Original languages',
                        style: TextStyle(
                            fontSize: 24, fontWeight: FontWeight.w800))),
                IconButton(
                    tooltip: 'Close language choices',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Text(
                  'Match any selected language. This is the original language, not available dubbing or subtitles.',
                  style: Theme.of(context).textTheme.bodyMedium),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                decoration: const InputDecoration(
                    labelText: 'Find a language',
                    prefixIcon: Icon(Icons.search)),
                onChanged: (value) => setState(() => query = value.trim()),
              ),
            ),
            const SizedBox(height: 8),
          ])),
          SliverList.list(children: [
            _choice('Any language', null),
            for (final language in languages)
              _choice(language.value, language.key),
            if (languages.isEmpty)
              const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No languages match your search.')),
          ]),
        ])),
        Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: LayoutBuilder(builder: (context, constraints) {
              final reset = TextButton(
                  onPressed: () => setState(selected.clear),
                  child: const Text('Reset', style: TextStyle(fontSize: 14)));
              final apply = FilledButton(
                  onPressed: () =>
                      Navigator.pop(context, selected.toList()..sort()),
                  child: Text(
                      selected.isEmpty
                          ? 'Keep any language'
                          : 'Apply (${selected.length})',
                      style: const TextStyle(fontSize: 14)));
              if (constraints.maxWidth < 290 ||
                  MediaQuery.textScalerOf(context).scale(14) > 20) {
                return Column(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(width: double.infinity, child: apply),
                  reset,
                ]);
              }
              return Row(children: [
                reset,
                const SizedBox(width: 16),
                Expanded(child: apply)
              ]);
            })),
      ]),
    );
  }

  Widget _choice(String label, String? code) => CheckboxListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      title: Text(label, style: const TextStyle(fontSize: 14)),
      value: code == null ? selected.isEmpty : selected.contains(code),
      activeColor: context.colors.primary,
      onChanged: (_) => setState(() {
            if (code == null) {
              selected.clear();
            } else if (!selected.remove(code)) {
              selected.add(code);
            }
          }));
}
