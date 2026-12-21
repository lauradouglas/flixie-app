// Offline native preview. Every action stays in memory; no API or account reads.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/features/movies/presentation/widgets/unreleased_movie_prompt.dart';

void main() {
  if (!kDebugMode) throw StateError('Button previews are debug-only.');
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.lightTheme,
    darkTheme: AppTheme.darkTheme,
    home: const _ButtonPreview(),
  ));
}

class _ButtonPreview extends StatefulWidget {
  const _ButtonPreview();

  @override
  State<_ButtonPreview> createState() => _ButtonPreviewState();
}

class _ButtonPreviewState extends State<_ButtonPreview> {
  String _status = 'Actions in this preview do not save anything.';
  final _focused = WidgetStatesController({WidgetState.focused});
  final _hovered = WidgetStatesController({WidgetState.hovered});

  @override
  void dispose() {
    _focused.dispose();
    _hovered.dispose();
    super.dispose();
  }

  Future<void> _confirmation() async {
    final result = await showFlixiePromptSheet<bool>(
      context: context,
      builder: (context) => UnreleasedMoviePrompt(
        title: 'The Odyssey',
        onBack: () => Navigator.pop(context, false),
        onContinue: () => Navigator.pop(context, true),
      ),
    );
    if (mounted) {
      setState(() => _status = 'Preview choice: ${result ?? 'dismissed'}');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.colors.background,
        appBar: AppBar(title: const Text('Secondary buttons')),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(padding: const EdgeInsets.all(20), children: [
                Text('Solid neutral',
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 8),
                const Text('Local preview of the shared app button theme.'),
                const SizedBox(height: 24),
                FilledButton.icon(
                    onPressed: () => setState(() => _status = 'Primary tapped'),
                    icon: const Icon(Icons.search),
                    label: const Text('Find shared titles')),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => setState(() => _status = 'Pair selected'),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Flexible(child: Text('Try this pair')),
                    const SizedBox(width: 10),
                    Icon(Icons.arrow_forward_rounded,
                        size: 18, color: context.colors.primaryText),
                  ]),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                    onPressed: () => setState(() => _status = 'Change tapped'),
                    icon: const Icon(Icons.people_outline),
                    label: const Text('Change people')),
                const SizedBox(height: 12),
                OutlinedButton(
                    onPressed: _confirmation,
                    child: const Text('Open confirmation')),
                const SizedBox(height: 12),
                const OutlinedButton(
                    onPressed: null, child: Text('Finding people…')),
                const SizedBox(height: 12),
                OutlinedButton(
                    statesController: _focused,
                    onPressed: () {},
                    child: const Text('Keyboard focus')),
                const SizedBox(height: 12),
                OutlinedButton(
                    statesController: _hovered,
                    onPressed: () {},
                    child: const Text('Pointer hover')),
                const SizedBox(height: 20),
                Text(_status, style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),
          ),
        ),
      );
}
