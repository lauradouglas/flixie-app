import 'package:flutter/material.dart';

/// Keeps the action within reach while the body scrolls. When the keyboard or
/// large text leaves little vertical room, the whole sheet can scroll together.
class FlixieSheetLayout extends StatelessWidget {
  const FlixieSheetLayout({
    super.key,
    required this.header,
    required this.body,
    required this.footer,
    this.bodyKey,
    this.fillHeight = false,
  });

  final Widget header, body, footer;
  final Key? bodyKey;

  /// Keep the header and footer stationary as the content changes.
  final bool fillHeight;

  @override
  Widget build(BuildContext context) {
    final actions = Column(mainAxisSize: MainAxisSize.min, children: [
      const Divider(height: 1),
      Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 8), child: footer),
    ]);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: LayoutBuilder(builder: (context, bounds) {
          final content = Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16), child: body);
          if (bounds.maxHeight <
              170 + MediaQuery.textScalerOf(context).scale(70)) {
            return SingleChildScrollView(
                key: bodyKey,
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [header, content, actions]));
          }
          return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                Flexible(
                    fit: fillHeight ? FlexFit.tight : FlexFit.loose,
                    child: SingleChildScrollView(key: bodyKey, child: content)),
                actions,
              ]);
        }),
      ),
    );
  }
}
