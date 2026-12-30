import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/core/widgets/flixie_wordmark.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/friend_identity.dart';
import 'package:flixie_app/models/friendship.dart';
import '../../models/episode_message.dart';

Future<T?> messageSheet<T>(BuildContext context, String owner, Widget child) =>
    showFlixiePromptSheet<T>(
        context: context,
        maxWidth: 530,
        maxHeightFraction: .88,
        builder: (_) => AccountPromptGuard(owner: owner, child: child));

class MessageHeader extends StatelessWidget {
  const MessageHeader(this.title, {super.key, this.back});
  final String title;
  final VoidCallback? back;
  @override
  Widget build(BuildContext context) => SafeArea(
      bottom: false,
      child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: Row(children: [
            Expanded(
                child: Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                        onPressed: back ?? () => Navigator.maybePop(context),
                        icon: const Icon(Icons.chevron_left),
                        label: Text(title)))),
            if (MediaQuery.textScalerOf(context).scale(14) < 21)
              const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: FlixieWordmark(fontSize: 22))
          ])));
}

class MessageHeading extends StatelessWidget {
  const MessageHeading(this.title, {super.key});
  final String title;
  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
            child:
                Text(title, style: Theme.of(context).textTheme.headlineSmall)),
        IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context))
      ]);
}

class EpisodePoster extends StatelessWidget {
  const EpisodePoster(this.path, {super.key, required this.width});
  final String? path;
  final double width;
  @override
  Widget build(BuildContext context) {
    final url = path;
    final fallback = ColoredBox(
        color: context.colors.surfaceElevated,
        child: const Center(child: Icon(Icons.tv)));
    return ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: SizedBox(
            width: width,
            height: width * 1.5,
            child: url == null || url.isEmpty
                ? fallback
                : CachedNetworkImage(
                    imageUrl: url.startsWith('http')
                        ? url
                        : 'https://image.tmdb.org/t/p/w342$url',
                    fit: BoxFit.contain,
                    errorWidget: (_, __, ___) => fallback)));
  }
}

class EpisodeSummary extends StatelessWidget {
  const EpisodeSummary(this.target,
      {super.key,
      this.state,
      this.action,
      this.width = 65,
      this.panel = true,
      this.onTap});
  final EpisodeTarget target;
  final Widget? state, action;
  final double width;
  final bool panel;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    return Material(
        color: panel ? context.colors.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
                padding: panel ? const EdgeInsets.all(14) : EdgeInsets.zero,
                child: Row(children: [
                  EpisodePoster(target.poster, width: width),
                  const SizedBox(width: 13),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(target.title,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 3),
                        Text(target.label,
                            style: TextStyle(color: context.colors.light)),
                        if (state != null) ...[
                          const SizedBox(height: 5),
                          state!
                        ]
                      ])),
                  if (action != null) action!
                ]))));
  }
}

class EpisodeStatus extends StatelessWidget {
  const EpisodeStatus(this.icon, this.label, {super.key, this.watched = false});
  final IconData icon;
  final String label;
  final bool watched;
  @override
  Widget build(BuildContext context) {
    final color =
        watched ? context.colors.secondary : context.colors.primaryText;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 16, color: color),
      const SizedBox(width: 5),
      Flexible(
          child: Text(label,
              style: TextStyle(
                  color: color, fontWeight: FontWeight.w700, fontSize: 13)))
    ]);
  }
}

class EpisodeLetter extends StatelessWidget {
  const EpisodeLetter(this.friend, {super.key, required this.open});
  final FriendshipUser friend;
  final bool open;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
      child: SizedBox(
          width: 220,
          height: 150,
          child: Stack(alignment: Alignment.center, children: [
            Positioned.fill(
                child: CustomPaint(
                    painter: _LetterPainter(open, context.colors.primaryText))),
            Positioned(
                top: 63,
                child: AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 280),
                    child: Container(
                        key: ValueKey(open),
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: open
                                ? const Color(0xff239f89)
                                : const Color(0xff6632db),
                            border:
                                Border.all(color: Colors.white, width: 2.5)),
                        child: Icon(
                            open ? Icons.check_rounded : Icons.lock_rounded,
                            size: open ? 28 : 23,
                            color: Colors.white)))),
            Positioned(top: 0, right: 21, child: FriendAvatar(friend, size: 48))
          ])));
}

