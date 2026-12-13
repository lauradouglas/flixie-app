import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import '../models/pick_for_us_result.dart';
import '../domain/group_availability.dart';

const pickAccessMint = Color(0xff8deed8);
const pickCheckAmber = Color(0xffffca78);
const pickCountryBlue = Color(0xff96bdf3);

class PickGroupViewerRow extends StatelessWidget {
  const PickGroupViewerRow(
      {super.key,
      required this.viewer,
      required this.name,
      required this.avatar,
      this.providerLogos});
  final PickViewerAvailability viewer;
  final String name;
  final Widget avatar;
  final Future<Map<int, String>>? providerLogos;
  @override
  Widget build(BuildContext context) {
    final hasAccess = pickViewerHasAccess(viewer);
    final colour = hasAccess
        ? pickAccessMint
        : viewer.check == 'checked'
            ? const Color(0xffff9d9d)
            : pickCheckAmber;
    final offers = viewer.check == 'checked'
        ? (viewer.providerOffers.isNotEmpty
            ? viewer.providerOffers
            : viewer.offers
                .map((label) => PickProviderOption(0, label, 'unknown'))
                .toList())
        : <PickProviderOption>[];
    final badge = Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
            color: colour, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(hasAccess ? Icons.check : Icons.info_outline,
              size: 14, color: const Color(0xff10231f)),
          const SizedBox(width: 5),
          Flexible(
              child: Text(pickViewerStatus(viewer),
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xff10231f))))
        ]));
    Widget providerIcon(String? path) => ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: path == null || path.isEmpty
            ? const Icon(Icons.live_tv_outlined, size: 20)
            : CachedNetworkImage(
                imageUrl: path.startsWith('http')
                    ? path
                    : 'https://image.tmdb.org/t/p/w92$path',
                width: 20,
                height: 20,
                fit: BoxFit.contain,
                errorWidget: (_, __, ___) =>
                    const Icon(Icons.live_tv_outlined, size: 20)));
    Widget provider(PickProviderOption offer) =>
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          offer.logoPath?.isNotEmpty == true
              ? providerIcon(offer.logoPath)
              : FutureBuilder<Map<int, String>>(
                  future: providerLogos,
                  builder: (context, snapshot) =>
                      providerIcon(snapshot.data?[offer.id])),
          const SizedBox(width: 7),
          Expanded(
              child: Text(offer.label,
                  style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: context.colors.medium))),
        ]);
    final country = viewer.region == null
        ? null
        : Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
                color: const Color(0xff365b91),
                borderRadius: BorderRadius.circular(8)),
            child: Text(pickRegionLabel(viewer.region),
                style: const TextStyle(fontSize: 12, color: Colors.white)));
    final person =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(name,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
      const SizedBox(height: 7),
      for (final offer in offers)
        Padding(
            padding: const EdgeInsets.only(bottom: 4), child: provider(offer)),
      if (viewer.check == 'unavailable')
        Text('Try checking again later.',
            style: TextStyle(fontSize: 12, color: context.colors.medium)),
      if (viewer.region == null)
        Text('Save a country to check viewing options.',
            style: TextStyle(fontSize: 12, color: context.colors.medium)),
    ]);
    final status = Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (country != null) country,
          const SizedBox(height: 8),
          badge
        ]);

    return Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: context.colors.surfaceElevated,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: context.colors.tabBarBorder)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          avatar,
          const SizedBox(width: 10),
          Expanded(child: LayoutBuilder(builder: (context, constraints) {
            final stack = constraints.maxWidth < 230 ||
                MediaQuery.textScalerOf(context).scale(12) > 17;
            return stack
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                        Align(alignment: Alignment.centerRight, child: status),
                        const SizedBox(height: 8),
                        person
                      ])
                : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: person),
                    const SizedBox(width: 10),
                    ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 120),
                        child: status)
                  ]);
          })),
        ]));
  }
}
