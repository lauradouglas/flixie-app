import 'package:flixie_app/features/discovery/presentation/widgets/context_guide.dart';
import 'package:flixie_app/core/utils/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/review.dart';
import 'package:flixie_app/features/movies/presentation/widgets/review_card.dart';

class MediaReviewsSection extends StatelessWidget {
  const MediaReviewsSection(
      {super.key,
      required this.reviews,
      required this.currentUserId,
      required this.onWriteReview,
      this.onRate,
      this.loading = false,
      this.failed = false,
      this.onRetry,
      this.onJoin,
      this.onSignin,
      this.mediaTitle,
      this.mediaPoster});

  final List<Review> reviews;
  final String? currentUserId;
  final VoidCallback onWriteReview;
  final bool loading, failed;
  final VoidCallback? onRetry, onJoin, onSignin, onRate;
  final String? mediaTitle, mediaPoster;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
              width: double.infinity,
              child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      Flexible(
                          child: Text('Reviews',
                              style: TextStyle(
                                  color: context.colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700))),
                      if (currentUserId != null && !loading && !failed) ...[
                        const SizedBox(width: 8),
                        Text('${reviews.length}',
                            style: TextStyle(
                                color: context.colors.light, fontSize: 12)),
                      ],
                      if (onRate != null) ContextGuideButton(guide: ContextGuide.ratings, onStart: onRate!),
                    ]),
                    if (currentUserId != null &&
                        (reviews.isNotEmpty || loading || failed))
                      TextButton.icon(
                          onPressed: onWriteReview,
                          icon: const Icon(Icons.edit_outlined, size: 17),
                          label: const Text('Write review',
                              style: TextStyle(fontSize: 14))),
                  ])),
          const SizedBox(height: 12),
          if (currentUserId == null)
            _invitation(context, guest: true)
          else if (loading && reviews.isEmpty)
            const ContentPlaceholder(
                label: 'Loading reviews', style: ContentPlaceholderStyle.review)
          else if (failed)
            TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Couldn’t load reviews · Retry'))
          else if (reviews.isEmpty)
            _invitation(context, guest: false)
          else ...[
            for (final review in reviews.take(4))
              ReviewCard(
                  key: ValueKey(review.id),
                  review: review,
                  currentUserId: currentUserId,
                  mediaTitle: mediaTitle,
                  mediaPoster: mediaPoster),
            if (reviews.length > 4)
              Center(
                  child: TextButton(
                      onPressed: () => _showAll(context),
                      child: Text('See all ${reviews.length} reviews →'))),
          ],
        ],
      );

  Widget _invitation(BuildContext context, {required bool guest}) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Icon(Icons.rate_review_outlined,
            size: 38, color: context.colors.primaryText),
        const SizedBox(height: 16),
        Text(guest ? 'Everyone has a take.' : 'What did you think?',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(
            guest
                ? 'Join Flixie to read reviews and share your own.'
                : 'No reviews for this title yet. Be the first to share your take.',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 14, height: 1.5, color: context.colors.light)),
        const SizedBox(height: 20),
        FilledButton(
            onPressed: guest ? onJoin ?? onWriteReview : onWriteReview,
            child: Text(
                guest ? 'Join free to read reviews' : 'Write the first review',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w700))),
        if (guest) ...[
          const SizedBox(height: 8),
          TextButton(
              onPressed: onSignin ?? onWriteReview,
              child: Text.rich(
                  TextSpan(children: [
                    TextSpan(
                        text: 'Already a member? ',
                        style: TextStyle(color: context.colors.light)),
                    const TextSpan(
                        text: 'Sign in',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                  ]),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12))),
        ],
      ]));

  Future<void> _showAll(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        backgroundColor: context.colors.background,
        builder: (context) => SizedBox(
            height: MediaQuery.sizeOf(context).height * .85,
            child: Column(children: [
              Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
                  child: Row(children: [
                    Expanded(
                        child: Text('All Reviews (${reviews.length})',
                            style: TextStyle(
                                color: context.colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold))),
                    IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close)),
                  ])),
              Divider(height: 1, color: context.colors.tabBarBorder),
              Expanded(
                  child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: reviews.length,
                      itemBuilder: (_, index) => ReviewCard(
                          key: ValueKey(reviews[index].id),
                          review: reviews[index],
                          currentUserId: currentUserId,
                          mediaTitle: mediaTitle,
                          mediaPoster: mediaPoster))),
            ])),
      );
}
