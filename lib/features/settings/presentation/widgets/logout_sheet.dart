import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/widgets/flixie_prompt_sheet.dart';
import '../../../../core/navigation/current_route.dart';

class LogoutSheet extends StatefulWidget {
  const LogoutSheet({super.key, required this.onSignOut});

  final Future<void> Function() onSignOut;

  @override
  State<LogoutSheet> createState() => _LogoutSheetState();
}

class _LogoutSheetState extends State<LogoutSheet> {
  bool _loggingOut = false;
  String? _error;

  Future<void> _signOut() async {
    if (_loggingOut) return;
    setState(() {
      _loggingOut = true;
      _error = null;
    });
    final router = GoRouter.of(context);
    final location = currentRouterUri(router);
    final route = ModalRoute.of(context);
    final navigator = Navigator.of(context);
    try {
      await widget.onSignOut();
      // Auth may already have removed the sheet. A late native completion
      // must not replace a newer destination with Home.
      if (!mounted || route == null || !route.isCurrent) return;
      navigator.pop();
      // Finish removing the root sheet before replacing Settings, so its
      // dismissal cannot restore the old pushed route over guest Home.
      await route.completed;
      if (router.routerDelegate.navigatorKey.currentState?.mounted == true &&
          currentRouterUri(router) == location) {
        router.go('/');
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loggingOut = false;
        _error = 'Could not finish logging out. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_loggingOut,
      child: FlixiePromptSheetContent(
        title: Text(
          _loggingOut ? 'Logging you out…' : 'Log out of Flixie?',
          style: TextStyle(color: context.colors.white),
        ),
        content: _loggingOut
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text('Please wait…',
                        style: TextStyle(color: context.colors.light)),
                  ],
                ),
              )
            : Text(
                _error ??
                    'Your films, ratings and lists will be here when you sign back in.',
                style: TextStyle(color: context.colors.light),
              ),
        actions: _loggingOut
            ? const []
            : [
                SizedBox(
                  width: double.infinity,
                  child: LayoutBuilder(builder: (context, constraints) {
                    final shape = RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12));
                    final stay = OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 14),
                        foregroundColor: Theme.of(context).colorScheme.primary,
                        side: BorderSide(
                            color: Theme.of(context).colorScheme.primary),
                        shape: shape,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Stay signed in',
                          textAlign: TextAlign.center),
                    );
                    final logout = FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 14),
                        backgroundColor: Color.alphaBlend(
                            Colors.black.withValues(alpha: .2),
                            context.colors.danger),
                        foregroundColor: Colors.white,
                        shape: shape,
                      ),
                      onPressed: _signOut,
                      child: const Text('Log out', textAlign: TextAlign.center),
                    );
                    if (constraints.maxWidth < 320 ||
                        MediaQuery.textScalerOf(context).scale(1) > 1.3) {
                      return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [stay, const SizedBox(height: 12), logout]);
                    }
                    return Row(children: [
                      Expanded(child: stay),
                      const SizedBox(width: 12),
                      Expanded(child: logout)
                    ]);
                  }),
                ),
              ],
      ),
    );
  }
}
