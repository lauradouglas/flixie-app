part of 'context_guide.dart';

/// Bundled examples teach the controls without accessing a viewer’s records.
class _ContextGuideExample extends StatelessWidget {
  const _ContextGuideExample({required this.guide});
  final ContextGuide guide;
  static const _alien = 'assets/images/why-flixie-alien.jpg';
  static const _aftersun = 'assets/editorial/posters/aftersun.jpg';

  Widget _poster(String path, String film, double width) => ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Image.asset(path,
          width: width,
          height: width * 1.5,
          fit: BoxFit.contain,
          semanticLabel: '$film poster'));

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final title = text.titleSmall?.copyWith(fontWeight: FontWeight.w800);
    final caption = text.bodySmall?.copyWith(color: context.colors.light);
    final accent = text.labelLarge?.copyWith(color: context.colors.primaryText);
    switch (guide) {
      case ContextGuide.diary:
      case ContextGuide.plans:
        final diary = guide == ContextGuide.diary;
        final film = diary ? 'Aftersun' : 'Alien';
        return Row(children: [
          _poster(diary ? _aftersun : _alien, film, 58),
          const SizedBox(width: 14),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(film, style: title),
                const SizedBox(height: 4),
                Text(
                    diary
                        ? 'Example rewatch · 29 November'
                        : 'Example film night · Date to decide',
                    style: caption),
                const SizedBox(height: 4),
                Text(
                    diary
                        ? '8 / 10 · A different feeling this time'
                        : 'The film comes first. Details can follow.',
                    style: accent),
              ])),
        ]);
      case ContextGuide.lists:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          LayoutBuilder(builder: (context, bounds) {
            final width = ((bounds.maxWidth - 24) / 4).clamp(1.0, 84.0);
            return Wrap(spacing: 8, children: [
              for (final (path, film) in [
                (_alien, 'Alien'),
                ('assets/editorial/posters/arrival.jpg', 'Arrival'),
                ('assets/editorial/posters/get-out.jpg', 'Get Out'),
                (_aftersun, 'Aftersun')
              ])
                _poster(path, film, width),
            ]);
          }),
          const SizedBox(height: 8),
          Text('For a night that stays with you', style: title),
          Text('Example private list · 4 films', style: caption),
        ]);
      case ContextGuide.tv:
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('The Newsroom', style: title),
              const SizedBox(height: 6),
              Text('Example season 1 · 3 of 10 logged', style: caption),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                  value: .3,
                  minHeight: 5,
                  borderRadius: BorderRadius.circular(3),
                  semanticsLabel: 'Example season progress'),
              const SizedBox(height: 10),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (var i = 1; i <= 4; i++)
                  Container(
                    decoration: BoxDecoration(
                        color: i == 4
                            ? context.colors.primaryTint
                            : context.colors.surfaceElevated,
                        borderRadius: BorderRadius.circular(8)),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (i < 4) ...[
                        Icon(Icons.check,
                            size: 14, color: context.colors.success),
                        const SizedBox(width: 4)
                      ],
                      Text(i == 4 ? 'E4 next' : 'E$i',
                          style: text.labelMedium?.copyWith(
                              color: i == 4
                                  ? const Color(0xff271140)
                                  : context.colors.textPrimary)),
                    ]),
                  ),
              ]),
            ]);
      case ContextGuide.ratings:
        return Row(children: [
          Icon(Icons.star_border_rounded,
              size: 32, color: context.colors.primaryText),
          const SizedBox(width: 14),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('8.0 / 10',
                    style: text.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
                Text('Example rating for Aftersun', style: caption),
              ])),
        ]);
    }
  }
}
