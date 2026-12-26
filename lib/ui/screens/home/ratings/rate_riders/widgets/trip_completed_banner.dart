import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// الشريط الأخضر الفاتح فوق N04b: علامة صح + "Trip completed" + تفاصيل الرحلة،
/// وعلى اليمين عدد اللي اتقيّموا ("1 of 3 rated").
class TripCompletedBanner extends StatelessWidget {
  final String subtitle; // مثل "Sun · Makram Ebeid → Cairo Univ. · 8:00 AM"
  final int ratedCount;
  final int totalCount;

  const TripCompletedBanner({
    super.key,
    required this.subtitle,
    required this.ratedCount,
    required this.totalCount,
  });

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    double size(double base) =>
        AppSizes.scaled(screenWidth, base, min: 0.88, max: 1.1);

    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceM),
      decoration: BoxDecoration(
        color: AppColors.lightGreenColor,
        borderRadius: BorderRadius.circular(AppSizes.radiusM + 2),
      ),
      child: Row(
        children: [
          // مربع أخضر غامق فيه علامة صح
          Container(
            width: size(36),
            height: size(36),
            decoration: BoxDecoration(
              color: AppColors.darkGreenColor,
              borderRadius: BorderRadius.circular(AppSizes.radiusS),
            ),
            child: Icon(
              Icons.check_rounded,
              color: AppColors.whiteColor,
              size: size(20),
            ),
          ),
          const SizedBox(width: AppSizes.spaceM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Trip completed',
                  style: AppStyles.label.copyWith(
                    color: AppColors.darkGreenColor,
                    fontSize: size(13),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyles.caption.copyWith(
                    color: AppColors.darkGreenColor,
                    fontSize: size(11),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.spaceS),
          Text(
            '$ratedCount of $totalCount rated',
            style: AppStyles.label.copyWith(
              color: AppColors.darkGreenColor,
              fontSize: size(11.5),
            ),
          ),
        ],
      ),
    );
  }
}
