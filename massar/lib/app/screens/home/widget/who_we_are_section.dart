import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:massar/app/core/config/app_config.dart';
import 'package:massar/app/core/config/social_links.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/utils/open_link.dart';

/// The end of Home: a short "Who we are" and the social buttons
/// from [SocialLinks].
class WhoWeAreSection extends StatelessWidget {
  const WhoWeAreSection({super.key});

  Future<void> _open(BuildContext context, String url) =>
      openLink(context, url);

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final s = context.s;

    final links = <(String, IconData, String)>[
      ('facebook', FontAwesomeIcons.facebookF, SocialLinks.facebook),
      ('whatsapp', FontAwesomeIcons.whatsapp, SocialLinks.whatsapp),
      ('instagram', FontAwesomeIcons.instagram, SocialLinks.instagram),
    ].where((l) => l.$3.isNotEmpty).toList();

    return Padding(
      padding: AppSpacing.screenH,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(18.h),
          border: Border.all(color: colors.divider),
        ),
        child: Column(
          children: [
            Image.asset(
              'assets/images/logo_mark.png',
              height: 40.h,
              color: colors.onCard,
            ),
            SizedBox(height: AppSpacing.sm),
            Text(
              s.whoWeAre,
              style: TextStyle(
                fontSize: 17.h,
                fontWeight: FontWeight.w700,
                color: colors.onCard,
              ),
            ),
            SizedBox(height: AppSpacing.xs),
            Text(
              s.whoWeAreText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.h,
                height: 1.5,
                color: colors.muted,
              ),
            ),
            if (links.isNotEmpty) ...[
              SizedBox(height: AppSpacing.md),
              Text(
                s.followUs,
                style: TextStyle(
                  fontSize: 13.h,
                  fontWeight: FontWeight.w600,
                  color: colors.onCard,
                ),
              ),
              SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final (name, icon, url) in links)
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                      ),
                      child: Tooltip(
                        message: name,
                        child: Material(
                          key: ValueKey('social_$name'),
                          color: colors.accent.withValues(alpha: 0.12),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => _open(context, url),
                            child: SizedBox(
                              width: 48.h,
                              height: 48.h,
                              child: Center(
                                child: FaIcon(
                                  icon,
                                  size: 20.h,
                                  color: colors.accent,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
            // OpenStreetMap asks for this wherever its data is shown: the
            // server's places come from it, the app's own file does not.
            if (!AppConfig.useBundledCatalog) ...[
              SizedBox(height: AppSpacing.md),
              Text(
                s.placesDataAttribution,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.h, color: colors.muted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
