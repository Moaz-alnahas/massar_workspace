import 'package:flutter/material.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/widget/helper_text.dart';
import 'package:massar/app/core/widget/offer_card.dart';

/// The place's own offers. The one the user tapped to get here
/// ([highlightOfferId]) comes first, outlined, with [highlightKey] so the
/// screen can scroll to it.
class PlaceOffersSection extends StatelessWidget {
  final List<OfferData> offers;
  final int? highlightOfferId;
  final Key? highlightKey;

  const PlaceOffersSection({
    super.key,
    required this.offers,
    this.highlightOfferId,
    this.highlightKey,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final sorted = [...offers]..sort((a, b) =>
        (b.id == highlightOfferId ? 1 : 0)
            .compareTo(a.id == highlightOfferId ? 1 : 0));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: s.placeOffers,
          trailing: offers.isEmpty
              ? null
              : Text(
                  '${offers.length}',
                  style: TextStyle(
                    color: context.appColors.muted,
                    fontSize: 14.h,
                  ),
                ),
        ),
        SizedBox(height: AppSpacing.sm),
        if (sorted.isEmpty)
          HelperText(s.noPlaceOffers, icon: Icons.local_offer_outlined)
        else
          for (final offer in sorted) ...[
            if (offer.id == highlightOfferId) ...[
              HelperText(
                s.selectedOffer,
                icon: Icons.check_circle_outline_rounded,
                color: context.appColors.success,
              ),
              SizedBox(height: AppSpacing.xs),
            ],
            OfferCard(
              key: offer.id == highlightOfferId ? highlightKey : null,
              offer: offer,
              showPlace: false,
              highlighted: offer.id == highlightOfferId,
              imageHeight: 140.h,
            ),
            SizedBox(height: AppSpacing.sm),
          ],
      ],
    );
  }
}
