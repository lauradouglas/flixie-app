import 'package:flixie_app/l10n/localization.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import '../../models/avatar_border.dart';
import 'avatar_border_picker.dart';
import 'profile_avatar_view.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/widgets/flixie_editor_sheet.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/profile/data/avatar_service.dart';
import 'package:flixie_app/features/profile/presentation/widgets/avatar_picker.dart';
import 'package:flixie_app/models/profile_avatar.dart';

Future<void> showCustomiseAvatarSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: context.colors.surface,
      builder: (_) => const ChangeAvatarSheet(),
    );

class ChangeAvatarSheet extends StatefulWidget {
  const ChangeAvatarSheet({super.key});
  @override
  State<ChangeAvatarSheet> createState() => _ChangeAvatarSheetState();
}

class _ChangeAvatarSheetState extends State<ChangeAvatarSheet> {
  List<ProfileAvatar> _avatars = const [];
  int? _selectedId;
  bool _loading = true, _saving = false;
  int _tab = 0;
  late String _border, _originalBorder;
  String? _loadError, _saveError;
  late final AuthProvider _auth;
  late final String? _viewer;
  late final ProfileAvatar? _original;
  bool get _active => mounted && _auth.dbUser?.id == _viewer && _viewer != null;
  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthProvider>();
    _viewer = _auth.dbUser?.id;
    _original = _auth.dbUser?.avatar;
    _selectedId = _original?.id;
    _border = _originalBorder =
        selectedAvatarBorder(_auth.dbUser?.profileBadges ?? const []);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final avatars = await AvatarService.getAvatars();
      if (_active) setState(() => _avatars = avatars);
    } catch (_) {
      if (mounted) setState(() => _loadError = 'Unable to load avatars.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (_saving || !_active) return;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final auth = _auth, viewer = _viewer, original = _original;
    try {
      final avatar = _selectedId != null && _selectedId != _original?.id
          ? await AvatarService.selectAvatar(_selectedId!)
          : _auth.dbUser?.avatar;
      if (!mounted || !_active) return;
      auth.updateCachedUser(auth.dbUser!.copyWith(avatar: avatar));
      if (_border != _originalBorder) {
        await ApiClient.patch('/users/me/avatar-border',
            body: {'border': _border});
        if (!_active) return;
        await auth.refreshDbUser();
        if (!_active) return;
      }
      if (!mounted) return;
      Navigator.pop(context);
      var undoing = false;
      Future<void> undo() async {
        if (undoing ||
            auth.dbUser?.id != viewer ||
            auth.dbUser?.avatar?.id != avatar?.id) {
          return;
        }
        undoing = true;
        try {
          if (original == null) {
            await AvatarService.removeAvatar();
          } else {
            await AvatarService.selectAvatar(original.id);
          }
          if (auth.dbUser?.id != viewer ||
              auth.dbUser?.avatar?.id != avatar?.id) {
            return;
          }
          auth.updateCachedUser(auth.dbUser!
              .copyWith(avatar: original, clearAvatar: original == null));
          if (messenger.mounted) {
            messenger.showFlixieToast(FlixieToast(
                type: FlixieToastType.success,
                content: const Text('Previous avatar restored')));
          }
        } catch (_) {
          if (messenger.mounted && auth.dbUser?.id == viewer) {
            messenger.showFlixieToast(FlixieToast(
                type: FlixieToastType.error,
                content: const Text('Couldn’t restore your avatar.'),
                action: SnackBarAction(label: 'Retry', onPressed: undo)));
          }
        } finally {
          undoing = false;
        }
      }

      messenger.showFlixieToast(FlixieToast(
          type: FlixieToastType.success,
          persist: false,
          duration: const Duration(seconds: 5),
          content: Text(context.l10n.avatarCustomisationSaved),
          action: original?.id == avatar?.id
              ? null
              : SnackBarAction(label: 'Undo', onPressed: undo)));
    } catch (_) {
      if (mounted) {
        setState(() => _saveError =
            'Couldn’t save your avatar. Your selection is still here.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => FlixieEditorSheet(
      title: context.l10n.customiseAvatar,
      compact: true,
      dirty: _selectedId != _original?.id || _border != _originalBorder,
      busy: _saving,
      saveLabel: 'Save changes',
      onSave: _loading ? null : _save,
      error: _saveError,
      child: Column(children: [
        Row(children: [
          for (final (index, label) in ['Avatars', 'Borders'].indexed)
            Expanded(
                child: InkWell(
              onTap: () => setState(() => _tab = index),
              child: Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                    border: Border(
                        bottom: BorderSide(
                            width: _tab == index ? 2 : 1,
                            color: _tab == index
                                ? context.colors.primaryText
                                : context.colors.tabBarBorder))),
                child: Text(label,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            _tab == index ? FontWeight.w600 : FontWeight.w400,
                        color: _tab == index
                            ? context.colors.primaryText
                            : context.colors.light)),
              ),
            )),
        ]),
        const SizedBox(height: 16),
        ProfileAvatarView(
          avatar: _avatars.where((a) => a.id == _selectedId).firstOrNull ??
              _original,
          fallbackText: _auth.dbUser?.username.characters.firstOrNull ?? '?',
          fallbackColor: FlixieColors.primary,
          size: 80,
          profileBadges: [
            if (_border != 'NONE') _border,
            '$avatarBorderPrefix$_border'
          ],
        ),
        const SizedBox(height: 8),
        Text('Your preview',
            style: TextStyle(fontSize: 12, color: context.colors.light)),
        const SizedBox(height: 16),
        if (_tab == 0)
          AvatarPicker(
              avatars: _avatars,
              profileBadges: const ['FRAME:NONE'],
              selectedId: _selectedId,
              loading: _loading,
              error: _loadError,
              onRetry: _load,
              onSelected: (avatar) => setState(() {
                    _selectedId = avatar.id;
                    _saveError = null;
                  })),
        if (_tab == 1)
          AvatarBorderPicker(
            embedded: true,
            avatar: _avatars.where((a) => a.id == _selectedId).firstOrNull ??
                _original,
            name: _auth.dbUser?.username ?? '',
            badges: [
              ...?_auth.dbUser?.profileBadges
                  .where((b) => !b.startsWith(avatarBorderPrefix)),
              '$avatarBorderPrefix$_border',
            ],
            save: (_) async {},
            onSelected: (value) => setState(() => _border = value),
          ),
      ]));
}
