import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_page.dart';
import 'package:flutter/material.dart';

import '../../models/app_update.dart';
import 'package:flixie_app/features/guides/presentation/widgets/guide_intro.dart';
import '../widgets/whats_new_prompt.dart';

class WhatsNewScreen extends StatelessWidget {
  const WhatsNewScreen({super.key, this.updates = appUpdates});

  final List<AppUpdate> updates;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return FlixiePageScaffold(
      backgroundColor: context.colors.background,
      appBar: const FlixieTitleAppBar(title: Text('What’s new')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 570),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
            itemCount: updates.length,
            separatorBuilder: (_, __) => const Divider(height: 48),
            itemBuilder: (context, index) {
              final update = updates[index];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (index == 1) ...[
                    Text('Earlier updates', style: theme.titleLarge),
                    const SizedBox(height: 18),
                  ],
                  if (update.walkthrough case final guide?) ...[
                    GuideIntro(guide: guide, title: update.title),
                    const SizedBox(height: 20),
                    GuideActions(
                      onStart: (start) =>
                          showUpdate(context, update, start: start),
                    ),
                  ] else
                    Text(update.title, style: theme.headlineSmall),
                  if (update.notes.isNotEmpty &&
                      update.walkthrough != null) ...[
                    const SizedBox(height: 22),
                    Text('Other improvements', style: theme.titleLarge),
                  ],
                  for (final note in update.notes)
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 7, right: 12),
                              child: Icon(Icons.circle,
                                  size: 7, color: context.colors.primaryText),
                            ),
                            Expanded(
                                child: Text(note, style: theme.bodyMedium)),
                          ]),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
