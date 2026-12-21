import 'package:flutter/material.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/models/movie_list.dart';
import '../movie_lists/list_editor_layout.dart';

class MovieListVisibilitySheet extends StatefulWidget {
  const MovieListVisibilitySheet({
    super.key,
    required this.visibility,
    required this.onSave,
  });

  final String visibility;
  final Future<bool> Function(String) onSave;

  @override
  State<MovieListVisibilitySheet> createState() =>
      _MovieListVisibilitySheetState();
}

class _MovieListVisibilitySheetState extends State<MovieListVisibilitySheet> {
  late String _selected = widget.visibility;
  bool _saving = false;
  bool _failed = false;

  Future<void> _save() async {
    if (_saving || _selected == widget.visibility) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    var saved = false;
    try {
      saved = await widget.onSave(_selected);
    } catch (_) {
      // Keep the selected draft available for another attempt.
    }
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_saving,
        child: FlixiePromptSheetContent(
          title: const Text('List visibility'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AbsorbPointer(
                absorbing: _saving,
                child: ListChoiceGroup(
                  value: _selected,
                  title: 'Who can see it?',
                  items: const [
                    DropdownMenuItem(
                        value: ListVisibility.private, child: Text('Private')),
                    DropdownMenuItem(
                        value: ListVisibility.friends,
                        child: Text('Friends only')),
                    DropdownMenuItem(
                        value: ListVisibility.public, child: Text('Public')),
                  ],
                  onChanged: (value) {
                    if (_saving || value == null) return;
                    setState(() {
                      _selected = value;
                      _failed = false;
                    });
                  },
                ),
              ),
              if (_failed) ...[
                const SizedBox(height: 16),
                Semantics(
                  liveRegion: true,
                  child: Text(
                      'Couldn’t update visibility. Your choice is still here; try again.',
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error)),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed:
                  _saving ? null : () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed:
                  _saving || _selected == widget.visibility ? null : _save,
              child: Text(_saving ? 'Saving…' : 'Save'),
            ),
          ],
        ),
      );
}
