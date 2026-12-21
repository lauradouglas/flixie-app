import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/storage/lru_cache.dart';
import '../models/flixie_pick.dart';
import '../models/pick_reader_details.dart';

/// Public server-owned posts. An explicit asset bundle supplies isolated fixtures.
class FlixiePicksCatalog {
  FlixiePicksCatalog({AssetBundle? bundle, DateTime Function()? now})
      : _bundle = bundle,
        _now = now ?? DateTime.now;
  static const freshness = Duration(seconds: 30);
  final DateTime Function() _now;
  static final instance = FlixiePicksCatalog();
  final AssetBundle? _bundle;
  // The Home preview has its own slot (null) and never replaces page one.
  final _pages =
      LruCache<int?, ({List<FlixiePick> posts, bool more, DateTime expires})>(
          8);
  bool hasMore(int page) => _pages.peek(page)?.more ?? false;

  void invalidatePages() => _pages.clear();

  Future<List<FlixiePick>> loadPreview() async {
    if (_bundle != null) return (await load()).take(1).toList(growable: false);
    return _page(null);
  }

  Future<List<FlixiePick>> _page(int? page) async {
    final cached = _pages[page];
    if (cached != null && _now().isBefore(cached.expires)) return cached.posts;
    final raw = await ApiClient.get('/picks',
        queryParams: page == null
            ? {'summary': 'true', 'limit': '1'}
            : {'page': '$page'},
        authenticated: false) as Map;
    final items = raw['items'] as List;
    // Older servers can ignore the limit. Only materialise the first card.
    final posts = _parsePosts(page == null ? items.take(1) : items);
    _pages[page] = (
      posts: posts,
      more: raw['hasMore'] == true,
      expires: _now().add(freshness)
    );
    return posts;
  }

  Future<PickReaderDetails> loadReaderDetails(String slug) async {
    final raw = await ApiClient.get(
        '/users/me/picks/${Uri.encodeComponent(slug)}/ratings',
        queryParams: {'include': 'latest-watch'});
    return PickReaderDetails.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Future<List<FlixiePick>> load({String? slug, int page = 1}) async {
    if (_bundle != null) {
      final posts = await _bundle.loadStructuredData(
          'assets/editorial/flixie_picks.json', _parseBundle);
      return slug == null
          ? posts
          : posts.where((post) => post.slug == slug).toList(growable: false);
    }
    if (slug == null) return _page(page);
    if (!RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$').hasMatch(slug)) {
      return [];
    }
    try {
      // Recheck publication when opening or explicitly refreshing an article.
      final raw = await ApiClient.get('/picks/$slug', authenticated: false);
      return [FlixiePick.fromJson(Map<String, dynamic>.from(raw as Map))];
    } on ApiException catch (error) {
      // A withdrawn or unknown post must never reappear from the bundled pilot.
      if (error.statusCode == 404) {
        invalidatePages();
        return [];
      }
      rethrow;
    }
  }

  Future<List<FlixiePick>> _parseBundle(String content) async {
    final json = jsonDecode(content) as Map<String, dynamic>;
    if (json['schemaVersion'] != 1) {
      throw const FormatException('Unsupported Picks catalogue');
    }
    return _parsePosts(json['posts'] as List);
  }

  List<FlixiePick> _parsePosts(Iterable<dynamic> values) {
    final posts = List<FlixiePick>.unmodifiable(values.map(
        (post) => FlixiePick.fromJson(Map<String, dynamic>.from(post as Map))));
    if (posts.map((post) => post.slug).toSet().length != posts.length) {
      throw const FormatException('Duplicate Picks article');
    }
    return posts;
  }
}
