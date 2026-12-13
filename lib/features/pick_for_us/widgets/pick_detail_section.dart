import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';

/// Optional result context, kept quiet until the viewer asks for more.
class PickDetailSection extends StatelessWidget {
  const PickDetailSection(
      {super.key,
      required this.title,
      required this.icon,
      required this.children});
  final String title;
  final IconData icon;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: context.colors.tabBarBorder));
    return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: ExpansionTile(
          shape: shape,
          collapsedShape: shape,
          backgroundColor: context.colors.surface,
          collapsedBackgroundColor: context.colors.surface,
          tilePadding: const EdgeInsets.symmetric(horizontal: 14),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          expandedAlignment: Alignment.centerLeft,
          textColor: Theme.of(context).colorScheme.onSurface,
          collapsedTextColor: Theme.of(context).colorScheme.onSurface,
          iconColor: const Color(0xffb694f5),
          collapsedIconColor: context.colors.medium,
          leading: Icon(icon, size: 20, color: const Color(0xffb694f5)),
          title: Text(title,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          children: [
            SizedBox(
                width: double.infinity,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: children))
          ],
        ));
  }
}
