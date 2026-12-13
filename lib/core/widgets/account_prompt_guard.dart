import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';

/// Immediately hides private prompt content and removes only its own route.
class AccountPromptGuard extends StatelessWidget {
  const AccountPromptGuard(
      {super.key, required this.owner, required this.child});
  final String owner;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (context.watch<AuthProvider>().dbUser?.id == owner) return child;
    final route = ModalRoute.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted && route != null && route.isActive) {
        route.navigator?.removeRoute(route);
      }
    });
    return const SizedBox.shrink();
  }
}
