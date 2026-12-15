import 'package:flutter/material.dart';
import 'package:massar/app/core/network/local_host.dart';
import 'package:massar/app/core/resource/app_colors.dart';

/// A picture from the API (a relative `/storage/...` path or a full URL).
/// While it loads, and if it cannot be loaded, a neutral box with an icon is
/// shown: the same one in every screen, in light and dark mode.
class AppNetworkImage extends StatelessWidget {
  final String path;
  final double? width;
  final double? height;
  final BoxFit fit;

  const AppNetworkImage(
    this.path, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    Widget placeholder({bool loading = false}) {
      final muted = context.appColors.muted;

      return Container(
        width: width,
        height: height,
        color: muted.withValues(alpha: 0.18),
        child: loading
            ? null
            : Icon(Icons.image_not_supported_outlined, color: muted),
      );
    }

    if (path.isEmpty) return placeholder();

    return Image.network(
      imageUrl(path),
      width: width,
      height: height,
      fit: fit,
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : placeholder(loading: true),
      errorBuilder: (context, error, stackTrace) => placeholder(),
    );
  }
}
