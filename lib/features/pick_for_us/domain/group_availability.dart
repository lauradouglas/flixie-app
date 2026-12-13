import '../models/pick_for_us_result.dart';

String pickRegionLabel(String? region) =>
    region == 'GB' ? 'UK' : region ?? 'Country not set';

class PickOfferGroup {
  PickOfferGroup(this.offer);
  final PickProviderOption offer;
  final Set<String> viewers = {};
  final Set<String> regions = {};
}

List<PickOfferGroup> groupPickOffers(List<PickViewerAvailability> viewers) {
  final groups = <(int, String, String), PickOfferGroup>{};
  for (final viewer in viewers) {
    if (viewer.check != 'checked') continue;
    final offers = viewer.providerOffers.isNotEmpty
        ? viewer.providerOffers
        : viewer.offers.map((label) => PickProviderOption(0, label, 'unknown'));
    for (final offer in offers) {
      final group = groups.putIfAbsent(
          (offer.id, offer.type, offer.id == 0 ? offer.name : ''),
          () => PickOfferGroup(offer));
      group.viewers.add(viewer.userId);
      group.regions.add(pickRegionLabel(viewer.region));
    }
  }
  return groups.values.toList()
    ..sort((a, b) {
      final count = b.viewers.length.compareTo(a.viewers.length);
      return count != 0 ? count : a.offer.name.compareTo(b.offer.name);
    });
}

bool pickViewerHasAccess(PickViewerAvailability viewer) =>
    viewer.check == 'checked' && viewer.offers.isNotEmpty;
String pickViewerStatus(PickViewerAvailability viewer) =>
    viewer.check == 'unavailable'
        ? 'Check unavailable'
        : viewer.check != 'checked'
            ? 'Not checked'
            : viewer.offers.isEmpty
                ? 'No eligible offer'
                : 'Can watch';
String pickGroupCheckLabel(List<PickViewerAvailability> viewers) {
  final checked = viewers.where((v) => v.check == 'checked').length;
  if (checked == viewers.length) return 'All $checked checked';
  final failed = viewers.where((v) => v.check == 'unavailable').length;
  return '$checked checked · ${viewers.length - checked} ${failed == viewers.length - checked ? 'unavailable' : 'not checked'}';
}
