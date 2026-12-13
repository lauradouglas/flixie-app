// Offline development target; all ratings are fictional and saves stay in memory.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/presentation/widgets/season_ratings_previews.dart';

void main() {
  if (!kDebugMode) throw StateError('Season rating fixtures are debug-only.');
  runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      home: const SeasonRatingsPreview()));
}
