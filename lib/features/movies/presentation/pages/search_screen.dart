import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/core/widgets/flixie_wordmark.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/analytics/detail_source.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/features/collections/collection_screen.dart';
import 'package:flixie_app/models/search_result.dart';
import '../controllers/search_controller.dart';
import '../widgets/search/search_controls.dart';
import '../widgets/search/search_save_button.dart';
import '../widgets/search/search_default_view.dart';
import '../widgets/search/search_results_view.dart';
import '../widgets/search/search_mode.dart';
import '../widgets/search/studio_films_sheet.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    this.focusSearch = false,
    this.initialMode,
    this.onFocusHandled,
  });
  final bool focusSearch;
  final SearchMode? initialMode;
  final VoidCallback? onFocusHandled;
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  late final SearchScreenController _search;
  @override
  void initState() {
    super.initState();
    _search = SearchScreenController(
      onSearchCompleted: (mode, count) => context
          .read<AnalyticsController?>()
          ?.searchCompleted(mode: mode.name, resultCount: count),
    );
    if (widget.initialMode != null) _search.setMode(widget.initialMode!);
    if (widget.focusSearch) _focusSearch();
  }

  @override
  void didUpdateWidget(covariant SearchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialMode != null &&
        (widget.initialMode != oldWidget.initialMode ||
            (widget.focusSearch && !oldWidget.focusSearch))) {
      _search.setMode(widget.initialMode!);
    }
    if (widget.focusSearch && !oldWidget.focusSearch) _focusSearch();
  }

  void _focusSearch() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _text.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _text.text.length,
      );
      _focus.requestFocus();
      widget.onFocusHandled?.call();
    });
  }

  void _openResult(SearchResultItem item) {
    final credit = _search.credits?.titles.indexOf(item) ?? -1;
    _search.saveHistory(_search.query,
        item: credit >= 0 ? _search.featured : item);
    final position = credit >= 0
        ? credit + 1
        : (_search.results?.results.indexOf(item) ?? -1) + 1;
    context.read<AnalyticsController?>()?.searchResultOpened(
          mode: _search.mode.name,
          resultType: item.person != null
              ? 'person'
              : item.show != null
                  ? 'show'
                  : 'movie',
          position: position,
        );
    if (item.person != null) {
      context.push(
        personDetailPath(item.person!.id, source: DetailSource.search),
      );
    } else if (item.show != null) {
      context.push(
        showDetailPath(item.show!.id, source: DetailSource.search),
        extra: {'title': item.show!.name, 'poster': item.show!.posterPath},
      );
    } else if (item.movie != null) {
      context.push(
        movieDetailPath(item.movie!.id, source: DetailSource.search),
        extra: {'title': item.movie!.name, 'poster': item.movie!.poster},
      );
    }
  }

  void _openEntity(SearchEntityResult item) async {
    if (item.type == SearchEntityType.collection) {
      if (!await GuestAccess.require(context,
          title: 'Explore your collections', path: '/search')) {
        return;
      }
      if (!mounted) return;
      _recordEntityOpen(item, 'collection');
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => CollectionScreen(collectionId: item.id),
        ),
      );
    } else {
      _recordEntityOpen(item, 'company');
      _focus.unfocus();
      final film = await showStudioFilms(context, item);
      if (!mounted || film == null) return;
      context.push(movieDetailPath(film.id, source: DetailSource.search),
          extra: {'title': film.name, 'poster': film.poster});
    }
  }

  void _recordEntityOpen(SearchEntityResult item, String type) {
    _search.saveHistory(_search.query, entity: item);
    context.read<AnalyticsController?>()?.searchResultOpened(
          mode: _search.mode.name,
          resultType: type,
          position: (_search.entityResults?.results.indexOf(item) ?? -1) + 1,
        );
  }

  @override
  void dispose() {
    _focus.dispose();
    _text.dispose();
    _search.dispose();
    super.dispose();
  }

  void _advanced() {
    _focus.unfocus();
    context.push('/search/advanced');
  }

  void _clear() {
    _text.clear();
    _search.changeQuery('');
    _focus.requestFocus();
  }

  void _repeat(String query) {
    _text.text = query;
    final mode = SearchMode.fromName(_search.detailsFor(query)?.mode);
    if (_search.mode == SearchMode.all && mode != null) _search.setMode(mode);
    _search.submit(query);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final compact =
        size.width < 100 + MediaQuery.textScalerOf(context).scale(180);
    return SearchWatchlistScope(
        child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        toolbarHeight: size.height < 500 ? 48 : 64,
        titleSpacing: 20,
        title: const FlixieWordmark(fontSize: 31),
        actions: [
          if (compact)
            IconButton(
                tooltip: 'Advanced search',
                icon: const Icon(Icons.tune),
                onPressed: _advanced)
          else
            TextButton.icon(
                onPressed: _advanced,
                style: TextButton.styleFrom(
                    foregroundColor: context.colors.primaryText),
                icon: const Icon(Icons.tune, size: 18),
                label: const Text('Advanced')),
          const _SearchNotificationsButton(),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Center(
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),
                child: Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: size.width < 366 ? 15 : 20),
                    child: ListenableBuilder(
                        listenable: _search,
                        builder: (context, _) => LayoutBuilder(
                              builder: (context, box) => Column(children: [
                                SearchQueryField(
                                    controller: _text,
                                    focusNode: _focus,
                                    query: _search.query,
                                    mode: _search.mode,
                                    onChanged: _search.changeQuery,
                                    onSubmitted: _search.submit,
                                    onClear: _clear),
                                if (box.maxHeight > 170)
                                  SearchModeSelector(
                                      value: _search.mode,
                                      onChanged: _search.setMode),
                                Expanded(
                                    child: _search.query.trim().isEmpty
                                        ? SearchDefaultView(
                                            state: _search,
                                            onAdvanced: _advanced,
                                            onHistory: _repeat)
                                        : SearchResultsView(
                                            state: _search,
                                            onResult: _openResult,
                                            onEntity: _openEntity,
                                            onClear: _clear)),
                              ]),
                            ))))),
      ),
    ));
  }
}

class _SearchNotificationsButton extends StatelessWidget {
  const _SearchNotificationsButton();
  @override
  Widget build(BuildContext context) {
    final signedIn =
        context.select<AuthProvider, bool>((auth) => auth.dbUser != null);
    if (!signedIn) return const SizedBox.shrink();
    final count = context.select<AuthProvider, int>(
      (auth) => auth.unreadNotificationCount,
    );
    return IconButton(
      onPressed: () => context.push('/notifications'),
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text(count < 100 ? '$count' : '99+'),
        backgroundColor: FlixieColors.notificationBadge,
        textColor: FlixieColors.onNotificationBadge,
        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
        child: Icon(Icons.notifications_outlined, color: context.colors.white),
      ),
    );
  }
}
