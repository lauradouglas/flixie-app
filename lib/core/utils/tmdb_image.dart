/// A TMDB thumbnail source. Different types support different CDN sizes.
/// Expanded viewers continue to use their original, unmodified URLs.
class TmdbImage {
  const TmdbImage.poster(this.path) : _widths = const [154, 185, 342];
  const TmdbImage.hero(this.path) : _widths = const [154, 185, 342, 500, 780];
  const TmdbImage.still(this.path) : _widths = const [92, 185, 300];
  const TmdbImage.backdrop(this.path) : _widths = const [300];
  const TmdbImage.profile(this.path) : _widths = const [45, 185];

  final String path;
  final List<int> _widths;
  static final _prefix =
      RegExp(r'^https?://image\.tmdb\.org/t/p/(?:original|[wh]\d+)/');

  ({String url, int decodeWidth}) resolve(int pixels) {
    final width = pixels.clamp(1, _widths.last);
    final source = _widths.firstWhere((size) => size >= width);
    final relative = path.replaceFirst(_prefix, '/');
    if (relative.startsWith('http')) return (url: path, decodeWidth: width);
    final file = relative.startsWith('/') ? relative : '/$relative';
    return (
      url: 'https://image.tmdb.org/t/p/w$source$file',
      decodeWidth: width
    );
  }
}
