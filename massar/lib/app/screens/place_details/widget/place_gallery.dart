import 'package:flutter/material.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/widget/app_network_image.dart';

/// The place's photos, swiped sideways, with a dot per photo.
class PlaceGallery extends StatefulWidget {
  final List<String> images;

  /// Shown when there is no photo.
  final IconData icon;

  const PlaceGallery({
    super.key,
    required this.images,
    this.icon = Icons.image_outlined,
  });

  @override
  State<PlaceGallery> createState() => _PlaceGalleryState();
}

class _PlaceGalleryState extends State<PlaceGallery> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    final height = 230.h;
    final radius = BorderRadius.circular(18.h);

    if (images.isEmpty) {
      return ClipRRect(
        borderRadius: radius,
        child: AppNetworkImage(
          '',
          height: height,
          width: double.infinity,
          icon: widget.icon,
        ),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: height,
          child: PageView.builder(
            itemCount: images.length,
            onPageChanged: (page) => setState(() => _page = page),
            itemBuilder: (context, index) => Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
              child: ClipRRect(
                borderRadius: radius,
                child: AppNetworkImage(
                  images[index],
                  width: double.infinity,
                  height: height,
                  icon: widget.icon,
                ),
              ),
            ),
          ),
        ),
        if (images.length > 1) ...[
          SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < images.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: EdgeInsets.symmetric(horizontal: 3.h),
                  width: i == _page ? 18.h : 6.h,
                  height: 6.h,
                  decoration: BoxDecoration(
                    color: i == _page
                        ? context.appColors.onScreen
                        : context.appColors.muted.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(3.h),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
