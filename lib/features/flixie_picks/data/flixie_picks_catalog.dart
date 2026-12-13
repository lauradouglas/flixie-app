import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flixie_app/core/api/api_client.dart';
import '../models/flixie_pick.dart';
import '../models/pick_reader_details.dart';

/// Public server-owned posts. An explicit asset bundle supplies isolated fixtures.
class FlixiePicksCatalog {
  FlixiePicksCatalog({AssetBundle? bundle}) : _bundle = bundle;
  static final instance = FlixiePicksCatalog();
  final AssetBundle? _bundle;
  final Map<int, bool> _more = {};
  bool hasMore(int page) => _more[page] ?? false;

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
    if (slug != null && !RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$').hasMatch(slug)) {
      return [];
    }
    try {
      final raw = await ApiClient.get(slug == null ? '/picks' : '/picks/$slug',
          queryParams: slug == null ? {'page': '$page'} : null,
          authenticated: false);
      final json = Map<String, dynamic>.from(raw as Map);
      if (slug != null) return [FlixiePick.fromJson(json)];
      _more[page] = json['hasMore'] == true;
      return _parsePosts(json['items'] as List);
    } on ApiException catch (error) {
      // A withdrawn or unknown post must never reappear from the bundled pilot.
      if (slug != null && error.statusCode == 404) return [];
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

  List<FlixiePick> _parsePosts(List<dynamic> values) {
    final posts = List<FlixiePick>.unmodifiable(values.map(
        (post) => FlixiePick.fromJson(Map<String, dynamic>.from(post as Map))));
    if (posts.map((post) => post.slug).toSet().length != posts.length) {
      throw const FormatException('Duplicate Picks article');
    }
    return posts;
  }
}
