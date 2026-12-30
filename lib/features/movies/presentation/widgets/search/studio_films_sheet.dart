import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/search_result.dart';
import 'package:flixie_app/models/movie_short.dart';
import '../../controllers/search_controller.dart';
import 'search_results_view.dart';
import 'search_save_button.dart';

Future<MovieShort?> showStudioFilms(
        BuildContext context, SearchEntityResult studio) =>
    showModalBottomSheet<MovieShort>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.colors.surface,
      constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .87, maxWidth: 720),
      builder: (context) => SearchWatchlistScope(
          child: ChangeNotifierProvider(
              create: (_) => SearchScreenController.studio(studio),
              child: SafeArea(
                top: false,
                child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(children: [
                      Flexible(
                          flex: 1,
                          child: SingleChildScrollView(
                              child: Row(children: [
                            Expanded(
                                child: Text(studio.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge)),
                            const CloseButton(),
                          ]))),
                      Expanded(
                          flex: 5,
                          child: Consumer<SearchScreenController>(
                              builder: (context, state, _) => SearchResultsView(
                                  state: state,
                                  onResult: (item) =>
                                      Navigator.pop(context, item.movie),
                                  onClear: () => Navigator.pop(context)))),
                    ])),
              ))),
    );
