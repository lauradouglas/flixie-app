import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'first_open_slide.dart';

@Preview(
    name: 'Pick for Us',
    group: 'Little stories',
    size: Size(390, 760),
    wrapper: firstOpenPreviewFrame)
@Preview(
    name: 'Pick for Us · large text',
    group: 'Little stories',
    size: Size(320, 568),
    textScaleFactor: 2,
    wrapper: firstOpenPreviewFrame)
Widget firstOpenPickPreview() =>
    const FirstOpenSlideContent(slide: FirstOpenSlide.picker);

@Preview(
    name: 'Watchlist',
    group: 'Little stories',
    size: Size(390, 760),
    wrapper: firstOpenPreviewFrame)
Widget firstOpenWatchlistPreview() =>
    const FirstOpenSlideContent(slide: FirstOpenSlide.watchlist);

@Preview(
    name: 'Your picks get smarter',
    group: 'Little stories',
    size: Size(390, 760),
    wrapper: firstOpenPreviewFrame)
@Preview(
    name: 'Your picks get smarter · large text',
    group: 'Little stories',
    size: Size(320, 568),
    textScaleFactor: 2,
    wrapper: firstOpenPreviewFrame)
Widget firstOpenMemoryPreview() =>
    const FirstOpenSlideContent(slide: FirstOpenSlide.history);

@Preview(
    name: 'Film people',
    group: 'Little stories',
    size: Size(390, 760),
    wrapper: firstOpenPreviewFrame)
Widget firstOpenPeoplePreview() =>
    const FirstOpenSlideContent(slide: FirstOpenSlide.people);

Widget firstOpenPreviewFrame(Widget child) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.darkTheme,
    home: Scaffold(
        backgroundColor: FlixieColors.background,
        body: SafeArea(
            child: SingleChildScrollView(
                padding: const EdgeInsets.all(22), child: child))));
