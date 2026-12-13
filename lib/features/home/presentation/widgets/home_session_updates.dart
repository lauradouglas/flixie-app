import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/offline_library/presentation/offline_library_screen.dart';
import 'package:flixie_app/features/offline_library/presentation/controllers/offline_library_controller.dart';

/// Notification polling updates this action, not the Home carousels.
class HomeNotificationAction extends StatelessWidget {
  const HomeNotificationAction({super.key});
  @override
  Widget build(BuildContext context) {
    final signedIn =
        context.select<AuthProvider, bool>((auth) => auth.dbUser != null);
    if (!signedIn) return const SizedBox.shrink();
    final count = context
        .select<AuthProvider, int>((auth) => auth.unreadNotificationCount);
    return IconButton(
      icon: Badge(
        isLabelVisible: count > 0,
        label: count < 100 ? Text('$count') : const Text('99+'),
        backgroundColor: FlixieColors.notificationBadge,
        textColor: FlixieColors.onNotificationBadge,
        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
        child: Icon(Icons.notifications_outlined, color: context.colors.light),
      ),
      onPressed: () async {
        final auth = context.read<AuthProvider>();
        await context.push('/notifications');
        if (context.mounted) await auth.refreshNotificationCount();
      },
    );
  }
}

class HomeRefreshStatus extends StatelessWidget {
  const HomeRefreshStatus(
      {super.key, required this.secondaryError, required this.onRetry});
  final ValueNotifier<String?> secondaryError;
  final Future<void> Function() onRetry;
  @override
  Widget build(BuildContext context) {
    final recoveryError =
        context.select<AuthProvider, String?>((auth) => auth.recoveryError);
    final savedCopy =
        context.watch<OfflineLibraryController?>()?.snapshot != null;
    return ValueListenableBuilder<String?>(
      valueListenable: secondaryError,
      builder: (context, sectionError, _) {
        final error = recoveryError ?? sectionError;
        if (error == null) return const SizedBox.shrink();
        return ListTile(
            title: Text(error),
            subtitle: savedCopy
                ? const Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: OfflineLibraryButton())
                : null,
            trailing:
                TextButton(onPressed: onRetry, child: const Text('Retry')));
      },
    );
  }
}
