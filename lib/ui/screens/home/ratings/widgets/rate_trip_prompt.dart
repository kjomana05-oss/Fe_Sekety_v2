import 'package:fe_sekty/data/models/rating_model.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// شريط صغير على رحلة خلصت (كارت N09 و N10):
/// - لسه متقيّمتش: "Completed · Rate your trip" + زرار "Rate".
/// - اتقيّمت: علامة صح + "You rated this trip · Great" (من غير زرار، منع التكرار).
class RateTripPrompt extends StatelessWidget {
  final RatingModel? submittedRating; // null = لسه متقيّمتش
  final VoidCallback onRate;

  const RateTripPrompt({
    super.key,
    required this.submittedRating,
    required this.onRate,
  });

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    double size(double base) =>
        AppSizes.scaled(screenWidth, base, min: 0.88, max: 1.1);
    final RatingModel? rating = submittedRating;
    final bool rated = rating != null;

    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSizes.spaceM,
        AppSizes.spaceXS,
        rated ? AppSizes.spaceM : AppSizes.spaceXS,
        AppSizes.spaceXS,
      ),
      constraints: const BoxConstraints(minHeight: 44),
      decoration: BoxDecoration(
        color: rated
            ? AppColors.beigeBackGroundColor
            : AppColors.lightGreenColor,
        borderRadius: BorderRadius.circular(AppSizes.radiusS + 2),
      ),
      child: Row(
        children: [
          Icon(
            rated ? Icons.check_circle_rounded : Icons.star_rounded,
            size: size(18),
            color: AppColors.darkGreenColor,
          ),
          const SizedBox(width: AppSizes.spaceS),
          Expanded(
            child: Text(
              rated
                  ? 'You rated this trip · ${rating.label}'
                  : 'Completed · Rate your trip',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppStyles.label.copyWith(
                color: AppColors.darkGreenColor,
                fontSize: size(12),
              ),
            ),
          ),
          if (!rated)
            TextButton(
              onPressed: onRate,
              style: TextButton.styleFrom(
                backgroundColor: AppColors.darkGreenColor,
                foregroundColor: AppColors.whiteColor,
                minimumSize: const Size(64, 36),
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.spaceM),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusS),
                ),
              ),
              child: Text(
                'Rate',
                style: AppStyles.label.copyWith(
                  color: AppColors.whiteColor,
                  fontSize: size(12),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