class _LetterPainter extends CustomPainter {
  const _LetterPainter(this.open, this.accent);
  final bool open;
  final Color accent;
  @override
  bool shouldRepaint(_LetterPainter old) =>
      open != old.open || accent != old.accent;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 220, size.height / 150);
    void sparkle(double x, double y, double r, Color color) {
      final path = Path()
        ..moveTo(x, y - r)
        ..quadraticBezierTo(x, y, x + r, y)
        ..quadraticBezierTo(x, y, x, y + r)
        ..quadraticBezierTo(x, y, x - r, y)
        ..quadraticBezierTo(x, y, x, y - r);
      canvas.drawPath(path, Paint()..color = color);
    }

    sparkle(40, 22, 12, accent);
    sparkle(197, 114, 11, accent);
    sparkle(203, 59, 8, const Color(0xfff1aa4c));
    sparkle(18, 116, 7, const Color(0xfff1aa4c));
    canvas.drawCircle(
        const Offset(70, 16), 3, Paint()..color = const Color(0xff61bbad));
    canvas.drawCircle(
        const Offset(174, 134), 3, Paint()..color = const Color(0xff61bbad));
    final trail = Path()
      ..moveTo(14, 99)
      ..cubicTo(1, 65, 42, 84, 19, 91)
      ..cubicTo(0, 92, 0, 55, 36, 48)
      ..moveTo(185, 103)
      ..quadraticBezierTo(219, 114, 217, 81);
    for (final metric in trail.computeMetrics()) {
      for (double i = 0; i < metric.length; i += 7) {
        canvas.drawPath(
            metric.extractPath(i, i + 2),
            Paint()
              ..color = accent.withValues(alpha: .65)
              ..strokeWidth = 1.6
              ..style = PaintingStyle.stroke
              ..strokeCap = StrokeCap.round);
      }
    }
    canvas.translate(110, 85);
    canvas.rotate(-.12);
    canvas.translate(-110, -85);
    const bounds = Rect.fromLTWH(40, 37, 140, 94);
    final rect = RRect.fromRectAndRadius(bounds, const Radius.circular(12));
    canvas.drawShadow(
        Path()..addRRect(rect), const Color(0xff361972), 6, false);
    canvas.drawRRect(rect, Paint()..color = const Color(0xff7954ed));
    if (open) {
      canvas.drawPath(
          Path()
            ..moveTo(41, 48)
            ..lineTo(102, 8)
            ..quadraticBezierTo(110, 3, 118, 8)
            ..lineTo(179, 48)
            ..close(),
          Paint()..color = const Color(0xff7954ed));
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(56, 20, 108, 84), const Radius.circular(7)),
          Paint()..color = const Color(0xfff8f5ff));
      for (double y = 38; y <= 58; y += 10) {
        canvas.drawLine(
            Offset(78, y),
            Offset(y == 48 ? 128 : 142, y),
            Paint()
              ..strokeCap = StrokeCap.round
              ..strokeWidth = 5
              ..color = const Color(0xffb9a0ff));
      }
    }
    canvas.clipRRect(rect);
    final lower = Path()
      ..moveTo(40, 40)
      ..lineTo(110, 89)
      ..lineTo(180, 40)
      ..lineTo(180, 131)
      ..lineTo(40, 131)
      ..close();
    canvas.drawPath(lower, Paint()..color = const Color(0xffa584ff));
    final front = Path()
      ..moveTo(36, 132)
      ..lineTo(110, 75)
      ..lineTo(184, 132)
      ..close();
    canvas.drawPath(
        front,
        Paint()
          ..shader = const LinearGradient(
                  colors: [Color(0xffb09bff), Color(0xff7644ee)])
              .createShader(bounds));
    canvas.drawPath(
        front,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = const Color(0xffc7b6ff));
    if (!open) {
      final flap = Path()
        ..moveTo(37, 40)
        ..lineTo(101, 91)
        ..quadraticBezierTo(110, 98, 119, 91)
        ..lineTo(183, 40)
        ..lineTo(183, 30)
        ..lineTo(37, 30)
        ..close();
      canvas.drawShadow(flap, const Color(0xff5825a6), 3, false);
      canvas.drawPath(
          flap,
          Paint()
            ..shader = const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xffe6dcff), Color(0xffbaa1ff)])
                .createShader(bounds));
    }
  }
}
