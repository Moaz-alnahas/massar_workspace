import 'package:flutter/material.dart';
import 'package:massar/app/core/config/social_links.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/utils/open_link.dart';
import 'package:massar/app/core/widget/app_network_image.dart';

/// An offer as a wide banner on Home: what it is at the start, its photo
/// fading in from the end.
class OfferBanner extends StatelessWidget {
  final OfferData offer;
  final VoidCallback? onTap;

  const OfferBanner({super.key, required this.offer, this.onTap});

  @override
  Widget build(BuildContext context) => _Banner(
        image: offer.image,
        title: offer.titleFor(arabic: context.s.isArabic),
        text: offer.place?.nameFor(arabic: context.s.isArabic) ??
            offer.descriptionFor(arabic: context.s.isArabic),
        onTap: onTap,
      );
}

/// "Advertise your offers here": opens a WhatsApp chat with Massar.
class AdvertiseBanner extends StatelessWidget {
  const AdvertiseBanner({super.key});

  @override
  Widget build(BuildContext context) => _Banner(
        image: '',
        title: context.s.advertiseTitle,
        text: context.s.advertiseText,
        onTap: SocialLinks.whatsapp.isEmpty
            ? null
            : () => openLink(context, SocialLinks.whatsapp),
      );
}

class _Banner extends StatelessWidget {
  final String image;
  final String title;
  final String text;
  final VoidCallback? onTap;

  const _Banner({
    required this.image,
    required this.title,
    required this.text,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Material(
      color: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.h),
        side: BorderSide(color: colors.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Row(
              children: [
                const Spacer(flex: 5),
                Expanded(
                  flex: 5,
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (bounds) => const LinearGradient(
                      begin: AlignmentDirectional.centerStart,
                      end: AlignmentDirectional.centerEnd,
                      colors: [Colors.transparent, Colors.black],
                      stops: [0, 0.6],
                    ).createShader(
                      bounds,
                      textDirection: Directionality.of(context),
                    ),
                    child: AppNetworkImage(
                      image,
                      height: double.infinity,
                      icon: Icons.local_offer_outlined,
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: AppSpacing.card,
              child: FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: 0.66,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Image.asset(
                          'assets/images/logo_mark.png',
                          height: 18.h,
                          color: colors.onCard,
                          excludeFromSemantics: true,
                        ),
                        SizedBox(width: AppSpacing.xs),
                        Text(
                          'OFFERS',
                          style: TextStyle(
                            color: colors.accent,
                            fontSize: 11.h,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6.h),
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.onCard,
                          fontSize: 16.h,
                          height: 1.3,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: colors.muted, fontSize: 12.h),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
