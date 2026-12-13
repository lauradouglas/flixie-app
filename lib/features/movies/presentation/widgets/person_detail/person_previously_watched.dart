import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_section_header.dart';
import '../../person_filmography_selection.dart';

class PersonPreviouslyWatched extends StatelessWidget {
  const PersonPreviouslyWatched(
      {super.key,
      required this.credits,
      required this.onOpen,
      this.personName,
      this.portraitPath});
  final String? personName;
  final String? portraitPath;
  final List<PersonFilmCredit> credits;
  final void Function(int, String) onOpen;

  @override
  Widget build(BuildContext context) {
    if (credits.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      FlixieSectionHeader(
          title: 'You’ve watched them in…',
          trailingLabel:
              credits.length > 3 ? 'See all (${credits.length})' : null,
          onTrailingTap: credits.length > 3 ? () => _showAll(context) : null),
      const SizedBox(height: 4),
      Text('From your logged films and shows.',
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: context.colors.light)),
      const SizedBox(height: 8),
      for (final credit in credits.take(3))
        _SeenCredit(credit: credit, onOpen: onOpen),
      if (credits.any((credit) => !credit.isMovie)) ...[
        const SizedBox(height: 6),
        Text('TV credits cover the series, not individual episodes.',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: context.colors.light)),
      ],
    ]);
  }

  void _showAll(BuildContext context) {
    final viewer = context.read<AuthProvider>().dbUser?.id;
    showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        showDragHandle: true,
        backgroundColor: context.colors.surface,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (sheetContext) =>
            Consumer<AuthProvider>(builder: (_, auth, __) {
              if (auth.dbUser?.id != viewer || !context.mounted) {
                return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Text('Account changed'),
                      TextButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          child: const Text('Close')),
                    ]));
              }
              return PersonRecognitionSheet(
                  personName: personName,
                  portraitPath: portraitPath,
                  credits: credits,
                  onClose: () => Navigator.of(sheetContext).pop(),
                  onOpen: (id, type) {
                    if (!context.mounted || auth.dbUser?.id != viewer) return;
                    Navigator.of(sheetContext).pop();
                    onOpen(id, type);
                  });
            }));
  }
}

class _SeenCredit extends StatelessWidget {
  const _SeenCredit(
      {required this.credit, required this.onOpen, this.inSheet = false});
  final bool inSheet;
  final PersonFilmCredit credit;
  final void Function(int, String) onOpen;
  @override
  Widget build(BuildContext context) {
    final roles = credit.roles.where((role) => role.trim().isNotEmpty).toSet();
    return Semantics(
        button: true,
        child: InkWell(
            onTap: () => onOpen(credit.id, credit.type),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
                padding: EdgeInsets.symmetric(vertical: inSheet ? 12 : 8),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: SizedBox(
                              width: 48,
                              height: 72,
                              child: credit.posterPath == null
                                  ? ColoredBox(
                                      color: context.colors.surfaceElevated,
                                      child: Icon(Icons.image_outlined,
                                          color: context.colors.light))
                                  : CachedNetworkImage(
                                      imageUrl:
                                          'https://image.tmdb.org/t/p/w185${credit.posterPath}',
                                      fit: BoxFit.contain,
                                      errorWidget: (_, __, ___) => ColoredBox(
                                          color: context.colors.surfaceElevated,
                                          child: Icon(Icons.image_outlined,
                                              color: context.colors.light))))),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(credit.title,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.w600)),
                            const SizedBox(height: 3),
                            Text(
                                [
                                  if (credit.year != null) credit.year!,
                                  credit.isMovie ? 'Film' : 'TV · Series credit'
                                ].join(' · '),
                                style: TextStyle(
                                    fontSize: 12,
                                    color: context.colors.light,
                                    height: 1.4)),
                            if (roles.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(roles.join(', '),
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: context.colors.primaryText,
                                      height: 1.4))
                            ],
                          ])),
                      const SizedBox(width: 8),
                      Icon(Icons.chevron_right_rounded,
                          color: inSheet
                              ? context.colors.primaryText
                              : context.colors.light,
                          size: 20),
                    ]))));
  }
}

/// Content-sized recognition sheet; all content remains scrollable at large text sizes.
class PersonRecognitionSheet extends StatelessWidget {
  const PersonRecognitionSheet(
      {super.key,
      required this.credits,
      required this.onOpen,
      required this.onClose,
      this.personName,
      this.portraitPath});
  final List<PersonFilmCredit> credits;
  final String? personName, portraitPath;
  final VoidCallback onClose;
  final void Function(int, String) onOpen;

  String get _summary {
    final films = credits.where((credit) => credit.isMovie).length;
    final shows = credits.length - films;
    final counts = [
      if (films > 0) '$films ${films == 1 ? 'film' : 'films'}',
      if (shows > 0) '$shows ${shows == 1 ? 'show' : 'shows'}'
    ];
    final name = personName?.trim();
    return 'You’ve watched ${name == null || name.isEmpty ? 'them' : name} in ${counts.join(' and ')}.';
  }

  @override
  Widget build(BuildContext context) => SafeArea(
      top: false,
      child: ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .85),
          child: SingleChildScrollView(
              child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _RecognitionPortrait(path: portraitPath),
                              const SizedBox(width: 12),
                              Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                    Semantics(
                                        header: true,
                                        child: Text('Oh, that’s where!',
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleLarge
                                                ?.copyWith(
                                                    fontSize: 20,
                                                    fontWeight:
                                                        FontWeight.w700))),
                                    const SizedBox(height: 5),
                                    Text(_summary,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                                color: context.colors.light)),
                                  ])),
                              const SizedBox(width: 4),
                              IconButton(
                                  onPressed: onClose,
                                  tooltip: 'Close watched titles',
                                  style: IconButton.styleFrom(
                                      backgroundColor:
                                          context.colors.surfaceElevated,
                                      minimumSize: const Size(44, 44)),
                                  icon: Icon(Icons.close_rounded,
                                      color: context.colors.light, size: 22)),
                            ]),
                        const SizedBox(height: 14),
                        for (var index = 0;
                            index < credits.length;
                            index++) ...[
                          if (index > 0)
                            Padding(
                                padding: const EdgeInsets.only(left: 60),
                                child: Divider(
                                    height: 1,
                                    color: context.colors.tabBarBorder)),
                          _SeenCredit(
                              credit: credits[index],
                              onOpen: onOpen,
                              inSheet: true),
                        ],
                        const SizedBox(height: 16),
                        Text(
                            credits.any((credit) => !credit.isMovie)
                                ? 'TV credits cover the series, not individual episodes.'
                                : 'A few familiar faces from your film diary.',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: context.colors.light)),
                      ])))));
}

class _RecognitionPortrait extends StatelessWidget {
  const _RecognitionPortrait({this.path});
  final String? path;
  @override
  Widget build(BuildContext context) {
    final value = path?.trim();
    final fallback = ColoredBox(
        color: context.colors.surfaceElevated,
        child: Icon(Icons.person_outline_rounded, color: context.colors.light));
    return SizedBox(
        width: 52,
        height: 52,
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(
              child: ClipOval(
                  child: value == null || value.isEmpty
                      ? fallback
                      : CachedNetworkImage(
                          imageUrl: value.startsWith('http')
                              ? value
                              : 'https://image.tmdb.org/t/p/w185$value',
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => fallback))),
          Positioned(
              right: -3,
              top: -3,
              child: Icon(Icons.auto_awesome_rounded,
                  size: 17, color: context.colors.primaryText)),
        ]));
  }
}
