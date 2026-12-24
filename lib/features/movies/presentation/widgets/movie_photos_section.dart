import 'package:flutter/material.dart';
import 'package:flixie_app/core/widgets/tmdb_thumbnail.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/skeleton.dart';
import 'package:flixie_app/core/widgets/flixie_section_header.dart';
import 'package:flixie_app/models/movie.dart';
import 'package:flixie_app/models/movie_images.dart';
import 'movie_image_gallery.dart';

class MoviePhotosSection extends StatefulWidget {
  const MoviePhotosSection(
      {super.key,
      required this.movie,
      required this.images,
      required this.loading,
      required this.galleryState,
      required this.loadGallery});
  final Movie movie;
  final MovieImages images;
  final bool loading;
  final String? galleryState;
  final Future<MovieImages?> Function() loadGallery;

  @override
  State<MoviePhotosSection> createState() => _MoviePhotosSectionState();
}

class _MoviePhotosSectionState extends State<MoviePhotosSection> {
  bool _opening = false;

  Future<void> _open({MovieImage? photo}) async {
    if (_opening) return;
    _opening = true;
    try {
      final result =
          widget.images.hasMore ? await widget.loadGallery() : widget.images;
      if (!mounted ||
          result == null ||
          ModalRoute.isCurrentOf(context) == false) {
        return;
      }
      final images = result.gallery;
      if (images.isEmpty) return;
      // The catalogue can change between preview and full reads.
      final index = photo == null
          ? -1
          : images.indexWhere((item) => item.path == photo.path);
      if (index < 0) {
        _openImageGrid(context, widget.movie, images);
      } else {
        _openImageGallery(context, widget.movie, images, index);
      }
    } finally {
      _opening = false;
    }
  }

  bool _onScroll(ScrollNotification event) {
    if (widget.images.hasMore &&
        widget.galleryState == null &&
        (event is ScrollUpdateNotification ||
            event is OverscrollNotification) &&
        event.metrics.extentAfter < event.metrics.viewportDimension) {
      widget.loadGallery();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.loading) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FlixieSectionHeader(title: 'Photos'),
          SizedBox(height: 10),
          SizedBox(
            height: 126,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: NeverScrollableScrollPhysics(),
              child: Row(
                children: [
                  SkeletonBox(width: 224, height: 126, borderRadius: 14),
                  SizedBox(width: 10),
                  SkeletonBox(width: 224, height: 126, borderRadius: 14),
                ],
              ),
            ),
          ),
        ],
      );
    }

    final images = widget.images.gallery;
    final total = widget.images.galleryCount;
    if (images.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const FlixieSectionHeader(title: 'Photos'),
              TextButton(
                onPressed: _open,
                style: TextButton.styleFrom(
                  foregroundColor: FlixieColors.primary,
                  textStyle: const TextStyle(fontWeight: FontWeight.w600),
                ),
                child: LoadingActionLabel(
                  loading: widget.galleryState == 'loading',
                  text: 'See all ($total)',
                ),
              ),
            ],
          ),
        ),
        if (widget.galleryState == 'error')
          TextButton(
              onPressed: _open,
              child: const Text('Couldn’t load all photos. Retry')),
        const SizedBox(height: 8),
        SizedBox(
          height: 126,
          child: NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: images.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final image = images[index];
                  final width = (126 * image.aspectRatio).clamp(84.0, 224.0);
                  return Semantics(
                    button: true,
                    label: 'Open photo ${index + 1} of $total',
                    child: InkWell(
                      onTap: () => _open(photo: image),
                      borderRadius: BorderRadius.circular(14),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: TmdbThumbnail(
                          image: image.thumbnail,
                          width: width,
                          height: 126,
                          fit: image.aspectRatio > 1
                              ? BoxFit.cover
                              : BoxFit.contain,
                          placeholder: (_, __) => SkeletonBox(
                            width: width,
                            height: 126,
                            borderRadius: 14,
                          ),
                          errorWidget: (_, __, ___) => Container(
                            width: width,
                            height: 126,
                            color: context.colors.surface,
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: context.colors.medium,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              )),
        ),
      ],
    );
  }

  void _openImageGallery(
    BuildContext context,
    Movie movie,
    List<MovieImage> images,
    int initialIndex,
  ) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (_, animation, __) => FadeTransition(
          opacity: animation,
          child: MovieImageGalleryViewer(
            movieTitle: movie.title,
            images: images,
            initialIndex: initialIndex,
          ),
        ),
      ),
    );
  }

  void _openImageGrid(
      BuildContext context, Movie movie, List<MovieImage> images) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MovieImageGridScreen(
          movieTitle: movie.title,
          images: images,
        ),
      ),
    );
  }
}
