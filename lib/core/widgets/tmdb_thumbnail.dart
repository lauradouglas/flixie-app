import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';

import '../utils/tmdb_image.dart';
export '../utils/tmdb_image.dart';

/// Use the rendered slot and screen density for both download and decode.
/// A single decode dimension preserves the aspect ratio of the source.
class TmdbThumbnail extends StatelessWidget {
  const TmdbThumbnail({
    super.key,
    required this.image,
    this.fit = BoxFit.contain,
    this.width,
    this.height,
    this.placeholder,
    required this.errorWidget,
  });

  final TmdbImage image;
  final BoxFit fit;
  final double? width, height;
  final PlaceholderWidgetBuilder? placeholder;
  final LoadingErrorWidgetBuilder errorWidget;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final logicalWidth = box.constrainWidth(width ?? double.infinity);
        final pixels = (logicalWidth.isFinite
                ? logicalWidth * MediaQuery.devicePixelRatioOf(context)
                : 780.0)
            .ceil();
        final request = image.resolve(pixels);
        return CachedNetworkImage(
          imageUrl: request.url,
          width: width,
          height: height,
          fit: fit,
          memCacheWidth: request.decodeWidth,
          placeholder: placeholder,
          errorWidget: errorWidget,
        );
      });
}
