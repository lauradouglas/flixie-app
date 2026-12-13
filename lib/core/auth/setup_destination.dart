/// Only supported internal destinations can survive setup.
/// This is navigation state, never an authorization decision.
String? setupDestination(String value) {
  final uri = Uri.tryParse(value);
  if (uri == null ||
      uri.hasScheme ||
      uri.hasAuthority ||
      !value.startsWith('/')) {
    return null;
  }
  final path = uri.path;
  if (RegExp(r'^/(movies|shows|people)/[0-9]+$').hasMatch(path)) {
    return uri.toString();
  }
  if ([
    '/play',
    '/play/pip-pairs',
    '/play/space-premiere',
    '/play/popcorn-catch'
  ].contains(path)) {
    return path;
  }
  if (path == '/flixie-lists' ||
      RegExp(r'^/flixie-lists/[a-zA-Z0-9-]+$').hasMatch(path)) {
    return uri.toString();
  }
  if ((path == '/watchlist' || path == '/profile/diary') &&
      uri.queryParameters['checkIn'] == 'log') {
    return '$path?checkIn=log';
  }
  if (path == '/watchlist') return '/watchlist';
  if (path == '/social') return '/social';
  if (path == '/search' && uri.queryParameters['focus'] == '1') {
    return '/search?focus=1';
  }
  if (RegExp(r'^/(groups|watch-requests|friends|movie-lists)/[^/]+$')
          .hasMatch(path) ||
      RegExp(r'^/genre-communities/-?[0-9]+(?:/discussions/[^/]+)?$')
          .hasMatch(path) ||
      RegExp(r'^/watch-invites/[A-Za-z0-9_-]{43}$').hasMatch(path) ||
      RegExp(r'^/community-invites/[A-Za-z0-9_-]{43}$').hasMatch(path) ||
      path == '/private-communities' ||
      path == '/notifications') {
    return uri.toString();
  }
  return null;
}
