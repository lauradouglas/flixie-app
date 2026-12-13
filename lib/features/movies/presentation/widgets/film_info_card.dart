import 'package:flixie_app/core/utils/original_language.dart';
import 'package:flutter/material.dart';

import 'package:flixie_app/models/movie.dart';
import 'package:flixie_app/app/theme/app_theme.dart';

class FilmInfoCard extends StatelessWidget {
  const FilmInfoCard({
    super.key,
    required this.director,
    required this.writers,
    required this.producers,
    required this.movie,
  });

  final String? director;
  final List<String> writers;
  final List<String> producers;
  final Movie movie;

  @override
  Widget build(BuildContext context) {
    final language = originalLanguageLabel(movie.originalLanguage);
    final hasProducers = producers.isNotEmpty;
    final hasDirector = director != null;
    final hasWriters = writers.isNotEmpty;
    final hasBudget = movie.budget != null && movie.budget! > 0;
    final hasCollection =
        movie.collection != null && movie.collection!['name'] != null;

    if (!hasProducers &&
        !hasDirector &&
        !hasWriters &&
        !hasBudget &&
        !hasCollection &&
        language == null) {
      return const SizedBox.shrink();
    }

    Widget row(String label, String value) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: context.colors.medium,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: context.colors.white,
              fontSize: label == 'Budget' ? 22 : 14,
              fontWeight: label == 'Budget' ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      );
    }

    final divider = Column(
      children: [
        const SizedBox(height: 16),
        Divider(color: context.colors.tabBarBorder, thickness: 1, height: 1),
        const SizedBox(height: 16),
      ],
    );

    String formatBudget(int amount) {
      if (amount >= 1000000) {
        final m = amount / 1000000;
        return '\$${m % 1 == 0 ? m.toStringAsFixed(0) : m.toStringAsFixed(1)}M';
      }
      if (amount >= 1000) {
        return '\$${(amount / 1000).toStringAsFixed(0)}K';
      }
      return '\$$amount';
    }

    final rows = <Widget>[];
    if (language != null) rows.add(row('Original language', language));
    if (hasDirector && rows.isNotEmpty) rows.add(divider);
    if (hasDirector) rows.add(row('Director', director!));
    if (hasWriters) {
      if (rows.isNotEmpty) rows.add(divider);
      rows.add(
          row(writers.length == 1 ? 'Writer' : 'Writers', writers.join(', ')));
    }
    if (hasBudget) {
      if (rows.isNotEmpty) rows.add(divider);
      rows.add(row('Budget', formatBudget(movie.budget!)));
    }
    if (hasProducers) {
      if (rows.isNotEmpty) rows.add(divider);
      rows.add(row(producers.length == 1 ? 'Producer' : 'Producers',
          producers.join(', ')));
    }
    if (hasCollection) {
      if (rows.isNotEmpty) rows.add(divider);
      rows.add(row('Collection', movie.collection!['name'] as String));
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: rows,
      ),
    );
  }
}
