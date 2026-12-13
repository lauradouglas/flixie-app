import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/startup_wordmark.dart';
import 'package:flixie_app/core/widgets/startup_projection.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/offline_library/presentation/offline_library_screen.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  Widget _actions(AuthProvider auth) => Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            TextButton(
                onPressed: auth.retrySession,
                style: TextButton.styleFrom(
                    minimumSize: const Size(88, 48),
                    foregroundColor: FlixieColors.primaryText),
                child: const Text('Retry')),
            const OfflineLibraryButton(),
          ]);

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: FlixieColors.background),
      child: Scaffold(
        backgroundColor: FlixieColors.background,
        body: LayoutBuilder(builder: (context, box) {
          final error = auth.recoveryError;
          if (error != null &&
              (box.maxHeight < 650 ||
                  MediaQuery.textScalerOf(context).scale(14) > 20)) {
            return SafeArea(
                child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(children: [
                      Expanded(
                          child: SingleChildScrollView(
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                            const StartupWordmark(brightness: Brightness.dark),
                            const SizedBox(height: 24),
                            Text(error,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: FlixieColors.textPrimary,
                                    fontSize: 14,
                                    height: 1.5)),
                          ]))),
                      const SizedBox(height: 8),
                      _actions(auth),
                    ])));
          }
          return Stack(fit: StackFit.expand, children: [
            StartupProjectionFrame(
                showLoading: auth.recoveryError == null,
                loadingLabel: 'Opening Flixie'),
            if (auth.recoveryError case final error?)
              SafeArea(
                  child: Align(
                      alignment: Alignment.bottomCenter,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                            maxHeight: (box.maxHeight / 2 -
                                    114 -
                                    MediaQuery.paddingOf(context).bottom -
                                    40)
                                .clamp(96.0, 320.0)),
                        child: Padding(
                            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                      child: SingleChildScrollView(
                                          child: Semantics(
                                              liveRegion: true,
                                              child: Text(error,
                                                  textAlign: TextAlign.center,
                                                  style: const TextStyle(
                                                      color: FlixieColors
                                                          .textPrimary,
                                                      fontSize: 14,
                                                      height: 1.5))))),
                                  const SizedBox(height: 8),
                                  _actions(auth),
                                ])),
                      ))),
          ]);
        }),
      ),
    );
  }
}
