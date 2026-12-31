import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/startup_wordmark.dart';
import 'package:flixie_app/features/close_friends/models/watchlist_suggestion.dart';
import 'package:flixie_app/features/saved_for_us/presentation/widgets/pair_widgets.dart';
import 'package:flixie_app/features/sharing/services/share_card_export_service.dart';
import '../../models/friendship_history.dart';
import '../controllers/friendship_films_controller.dart';
import 'film_widgets.dart';
import 'film_ticket.dart';

enum _Destination { share, save, copy }

class FilmRecapView extends StatefulWidget {
  const FilmRecapView(this.c, this.h, {super.key});
  final FriendshipFilmsController c;
  final FriendshipHistory h;
  @override
  State<FilmRecapView> createState() => _RecapState();
}

class _RecapState extends State<FilmRecapView> {
  final boundary = GlobalKey();
  FriendshipFilmsController get c => widget.c;
  FilmRecap get r => widget.h.recap!;
  String get name => widget.h.friend.label;
  late Set<String> fields = r.initialFields;
  bool exporting = false;
  bool get current => c.active && c.history == widget.h;
  @override
  void didUpdateWidget(FilmRecapView old) {
    super.didUpdateWidget(old);
    if (old.h != widget.h) fields = r.initialFields;
  }

  Future<T?> sheet<T>(
          String title, List<Widget> Function(BuildContext) children) =>
      filmSheet<T>(context, c, title, children);

  Future<void> _chooseYear() async {
    final year = await sheet<int>(
        'Choose a year',
        (sheet) => [
              FilmRows([
                for (final y in widget.h.years)
                  ListTile(
                      title: Text('$y'),
                      trailing: y == r.year ? const Icon(Icons.check) : null,
                      onTap: () => Navigator.pop(sheet, y))
              ])
            ]);
    if (year != null && mounted && current && year != r.year) {
      await c.load(year: year);
    }
  }

