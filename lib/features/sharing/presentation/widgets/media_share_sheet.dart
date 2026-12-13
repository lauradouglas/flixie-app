import 'package:flutter/material.dart';

/// Keeps the editable composer inside the space above the keyboard. The entire
/// form remains scrollable on small screens and at larger system text sizes.
Future<T?> showMediaShareSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) =>
    showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .9,
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(child: builder(context)),
          ),
        ),
      ),
    );
