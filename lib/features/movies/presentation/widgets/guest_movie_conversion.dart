import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'watch_provider_header.dart';

class GuestMovieActions extends StatelessWidget {
  const GuestMovieActions(
      {super.key,
      required this.onLog,
      required this.onSave,
      required this.onShare,
      required this.onSignup,
      required this.saved,
      this.saving = false});
  final VoidCallback onLog, onSave, onShare, onSignup;
  final bool saved, saving;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        FilledButton.icon(
            onPressed: onLog,
            icon: const Icon(Icons.edit_note_outlined),
            label: const Text('Rate & log')),
        const SizedBox(height: 10),
        LayoutBuilder(builder: (context, constraints) {
          final actions = [
            _action(
                context,
                saved ? 'Saved for later' : 'Save for later',
                saved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
                context.colors.warning,
                saving ? null : onSave),
            _action(
                context,
                'Share',
                Icons.ios_share_rounded,
                Theme.of(context).brightness == Brightness.light
                    ? const Color(0xFF16658C)
                    : const Color(0xFF5CC8FF),
                onShare),
          ];
          if (constraints.maxWidth < 300 ||
              MediaQuery.textScalerOf(context).scale(14) > 21) {
            return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [actions[0], const SizedBox(height: 10), actions[1]]);
          }
          return Row(children: [
            Expanded(child: actions[0]),
            const SizedBox(width: 10),
            Expanded(child: actions[1])
          ]);
        }),
        const SizedBox(height: 14),
        Text('Create a free account to keep your diary across devices.',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 14, height: 1.45, color: context.colors.light)),
        TextButton(
            onPressed: onSignup,
            child: const Text('Join Flixie →', style: TextStyle(fontSize: 14))),
      ]);

  Widget _action(BuildContext context, String title, IconData icon, Color color,
          VoidCallback? action) =>
      TextButton.icon(
          onPressed: action,
          style: TextButton.styleFrom(
              backgroundColor: context.colors.surface,
              foregroundColor: context.colors.white,
              minimumSize: const Size(44, 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12))),
          icon: Icon(icon, color: color, size: 22),
          label: Text(title,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)));
}

class GuestMovieWatchOptions extends StatelessWidget {
  const GuestMovieWatchOptions(
      {super.key,
      required this.onSignup,
      required this.onSignin,
      this.region = 'GB'});
  final VoidCallback onSignup, onSignin;
  final String region;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        WatchProviderHeader(region: region, onChange: () async => onSignin()),
        const SizedBox(height: 12),
        Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: BorderRadius.circular(14)),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(Icons.ondemand_video_outlined,
                        size: 30, color: context.colors.primaryText),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          const Text('Where will you watch it?',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          Text(
                              'Join Flixie to check watch options and save your streaming services.',
                              style: TextStyle(
                                  fontSize: 14,
                                  height: 1.45,
                                  color: context.colors.light)),
                        ])),
                  ]),
                  const SizedBox(height: 16),
                  FilledButton(
                      onPressed: onSignup,
                      child: const Text('Join free to see watch options',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w700))),
                  const SizedBox(height: 4),
                  TextButton(
                      onPressed: onSignin,
                      child: Text.rich(
                          TextSpan(children: [
                            TextSpan(
                                text: 'Already a member? ',
                                style: TextStyle(color: context.colors.light)),
                            const TextSpan(
                                text: 'Sign in',
                                style: TextStyle(fontWeight: FontWeight.w600)),
                          ]),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12))),
                ])),
        const SizedBox(height: 8),
        Text('Availability varies by title and country.',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 12, height: 1.4, color: context.colors.light)),
      ]);
}