  Future<void> _options() async {
    const labels = {
      'names': 'First names',
      'posters': 'Film posters and first film',
      'taste': 'Taste match',
      'genre': 'Favourite genre',
      'picks': 'Picks we loved',
      'split': 'Biggest disagreement'
    };
    final next = Set.of(fields);
    final updated = await sheet<Set<String>>(
        'What’s in your recap?',
        (sheet) => [
              Text(
                  'Start with your film count. Add the details you’d like $name to approve.'),
              StatefulBuilder(
                  builder: (context, update) => FilmRows([
                        for (final e in r.choices.entries)
                          CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              value: next.contains(e.key),
                              title: Text(labels[e.key]!),
                              subtitle: Text(e.value),
                              onChanged: (on) => update(() {
                                    if (on == true) {
                                      next.add(e.key);
                                    } else {
                                      next.remove(e.key);
                                    }
                                  }))
                      ])),
              const FilmNotice(
                  'Your avatars, individual ratings and private messages stay off the image.'),
              FilledButton(
                  onPressed: () => Navigator.pop(sheet, next),
                  child: const Text('Update preview'))
            ]);
    if (updated != null && mounted && current) setState(() => fields = updated);
  }

  Future<void> _act(String action) async {
    if (action == 'withdraw' || action == 'decline') {
      final decline = action == 'decline';
      final confirmed = await sheet<bool>(
          decline ? 'Decline this version?' : 'Withdraw approval?',
          (sheet) => [
                Text(decline
                    ? 'The recap will stay private. Neither of you can share it unless you both approve a new request.'
                    : 'Neither of you will be able to share this recap from Flixie. Copies already saved or shared outside the app won’t change.'),
                const SizedBox(height: 14),
                FilledButton(
                    onPressed: () => Navigator.pop(sheet, true),
                    child: Text(
                        decline ? 'Decline request' : 'Withdraw approval')),
                TextButton(
                    onPressed: () => Navigator.pop(sheet),
                    child: Text(decline ? 'Keep reviewing' : 'Keep approval'))
              ]);
      if (confirmed != true || !mounted || !current) return;
    }
    final controller = c,
        history = widget.h,
        recap = r,
        host = ScaffoldMessenger.of(context);
    final error = await c.change(
        history,
        () => controller.service
            .action(history.friend.id, recap, action, fields));
    if (error != null && host.mounted && controller.active) {
      host.showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _share() async {
    if (exporting || !mounted || !current || r.status != 'approved') return;
    final dest = await sheet<_Destination>(
        'Share recap',
        (sheet) => [
              FilmNotice('Approved by you and $name',
                  icon: Icons.check_circle_outline),
              FilmTicket(r, fields),
              const SizedBox(height: 12),
              Wrap(alignment: WrapAlignment.spaceEvenly, children: [
                for (final (target, label, icon) in [
                  (_Destination.share, 'Share…', Icons.ios_share),
                  (_Destination.save, 'Save image', Icons.download_outlined),
                  (_Destination.copy, 'Copy image', Icons.copy_outlined)
                ])
                  TextButton(
                      onPressed: () => Navigator.pop(sheet, target),
                      child: Column(children: [Icon(icon), Text(label)]))
              ])
            ]);
    if (dest == null || !mounted || !current) return;
    setState(() => exporting = true);
    final controller = c, h = widget.h;
    final host = ScaffoldMessenger.of(context);
    final screen = MediaQuery.sizeOf(context);
    final origin = Rect.fromCenter(
        center: screen.center(Offset.zero), width: 1, height: 1);
    final file = 'flixie-${r.year}-recap';
    try {
      if (dest == _Destination.save &&
          !await Gal.hasAccess() &&
          !await Gal.requestAccess()) {
        if (mounted && current) {
          pairNotice(context, 'Allow photo access to save this image.',
              error: true);
        }
        return;
      }
      if (!mounted || !current) return;
      var loaded = true;
      await Future.wait([
        precacheImage(const AssetImage(StartupWordmark.darkAsset), context,
            onError: (_, __) => loaded = false),
        if (fields.contains('posters'))
          for (final movie in r.posters)
            if (movie.poster?.isNotEmpty == true)
              precacheImage(
                  CachedNetworkImageProvider(
                      PairPoster.imageUrl(movie.poster!)),
                  context,
                  onError: (_, __) => loaded = false)
      ]);
      if (!loaded) throw StateError('Artwork unavailable');
      if (!mounted || !current) return;
      final bytes = await const ShareCardExportService().renderPng(boundary);
      // Check the exact reviewed version after rendering and permission prompts.
      if (!mounted || !current || !await controller.checkExport(h)) {
        if (host.mounted && controller.active) {
          host.showSnackBar(const SnackBar(
              content: Text(
                  'Check the latest recap and approvals before sharing.')));
        }
        return;
      }
      if (!mounted || !current) return;
      switch (dest) {
        case _Destination.share:
          final filename = '$file.png';
          await Share.shareXFiles(
              [XFile.fromData(bytes, mimeType: 'image/png', name: filename)],
              fileNameOverrides: [filename], sharePositionOrigin: origin);
        case _Destination.save:
          await Gal.putImageBytes(bytes, name: file);
          if (mounted && current) pairNotice(context, 'Image saved');
        case _Destination.copy:
          await const MethodChannel('flixie/recap_image')
              .invokeMethod<void>('copy', bytes);
          if (mounted && current) pairNotice(context, 'Image copied');
      }
    } catch (_) {
      if (mounted && current) {
        pairNotice(context, 'Couldn’t export the image. Please try again.',
            error: true);
      }
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final incoming = r.status == 'pending' && !r.mine;
    final plans = widget.h.planCount(year: r.year);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
            child: Text(incoming ? 'Review your recap' : 'Your ${r.year} recap',
                style: Theme.of(context).textTheme.headlineMedium)),
        if (widget.h.years.length > 1)
          IconButton(
              tooltip: 'Choose a year',
              onPressed: exporting ? null : _chooseYear,
              icon: const Icon(Icons.expand_more))
      ]),
      const SizedBox(height: 12),
      RepaintBoundary(key: boundary, child: FilmTicket(r, fields)),
      if (plans > 0)
        Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text('Includes ${completedPlans(plans)}.',
                textAlign: TextAlign.center,
                style: TextStyle(color: context.colors.light))),
      const SizedBox(height: 6),
      if (r.editable) ...[
        FilmNotice(r.status == 'declined'
            ? '${r.mine ? name : 'You'} declined the request. This recap is private. You can choose different details and try again.'
            : 'Only you and $name can see this. You’ll both need to approve the same version before sharing.'),
        TextButton(
            onPressed: _options, child: const Text('Choose what to include')),
        FilledButton.icon(
            icon: const Icon(Icons.send_outlined, size: 18),
            onPressed: () => _act('request'),
            label: Text('Ask $name to approve', textAlign: TextAlign.center))
      ] else if (incoming) ...[
        FilmRows([
          FilmLink('$name wants to share this recap',
              'If you approve, either of you can share exactly what’s shown above.',
              icon: Icons.visibility_outlined)
        ], panel: true),
        const SizedBox(height: 12),
        FilledButton.icon(
            icon: const Icon(Icons.check_circle_outline),
            onPressed: () => _act('approve'),
            label: const Text('Approve this version')),
        TextButton(
            onPressed: () => _act('decline'), child: const Text('Decline'))
      ] else if (r.status == 'pending') ...[
        FilmLink('Waiting for $name',
            'You can share once $name approves this version.',
            icon: Icons.schedule),
        TextButton(
            onPressed: () => _act('cancel'),
            child: const Text('Cancel request'))
      ] else if (r.status == 'approved') ...[
        const FilmLink('You both approved this recap',
            'You can share this version. Any edits need fresh approval.',
            icon: Icons.check_circle_outline),
        if (exporting)
          LinearProgressIndicator(color: context.colors.primaryText),
        FilledButton.icon(
            icon: const Icon(Icons.ios_share),
            onPressed: exporting ? null : _share,
            label: const Text('Share recap')),
        TextButton(
            onPressed: exporting ? null : () => _act('withdraw'),
            child: const Text('Withdraw approval'))
      ]
    ]);
  }
}
