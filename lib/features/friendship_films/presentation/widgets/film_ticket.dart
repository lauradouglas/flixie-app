import 'package:flutter/material.dart';
import 'package:flixie_app/core/widgets/flixie_wordmark.dart';
import '../../models/friendship_history.dart';
import 'film_widgets.dart';

/// The preview and PNG share one allow-list. Never render account avatars,
/// per-user scores, personal messages or the rest of the history here.
class FilmTicket extends StatelessWidget {
  const FilmTicket(this.recap, this.fields, {super.key});
  final FilmRecap recap;
  final Set<String> fields;
  @override
  Widget build(BuildContext context) {
    final t = recap.template;
    bool show(String k) => fields.contains(k) && t[k] != null;
    final heading = show('names') ? t['names'] as String : 'Our year in films';
    final rows = <String, String>{
      'Films together': '${recap.count}',
      if (recap.nights != recap.count) 'Movie nights': '${recap.nights}',
      if (show('posters')) 'First film': recap.posters.first.name,
      if (show('genre')) 'Favourite genre': t['genre'] as String,
      if (show('taste')) 'Taste match': '${t['taste']}%',
      if (show('picks')) 'Picks we loved': '${t['picks']}',
      if (show('split'))
        '${t['split']['gap']} ${t['split']['gap'] == 1 ? 'point' : 'points'} apart':
            t['split']['title'] as String
    };
    return DefaultTextStyle(
        style: Theme.of(context)
            .textTheme
            .bodyMedium!
            .copyWith(color: Colors.white),
        child: ClipRRect(
            borderRadius: BorderRadius.circular(17),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DecoratedBox(
                      decoration: const BoxDecoration(
                          gradient: RadialGradient(
                              center: Alignment.bottomCenter,
                              radius: .88,
                              colors: [Color(0xff7542ed), Color(0xff31176f)])),
                      child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 20, 12, 10),
                          child: Column(children: [
                            Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const FlixieWordmark(
                                          fontSize: 22,
                                          foregroundColor: Colors.white),
                                      Text('${recap.year}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold))
                                    ])),
                            const SizedBox(height: 14),
                            Text(heading,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 24,
                                    height: 1.25,
                                    letterSpacing: -.65)),
                            if (show('names'))
                              const Padding(
                                  padding: EdgeInsets.only(top: 4),
                                  child: Text('Our year in films')),
                            if (show('posters')) ...[
                              const SizedBox(height: 8),
                              FilmFan(recap.posters, print: true)
                            ] else
                              Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 20),
                                  child: Text(filmCount(recap.count),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 32)))
                          ]))),
                  const SizedBox(
                      height: 18, child: CustomPaint(painter: _Perforation())),
                  ColoredBox(
                      color: const Color(0xff291554),
                      child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 3, 18, 13),
                          child: Column(children: [
                            for (final entry in rows.entries)
                              Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 4),
                                  child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Flexible(
                                            fit: FlexFit.tight,
                                            flex: 4,
                                            child: Text(entry.key,
                                                style: const TextStyle(
                                                    fontSize: 13,
                                                    color: Color(0xffe5daff)))),
                                        const SizedBox(width: 8),
                                        Flexible(
                                            fit: FlexFit.tight,
                                            flex: 5,
                                            child: Text(entry.value,
                                                textAlign: TextAlign.end,
                                                style: const TextStyle(
                                                    fontWeight:
                                                        FontWeight.w800)))
                                      ]))
                          ])))
                ])));
  }
}

class _Perforation extends CustomPainter {
  const _Perforation();
  @override
  bool shouldRepaint(_Perforation old) => false;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, r = size.height / 2;
    final stub = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addOval(Rect.fromCircle(center: Offset(0, r), radius: r))
      ..addOval(Rect.fromCircle(center: Offset(w, r), radius: r));
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.clipPath(stub);
    canvas.drawRect(
        Rect.fromLTWH(0, 0, w, r),
        Paint()
          ..shader = const RadialGradient(
                  center: Alignment.bottomCenter,
                  radius: .88,
                  colors: [Color(0xff7542ed), Color(0xff31176f)])
              .createShader(Rect.fromLTWH(0, -w * .8, w, w * .8)));
    canvas.drawRect(
        Rect.fromLTWH(0, r, w, r), Paint()..color = const Color(0xff291554));
    final ink = Paint()
      ..color = const Color(0x779f8de0)
      ..strokeWidth = 1;
    for (double i = r; i < w - r; i += 6) {
      canvas.drawLine(Offset(i, r), Offset(i + 3, r), ink);
    }
    canvas.restore();
  }
}
