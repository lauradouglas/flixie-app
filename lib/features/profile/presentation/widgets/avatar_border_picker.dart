import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/models/profile_avatar.dart';
import '../../models/avatar_border.dart';
import 'profile_avatar_view.dart';

Future<void> showAvatarBorderPicker(BuildContext context) async {
  final auth = context.read<AuthProvider>();
  final user = auth.dbUser;
  if (user == null) return;
  await showFlixiePromptSheet<void>(
      context: context,
      maxHeightFraction: .92,
      builder: (_) => AvatarBorderPicker(
          avatar: user.avatar,
          name: user.username,
          badges: user.profileBadges,
          save: (border) async {
            if (auth.dbUser?.id != user.id) throw StateError('Account changed');
            await ApiClient.patch('/users/me/avatar-border',
                body: {'border': border});
            if (auth.dbUser?.id != user.id) throw StateError('Account changed');
            await auth.refreshDbUser();
          }));
}

class AvatarBorderPicker extends StatefulWidget {
  const AvatarBorderPicker(
      {super.key,
      required this.avatar,
      required this.name,
      required this.badges,
      required this.save,
      this.onSelected,
      this.embedded = false});
  final bool embedded;
  final ValueChanged<String>? onSelected;
  final ProfileAvatar? avatar;
  final String name;
  final List<String> badges;
  final Future<void> Function(String) save;
  @override
  State<AvatarBorderPicker> createState() => _AvatarBorderPickerState();
}

class _AvatarBorderPickerState extends State<AvatarBorderPicker> {
  late String selected = selectedAvatarBorder(widget.badges);
  bool saving = false;
  String? error;
  Widget preview(String key, double size) => ProfileAvatarView(
      avatar: widget.avatar,
      fallbackText: widget.name.isEmpty ? '?' : widget.name.characters.first,
      fallbackColor: context.colors.primaryText,
      size: size,
      profileBadges: [if (key != 'NONE') key, '$avatarBorderPrefix$key']);
  Future<void> save() async {
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.save(selected);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          error = 'Couldn’t save your border. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) =>
      Column(mainAxisSize: MainAxisSize.min, children: [
        if (widget.onSelected == null)
          Row(children: [
            const SizedBox(width: 44),
            Expanded(
                child: Text('Choose your border',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: context.colors.white))),
            IconButton(
                onPressed: saving ? null : () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close))
          ]),
        if (!widget.embedded) ...[
          Text('Pick a border you’ve unlocked.',
              style: TextStyle(fontSize: 14, color: context.colors.light)),
          const SizedBox(height: 20),
          preview(selected, 112),
          const SizedBox(height: 8),
          Text(widget.name,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 24),
          const Align(
              alignment: Alignment.centerLeft,
              child: Text('Your borders',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
          const SizedBox(height: 12),
        ],
        LayoutBuilder(builder: (context, constraints) {
          final columns = widget.embedded ||
                  constraints.maxWidth < 320 ||
                  MediaQuery.textScalerOf(context).scale(1) > 1.3
              ? 2
              : 3;
          final width = (constraints.maxWidth - (columns - 1) * 8) / columns;
          return Wrap(spacing: 8, runSpacing: 8, children: [
            for (final entry in avatarBorders.entries
                .where((e) => e.key == 'NONE' || widget.badges.contains(e.key)))
              SizedBox(
                  width: width,
                  child: Semantics(
                      selected: selected == entry.key,
                      button: true,
                      child: Material(
                          color: selected == entry.key
                              ? context.colors.primaryText
                                  .withValues(alpha: .12)
                              : context.colors.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                              onTap: saving
                                  ? null
                                  : () {
                                      setState(() => selected = entry.key);
                                      widget.onSelected?.call(entry.key);
                                    },
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 12),
                                  decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                          color: selected == entry.key
                                              ? context.colors.primaryText
                                              : Colors.transparent)),
                                  child: Column(children: [
                                    Stack(children: [
                                      Center(child: preview(entry.key, 64)),
                                      if (selected == entry.key)
                                        Positioned(
                                            right: 2,
                                            top: 0,
                                            child: Icon(Icons.check_rounded,
                                                size: 16,
                                                color:
                                                    context.colors.primaryText))
                                    ]),
                                    const SizedBox(height: 8),
                                    Text(entry.value.$1,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600)),
                                    const SizedBox(height: 4),
                                    Text(entry.value.$2,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                            fontSize: 11,
                                            color: context.colors.light))
                                  ]))))))
          ]);
        }),
        const SizedBox(height: 20),
        Text('Your badges stay on your profile.',
            style: TextStyle(fontSize: 12, color: context.colors.light)),
        if (error != null)
          Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(error!,
                  style: TextStyle(color: context.colors.primaryText))),
        const SizedBox(height: 16),
        if (widget.onSelected == null)
          SizedBox(
              width: double.infinity,
              child: FilledButton(
                  onPressed: saving ? null : save,
                  style: FilledButton.styleFrom(
                      backgroundColor: FlixieColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(44, 48)),
                  child: Text(saving ? 'Saving…' : 'Save border'))),
      ]);
}
