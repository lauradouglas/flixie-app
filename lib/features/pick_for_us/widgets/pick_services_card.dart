import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import '../data/pick_for_us_service.dart';
import 'package:flixie_app/models/watch_provider.dart';

class PickServicesCard extends StatefulWidget {
  const PickServicesCard(
      {super.key,
      required this.userId,
      required this.service,
      required this.onChange,
      this.region});
  final String userId;
  final String? region;
  final PickForUsService service;
  final Future<void> Function() onChange;
  @override
  State<PickServicesCard> createState() => _PickServicesCardState();
}

class _PickServicesCardState extends State<PickServicesCard> {
  late Future<List<WatchProvider>> providers =
      widget.service.providers(widget.userId);
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text(
                  'Your services${widget.region == null ? '' : ' · ${widget.region == 'GB' ? 'UK' : widget.region}'}',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700))),
          TextButton(
              onPressed: () async {
                await widget.onChange();
                if (mounted) {
                  final next = widget.service.providers(widget.userId);
                  next.ignore();
                  setState(() {
                    providers = next;
                  });
                }
              },
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Text('Change'),
                Icon(Icons.chevron_right, size: 20)
              ])),
        ]),
        Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: context.colors.tabBarBorder)),
            child: FutureBuilder<List<WatchProvider>>(
                future: providers,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Text('Loading your services…',
                        style: TextStyle(fontSize: 14));
                  }
                  if (snapshot.hasError) {
                    return const Text(
                        'Couldn’t load services. Tap Change to check them.',
                        style: TextStyle(fontSize: 14));
                  }
                  if (snapshot.data!.isEmpty) {
                    return const Text('Choose your streaming services',
                        style: TextStyle(fontSize: 14));
                  }
                  return Wrap(spacing: 12, runSpacing: 10, children: [
                    for (final provider in snapshot.data!)
                      Tooltip(
                          message: provider.providerName,
                          child: Semantics(
                              label: provider.providerName,
                              image: true,
                              child: ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: CachedNetworkImage(
                                      imageUrl: provider.logoUrl,
                                      width: 36,
                                      height: 36,
                                      fit: BoxFit.contain,
                                      errorWidget: (_, __, ___) => SizedBox(
                                          width: 80,
                                          child: Text(provider.providerName,
                                              style: const TextStyle(
                                                  fontSize: 12))))))),
                  ]);
                })),
      ]);
}
