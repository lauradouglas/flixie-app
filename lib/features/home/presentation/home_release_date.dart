/// Formats ISO and legacy catalogue dates without a weekday.
String formatHomeReleaseDate(String raw) {
  final clean = raw.trim().replaceFirst(
      RegExp(
          r'^(?:Mon(?:day)?|Tue(?:sday)?|Wed(?:nesday)?|Thu(?:rsday)?|Fri(?:day)?|Sat(?:urday)?|Sun(?:day)?)\s*,?\s+',
          caseSensitive: false),
      '');
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];
  var date = DateTime.tryParse(clean);
  if (date == null) {
    final legacy =
        RegExp(r'^([A-Za-z]{3})\s+(\d{1,2})\s+(\d{4})$').firstMatch(clean);
    if (legacy != null) {
      final month = months
              .indexWhere((m) => m.toLowerCase() == legacy[1]!.toLowerCase()) +
          1;
      final day = int.parse(legacy[2]!), year = int.parse(legacy[3]!);
      if (month > 0) {
        final parsed = DateTime.utc(year, month, day);
        if (parsed.year == year && parsed.month == month && parsed.day == day) {
          date = parsed;
        }
      }
    }
  }
  if (date == null) return clean;
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}
