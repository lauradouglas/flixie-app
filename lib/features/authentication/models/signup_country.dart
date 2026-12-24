import 'package:flixie_app/models/country.dart';

/// The account or an explicit draft takes priority over the phone's region.
/// A missing match should leave the choice open, never guess from language.
Country? signupCountry(List<Country> countries,
    {required String? deviceRegion, int? selectedId}) {
  if (selectedId != null) {
    return countries.where((country) => country.id == selectedId).firstOrNull;
  }
  String? region(String? code) {
    final value = code?.trim().toUpperCase();
    return value == 'UK' ? 'GB' : value;
  }

  final code = region(deviceRegion);
  if (code == null || code.length != 2) return null;
  return countries
      .where((country) => region(country.abbreviation) == code)
      .firstOrNull;
}
