import 'package:flixie_app/models/country.dart';
import 'package:flutter/material.dart';

class SignupCountryField extends StatelessWidget {
  const SignupCountryField({
    super.key,
    required this.country,
    required this.onPressed,
    this.onClear,
    this.loading = false,
    this.retry = false,
  });

  final Country? country;
  final VoidCallback? onPressed, onClear;
  final bool loading, retry;

  @override
  Widget build(BuildContext context) {
    final label = loading
        ? 'Loading countries…'
        : retry
            ? 'Retry loading countries'
            : country?.name ?? 'Select country';
    return Row(children: [
      Expanded(
        child: OutlinedButton(
          key: const ValueKey('signup-country-picker'),
          onPressed: loading ? null : onPressed,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 52),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: Row(children: [
            const Icon(Icons.public_rounded, size: 20),
            const SizedBox(width: 12),
            Expanded(child: Text(label, textAlign: TextAlign.start)),
            const SizedBox(width: 8),
            Icon(retry
                ? Icons.refresh_rounded
                : Icons.keyboard_arrow_down_rounded),
          ]),
        ),
      ),
      if (onClear != null && country != null)
        IconButton(
            tooltip: 'Clear country',
            onPressed: onClear,
            icon: const Icon(Icons.close_rounded, size: 20)),
    ]);
  }
}
