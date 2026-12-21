import 'package:flutter/material.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/network/local_host.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/widget/heritage_art.dart';

/// A picture from the app itself (`assets/...`) or from the API (a relative
/// `/storage/...` path or a full URL). When there is none, or it cannot be
/// loaded, the gold heritage drawing is shown with [icon].
class AppNetworkImage extends StatelessWidget {
  final String path;
  final double? width;
  final double? height;
  final BoxFit fit;
  final IconData icon;

  /// The height it is drawn at, for small pictures: a photo of the app is then
  /// decoded at about that size, which opens a list of cards faster.
  final double? decodeHeight;

  const AppNetworkImage(
    this.path, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.icon = Icons.image_outlined,
    this.decodeHeight,
  });

  @override
  Widget build(BuildContext context) {
    Widget missing() => HeritageArt(icon: icon, width: width, height: height);

    if (path.isEmpty) return missing();

    if (path.startsWith('assets/')) {
      return Image.asset(
        path,
        width: width,
        height: height,
        fit: fit,
        cacheHeight: decodeHeight == null
            ? null
            : (decodeHeight! * MediaQuery.devicePixelRatioOf(context)).ceil(),
        errorBuilder: (context, error, stackTrace) => missing(),
      );
    }

    return Image.network(
      imageUrl(path),
      width: width,
      height: height,
      fit: fit,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : Container(
              width: width,
              height: height,
              color: context.appColors.muted.withValues(alpha: 0.18),
            ),
      errorBuilder: (context, error, stackTrace) => missing(),
    );
  }
}

/// A place's first photo, or the drawing with its category's icon.
class PlaceImage extends StatelessWidget {
  final Place place;
  final double? width;
  final double? height;

  /// See [AppNetworkImage.decodeHeight].
  final double? decodeHeight;

  const PlaceImage(
    this.place, {
    super.key,
    this.width,
    this.height,
    this.decodeHeight,
  });

  @override
  Widget build(BuildContext context) => AppNetworkImage(
        place.images.isEmpty ? '' : place.images.first,
        width: width,
        height: height,
        decodeHeight: decodeHeight ?? height,
        icon: PlaceCategory.icon(place.category),
      );
}
