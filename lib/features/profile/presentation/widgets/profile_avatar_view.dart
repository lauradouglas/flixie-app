import '../../models/avatar_border.dart';
import 'package:flixie_app/core/auth/firebase_environment.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:cached_network_image/cached_network_image.dart';

import 'package:flixie_app/models/profile_avatar.dart';
import 'package:flixie_app/core/utils/app_logger.dart';
import 'package:flixie_app/features/profile/data/avatar_service.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_badges.dart';

class ProfileAvatarView extends StatefulWidget {
  const ProfileAvatarView({
    super.key,
    required this.avatar,
    required this.fallbackText,
    required this.fallbackColor,
    this.size = 44,
    this.useFullSize = false,
    this.profileBadges = const [],
    this.imageProvider,
    this.contentSize,
    this.backgroundColor,
  });

  final ProfileAvatar? avatar;
  final String fallbackText;
  final Color fallbackColor;
  final double size;

  /// Opt in to a fixed image size with the person's own frame outside it.
  /// Existing callers retain [size] as their total outer dimension.
  final double? contentSize;
  final Color? backgroundColor;

  /// Selection flows always show the original, even in a compact grid.
  final bool useFullSize;
  final List<String> profileBadges;

  /// Bundled portraits for offline examples; uses the same sizing and badge frame.
  final ImageProvider<Object>? imageProvider;

  @override
  State<ProfileAvatarView> createState() => _ProfileAvatarViewState();
}

class _ProfileAvatarViewState extends State<ProfileAvatarView> {
  static final AvatarUrlResolver _resolver = AvatarUrlResolver();
  Future<String>? _url;
  bool _iconFailed = false;

  double get _outerSize {
    final content = widget.contentSize;
    if (content == null) return widget.size;
    return switch (selectedAvatarBorder(widget.profileBadges)) {
      'BORDER_CHRISTMAS_LIGHTS' => content / .82,
      'FOUNDER' => content + 8,
      'OG_USER' ||
      'VERIFIED' ||
      'EARLY_ADOPTER' ||
      'FOUNDING_FILM_FRIEND' =>
        content + 6,
      _ => content,
    };
  }

  double get _frameWidth => effectiveAvatarBorder(widget.profileBadges)
          .contains('BORDER_CHRISTMAS_LIGHTS')
      ? _outerSize * .09
      : effectiveAvatarBorder(widget.profileBadges).contains('FOUNDER')
          ? 4
          : effectiveAvatarBorder(widget.profileBadges).any(const {
              'OG_USER',
              'VERIFIED',
              'EARLY_ADOPTER',
              'FOUNDING_FILM_FRIEND'
            }.contains)
              ? 3
              : 0;

  // The requested size includes the badge ring, rather than growing around it.
  double get _imageSize =>
      widget.contentSize ?? (_outerSize - _frameWidth * 2).clamp(0, _outerSize);

  bool get _usesIcon =>
      !widget.useFullSize &&
      (widget.contentSize ?? widget.size) <= 48 &&
      !_iconFailed &&
      (widget.avatar?.iconImageUrl != null ||
          widget.avatar?.iconStoragePath != null);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ProfileAvatarView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.avatar?.storagePath != widget.avatar?.storagePath ||
        oldWidget.avatar?.imageUrl != widget.avatar?.imageUrl ||
        oldWidget.avatar?.iconStoragePath != widget.avatar?.iconStoragePath ||
        oldWidget.avatar?.iconImageUrl != widget.avatar?.iconImageUrl ||
        oldWidget.size != widget.size ||
        oldWidget.contentSize != widget.contentSize ||
        oldWidget.useFullSize != widget.useFullSize ||
        oldWidget.imageProvider != widget.imageProvider) {
      _iconFailed = false;
      _load();
    }
  }

  void _load({bool retry = false}) {
    if (widget.imageProvider != null) {
      _url = null;
      return;
    }
    final avatar = widget.avatar;
    if (avatar == null) {
      _url = null;
      return;
    }
    final imageUrl = FirebaseEnvironment.storageImageUrl(
      _usesIcon ? avatar.iconImageUrl : avatar.imageUrl,
      local: FirebaseEnvironment.useEmulators,
      emulatorHost: FirebaseEnvironment.host,
    );
    final storagePath = _usesIcon
        ? avatar.iconStoragePath ?? avatar.storagePath
        : avatar.storagePath;
    _url = imageUrl != null
        ? Future.value(imageUrl)
        : _resolver.resolve(storagePath, retry: retry);
  }

  void _fallBackToOriginal() {
    if (!_usesIcon) return;
    // Image errors arrive during build; change the source after this frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_usesIcon) return;
      setState(() {
        _iconFailed = true;
        _load();
      });
    });
  }

  void _retry() {
    setState(() => _load(retry: true));
  }

  Widget _fallback() => CircleAvatar(
        radius: _imageSize / 2,
        backgroundColor:
            widget.backgroundColor ?? context.colors.surfaceElevated,
        child: Padding(
          padding: EdgeInsets.all(widget.size * .18),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(widget.fallbackText.trim().toUpperCase(),
                style: TextStyle(
                  color: context.colors.primaryText,
                  fontSize: widget.size * .36,
                  fontWeight: FontWeight.w700,
                )),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final content = _buildAvatar();
    final avatar = widget.backgroundColor == null
        ? content
        : ClipOval(
            child: ColoredBox(color: widget.backgroundColor!, child: content));
    return SizedBox.square(
      dimension: _outerSize,
      child: SpecialAvatarFrame(
        badges: widget.profileBadges,
        child: avatar,
      ),
    );
  }

  Widget _buildAvatar() {
    if (widget.imageProvider case final provider?) {
      return ClipOval(
          child: Image(
              image: provider,
              width: _imageSize,
              height: _imageSize,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _fallback()));
    }
    if (_url == null) return _fallback();
    return Semantics(
      image: true,
      label: widget.avatar!.displayName,
      child: FutureBuilder<String>(
        future: _url,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            if (_usesIcon) {
              _fallBackToOriginal();
              return _fallback();
            }
            logger.e(
              'Unable to load avatar ${widget.avatar!.storagePath}: '
              '${snapshot.error}',
            );
            return Semantics(
              button: true,
              label: 'Avatar unavailable. Tap to retry.',
              child: GestureDetector(
                onTap: _retry,
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    _fallback(),
                    Container(
                      decoration: const BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                      ),
                      padding: const EdgeInsets.all(2),
                      child: Icon(
                        Icons.refresh,
                        size: widget.size * .25,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return SizedBox.square(
              dimension: _imageSize,
              child: const Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          }
          return ClipOval(
            child: CachedNetworkImage(
              imageUrl: snapshot.data!,
              width: _imageSize,
              height: _imageSize,
              fit: BoxFit.cover,
              fadeInDuration: const Duration(milliseconds: 120),
              placeholder: (_, __) => _fallback(),
              errorWidget: (_, __, ___) {
                _fallBackToOriginal();
                return _fallback();
              },
            ),
          );
        },
      ),
    );
  }
}
