import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_wordmark.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import '../widgets/discovery_choice.dart';

/// Optional introduction. Direct links and pending guest actions are untouched.
class DiscoveryWelcomeScreen extends StatelessWidget {
  const DiscoveryWelcomeScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.colors.background,
        body: SafeArea(
            child: Center(
                child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Column(children: [
            Padding(
                padding: const EdgeInsets.fromLTRB(22, 8, 14, 0),
                child: Row(children: [
                  const Expanded(
                      child: Align(
                          alignment: Alignment.centerLeft,
                          child: FittedBox(
                              fit: BoxFit.scaleDown, child: FlixieWordmark()))),
                  TextButton(
                      onPressed: () => context.go('/'),
                      child: const Text('Skip')),
                ])),
            Expanded(
                child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Image.asset('assets/icon/pip_emote_thumbs_up.png',
                              height: 78,
                              fit: BoxFit.contain,
                              semanticLabel: 'Pip welcomes you'),
                          const SizedBox(height: 16),
                          Text('Your next watch\nstarts here.',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineLarge
                                  ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      height: 1.12,
                                      letterSpacing: -.7)),
                          const SizedBox(height: 12),
                          const Text('What would you like to do first?'),
                          const SizedBox(height: 20),
                          for (final (title, description, icon, path) in const [
                            (
                              'Find something to watch',
                              'A film or show for your kind of night.',
                              Icons.search_rounded,
                              '/search?focus=1'
                            ),
                            (
                              'Remember what I’ve watched',
                              'Keep the films, dates and little details.',
                              Icons.edit_note_rounded,
                              '/guest-diary'
                            ),
                            (
                              'Keep up with my shows',
                              'Track episodes and pick up where I left off.',
                              Icons.live_tv_outlined,
                              '/search?mode=shows&focus=1'
                            ),
                            (
                              'Watch with my people',
                              'Choose a film and make a plan.',
                              Icons.people_outline_rounded,
                              '/explore-flixie?topic=picker'
                            ),
                          ])
                            Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: DiscoveryChoice(
                                    title: title,
                                    description: description,
                                    icon: icon,
                                    filled: true,
                                    onTap: () => context.push(path))),
                          TextButton(
                              onPressed: () =>
                                  showMoreDiscoveryChoices(context),
                              child: const Text('More ways to enjoy Flixie')),
                          TextButton(
                              onPressed: () => context.go('/'),
                              child: const Text('I’ll have a look around')),
                          const Divider(),
                          TextButton(
                              onPressed: () {
                                GuestAccess.beginGeneralSignup('home');
                                context.push('/auth/signup?entry=welcome');
                              },
                              child: const Text('Create account')),
                          TextButton(
                              onPressed: () {
                                GuestAccess.clear();
                                context.push('/auth/login');
                              },
                              child: const Text('Already a member? Sign in')),
                        ]))),
          ]),
        ))),
      );
}
