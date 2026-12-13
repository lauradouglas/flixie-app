/// Presentation preference travels with avatar badge metadata, never as an award.
const avatarBorderPrefix = 'FRAME:';
const avatarBorders = <String, (String, String)>{
  'NONE': ('No border', 'Default'),
  'FOUNDER': ('Founder', 'Founder badge'),
  'OG_USER': ('Original member', 'Original member badge'),
  'VERIFIED': ('Verified', 'Verified badge'),
  'EARLY_ADOPTER': ('Early adopter', 'Early adopter badge'),
  'FOUNDING_FILM_FRIEND': ('Founding film friend', 'Film friend badge'),
  'BORDER_CHRISTMAS_LIGHTS': ('Lights & snow', 'Christmas challenge'),
};

String selectedAvatarBorder(List<String> badges) {
  final preference =
      badges.where((b) => b.startsWith(avatarBorderPrefix)).firstOrNull;
  if (preference != null) {
    final key = preference.substring(avatarBorderPrefix.length);
    if (key == 'NONE') return key;
    if (avatarBorders.containsKey(key) && badges.contains(key)) return key;
  }
  for (final key in [
    'BORDER_CHRISTMAS_LIGHTS',
    'FOUNDER',
    'OG_USER',
    'VERIFIED',
    'FOUNDING_FILM_FRIEND',
    'EARLY_ADOPTER'
  ]) {
    if (badges.contains(key)) return key;
  }
  return 'NONE';
}

List<String> effectiveAvatarBorder(List<String> badges) {
  final key = selectedAvatarBorder(badges);
  return key == 'NONE' ? const [] : [key];
}
