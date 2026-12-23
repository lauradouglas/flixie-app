import 'package:flixie_app/core/storage/lru_cache.dart';
import 'package:flixie_app/core/auth/firebase_environment.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/api/reference_catalogue.dart';
import 'package:flixie_app/models/profile_avatar.dart';

class AvatarUrlResolver {
  static final shared = AvatarUrlResolver();

  AvatarUrlResolver(
      {FirebaseStorage? storage, Future<String> Function(String)? loader})
      : _storage = storage,
        _loader = loader;

  final FirebaseStorage? _storage;
  final Future<String> Function(String)? _loader;
  final _cache = LruCache<String, Future<String>>(200);

  Future<String> resolve(String storagePath, {bool retry = false}) {
    final cached = _cache[storagePath];
    if (!retry && cached != null) return cached;
    final request = Future<String>.sync(() =>
        _loader?.call(storagePath) ??
        (_storage ?? FirebaseEnvironment.storage)
            .ref(storagePath)
            .getDownloadURL());
    _cache[storagePath] = request;
    request.then<void>((_) {}, onError: (Object error, StackTrace stack) {
      // A late failure must not evict a successful retry or a new session.
      if (identical(_cache.peek(storagePath), request)) {
        _cache.remove(storagePath);
      }
    });
    return request;
  }

  void clear([String? storagePath]) {
    storagePath == null ? _cache.clear() : _cache.remove(storagePath);
  }
}

class AvatarService {
  static Future<List<ProfileAvatar>> getAvatars() => _avatars.read();
  static final _avatars = ReferenceCatalogue<ProfileAvatar>(() async {
    final data = await ApiClient.get('/avatars');
    final avatars = (data as Map<String, dynamic>)['avatars'] as List? ?? [];
    return avatars
        .map((item) => ProfileAvatar.fromJson(item as Map<String, dynamic>));
  });

  static Future<ProfileAvatar> selectAvatar(int avatarId) async {
    final data = await ApiClient.patch(
      '/users/me/avatar',
      body: {'avatarId': avatarId},
    );
    return ProfileAvatar.fromJson(
      (data as Map<String, dynamic>)['avatar'] as Map<String, dynamic>,
    );
  }

  static Future<List<String>> selectBorder(String border) async {
    final result = await ApiClient.patch('/users/me/avatar-border',
        body: {'border': border});
    return List<String>.from(result['profileBadges'] as List);
  }

  static Future<void> removeAvatar() => ApiClient.delete('/users/me/avatar');
}
