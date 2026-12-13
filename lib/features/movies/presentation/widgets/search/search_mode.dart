import 'package:flutter/material.dart';

enum SearchMode {
  all,
  movies,
  shows,
  people,
  companies,
  collections;

  static SearchMode? fromName(String? name) {
    for (final mode in values) {
      if (mode.name == name) return mode;
    }
    return null;
  }
}

extension SearchModeView on SearchMode {
  String get label => switch (this) {
        SearchMode.all => 'All',
        SearchMode.movies => 'Films',
        SearchMode.shows => 'Shows',
        SearchMode.people => 'People',
        SearchMode.companies => 'Studios',
        SearchMode.collections => 'Collections',
      };

  String get hintText => switch (this) {
        SearchMode.all => 'Search films, shows or people...',
        SearchMode.movies => 'Search films...',
        SearchMode.shows => 'Search shows...',
        SearchMode.people => 'Search people...',
        SearchMode.companies => 'Search production companies...',
        SearchMode.collections => 'Search collections...',
      };

  IconData get icon => switch (this) {
        SearchMode.all => Icons.search_rounded,
        SearchMode.movies => Icons.movie_filter_rounded,
        SearchMode.shows => Icons.live_tv_rounded,
        SearchMode.people => Icons.person_outline_rounded,
        SearchMode.companies => Icons.business_outlined,
        SearchMode.collections => Icons.folder_special_outlined,
      };
}
