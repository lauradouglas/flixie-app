import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/models/review.dart';

enum ReviewMediaType { movie, show }

/// The first four reviews and their visible total belong to the detail tab.
/// Only the open sheet follows the viewer-specific continuation.
class TitleReviewPage {
  const TitleReviewPage(this.items, {int? total, this.loadNext})
      : _total = total;

  final List<Review> items;
  final int? _total;
  int get total => _total ?? items.length;
  final Future<TitleReviewPage> Function()? loadNext;

  TitleReviewPage withReview(Review review, {bool editing = false}) {
    final exists = items.any((item) => item.id == review.id);
    return TitleReviewPage(
      [review, ...items.where((item) => item.id != review.id)],
      total: exists || editing ? total : total + 1,
      loadNext: loadNext,
    );
  }
}

/// Movie and show reviews share the backend media-review endpoint.
class MediaReviewService {
  static Future<TitleReviewPage> getReviews(ReviewMediaType type, int id,
      {String? userId, String? cursor}) async {
    final data = await ApiClient.get(
        '/users/${type.name.toUpperCase()}/$id/reviews',
        queryParams: {
          if (userId != null) 'userId': userId,
          'page': 'true',
          if (cursor != null) 'cursor': cursor,
        });
    // Older servers ignore page=true and return the complete list.
    final page = data is Map<String, dynamic> ? data : null;
    final rows = (page == null ? data : page['items']) as List;
    final items = rows
        .map((item) => Review.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
    final next = page?['nextCursor'] as String?;
    final total = page?['total'] as int?;
    final invalidTotal = cursor == null &&
        (total == null ||
            total < items.length ||
            (total > items.length) != (next != null));
    final invalidCursor =
        next != null && (next.isEmpty || next == cursor || items.isEmpty);
    if (page != null && (invalidTotal || invalidCursor)) {
      throw const FormatException('Invalid review page');
    }
    return TitleReviewPage(items,
        total: total,
        loadNext: next == null
            ? null
            : () => getReviews(type, id, userId: userId, cursor: next));
  }
}
