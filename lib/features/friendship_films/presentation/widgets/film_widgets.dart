import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/saved_for_us/presentation/widgets/pair_widgets.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/models/movie_short.dart';
import '../controllers/friendship_films_controller.dart';

/// An open sheet must not outlive the permission snapshot that supplied it.
Future<T?> filmSheet<T>(BuildContext context, FriendshipFilmsController c,
    String title, List<Widget> Function(BuildContext) children) {
  final original = c.history;
  return pairSheet<T>(
      context,
      c.owner,
      ListenableBuilder(
        listenable: c,
        builder: (sheet, _) {
          if (!c.active || c.history != original) {
            final route = ModalRoute.of(sheet);
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (sheet.mounted && route != null && route.isActive) {
                route.navigator?.removeRoute(route);
              }
            });
            return const SizedBox.shrink();
          }
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PairHeading(title),
                const SizedBox(height: 12),
                ...children(sheet)
              ]);
        },
      ));
}

FriendshipUser viewer(BuildContext context) {
  final me = context.read<AuthProvider>().dbUser!;
  return FriendshipUser(
      id: me.id,
      username: me.username,
      firstName: me.firstName,
      avatar: me.avatar,
      profileBadges: me.profileBadges);
}

String filmCount(int n) => n == 1 ? '1 film' : '$n films';
String nightDate(DateTime? d) =>
    d == null ? 'Date unsure' : DateFormat('d MMM yyyy').format(d);
String completedPlans(int count) =>
    '$count completed Watch ${count == 1 ? 'Plan' : 'Plans'}';

class FilmSection extends StatelessWidget {
  const FilmSection(this.label, {super.key});
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 6),
      child: Text(label,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontSize: 18, fontWeight: FontWeight.w800)));
}

class FilmRows extends StatelessWidget {
  const FilmRows(this.rows, {super.key, this.panel = false});
  final List<Widget> rows;
  final bool panel;
  @override
  Widget build(BuildContext context) {
    final list =
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final (i, w) in rows.indexed) ...[
        if (i > 0) const Divider(height: 1),
        w
      ]
    ]);
    if (!panel || rows.isEmpty) return list;
    return Material(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14), child: list));
  }
}

class FilmLink extends StatelessWidget {
  const FilmLink(this.title, this.detail,
      {super.key, this.leading, this.icon, this.onTap, this.extra});
  final String title, detail;
  final IconData? icon;
  final Widget? leading, extra;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final accent = context.colors.primaryText;
    return InkWell(
        onTap: onTap,
        child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(children: [
              if (leading != null || icon != null) ...[
                leading ?? Icon(icon, color: accent, size: 22),
                const SizedBox(width: 12)
              ],
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            height: 1.32)),
                    if (detail.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(detail,
                          style: TextStyle(
                              color: context.colors.light,
                              fontSize: 13,
                              height: 1.4))
                    ],
                    if (extra != null) ...[const SizedBox(height: 5), extra!]
                  ])),
              if (onTap != null) ...[
                const SizedBox(width: 7),
                Icon(Icons.chevron_right, color: accent, size: 20)
              ]
            ])));
  }
}

class FilmScore extends StatelessWidget {
  const FilmScore(this.score, {super.key, this.full = false});
  final int? score;
  final bool full;
  @override
  Widget build(BuildContext context) {
    if (score == null) return const Text('–');
    final gold = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xffffc857)
        : const Color(0xff98600a);
    return Semantics(
        label: '$score out of 10',
        excludeSemantics: true,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.star_rounded, color: gold, size: full ? 23 : 18),
          const SizedBox(width: 2),
          Text(full ? '$score/10' : '$score',
              style: TextStyle(
                  fontWeight: FontWeight.w800, fontSize: full ? 19 : 14))
        ]));
  }
}

class FilmNotice extends StatelessWidget {
  const FilmNotice(this.text, {super.key, this.icon = Icons.lock_outline});
  final String text;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 18, color: context.colors.primaryText),
        const SizedBox(width: 9),
        Expanded(
            child: Text(text, style: TextStyle(color: context.colors.light)))
      ]));
}

class FilmFan extends StatelessWidget {
  const FilmFan(this.films, {super.key, this.onTap, this.print = false});
  final List<MovieShort> films;
  final ValueChanged<MovieShort>? onTap;
  final bool print;
  @override
  Widget build(BuildContext context) {
    final items = films.take(4).toList();
    if (items.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(builder: (context, box) {
      final w = math.min(
          92.0, (box.maxWidth - 26 - 10 * (items.length - 1)) / items.length);
      return CustomPaint(
          painter: _Orbit(
              print ? const Color(0xffd4baff) : context.colors.primaryText),
          child: Padding(
              padding: const EdgeInsets.only(top: 30, bottom: 31),
              child:
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (final (index, movie) in items.indexed)
                  Builder(builder: (_) {
                    final position = index - (items.length - 1) / 2;
                    final poster = DecoratedBox(
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: const [
                              BoxShadow(
                                  color: Color(0x330d0922),
                                  blurRadius: 11,
                                  offset: Offset(0, 7))
                            ]),
                        child: PairPoster(movie, width: w, fadeIn: !print));
                    return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: Transform.translate(
                            offset: Offset(0, position.abs() * 11 - 7),
                            child: Transform.rotate(
                                angle: position * .092,
                                child: onTap == null
                                    ? poster
                                    : Semantics(
                                        label: 'Open ${movie.name}',
                                        button: true,
                                        child: InkWell(
                                            onTap: () => onTap!(movie),
                                            child: poster)))));
                  })
              ])));
    });
  }
}

class _Orbit extends CustomPainter {
  const _Orbit(this.color);
  final Color color;
  @override
  bool shouldRepaint(_Orbit old) => color != old.color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 360, size.height / 170);
    final curve = Path()
      ..moveTo(1, 122)
      ..quadraticBezierTo(170, -80, 359, 116);
    final stroke = Paint()
      ..color = color.withValues(alpha: .56)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final metric in curve.computeMetrics()) {
      for (double i = 0; i < metric.length; i += 7) {
        canvas.drawPath(metric.extractPath(i, i + 2), stroke);
      }
    }
    void star(double x, double y, double r, Color ink) {
      final path = Path()
        ..moveTo(x, y - r)
        ..quadraticBezierTo(x, y, x + r * .8, y)
        ..quadraticBezierTo(x, y, x, y + r)
        ..quadraticBezierTo(x, y, x - r * .8, y)
        ..quadraticBezierTo(x, y, x, y - r);
      canvas.drawPath(path, Paint()..color = ink);
    }

    const gold = Color(0xffffc857);
    star(33, 21, 14, color);
    star(79, 11, 8, gold);
    star(314, 19, 14, gold);
    star(352, 46, 8, color);
    for (final point in [
      const Offset(16, 12),
      const Offset(332, 26),
      const Offset(248, 9)
    ]) {
      canvas.drawCircle(
          point, 2.4, Paint()..color = point.dx == 248 ? color : gold);
    }
  }
}
