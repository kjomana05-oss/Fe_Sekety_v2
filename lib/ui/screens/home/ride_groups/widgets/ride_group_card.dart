import 'package:fe_sekty/data/models/rating_model.dart';
import 'package:fe_sekty/data/models/ride_group_model.dart';
import 'package:fe_sekty/ui/screens/home/ratings/widgets/rate_trip_prompt.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/widgets/rider_avatar_stack.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/widgets/tag_badge.dart';
import 'package:fe_sekty/utils/helpers/date_time_formatter.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// كارت رحلة مجموعة واحدة في N09 · Ride groups.
/// كل البيانات جاية من [group] (يعني من الـ API)، والكارت نفسه مفيهوش بيانات ثابتة.
/// الكارت نفسه مش قابل للضغط: "Details" بس هو اللي بيفتح التفاصيل،
/// وشريط التقييم (لو موجود) ليه زرار لوحده.
class RideGroupCard extends StatelessWidget {
  final RideGroupModel group;
  final VoidCallback onTap; // الضغط على Details بس (بيفتح Group details)

  // للرحلة اللي خلصت: فتح "Rate your trip"، والتقييم اللي اتبعت (لو موجود)
  final VoidCallback? onRateTrip;
  final RatingModel? submittedRating;

  const RideGroupCard({
    super.key,
    required this.group,
    required this.onTap,
    this.onRateTrip,
    this.submittedRating,
  });

  // نفس شكل الكروت في باقي التطبيق
  static const double _radius = AppSizes.radiusM + 2;

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    // الخطوط والأحجام بتكبر وتصغر مع عرض الشاشة (بحدود)
    double size(double base) =>
        AppSizes.scaled(screenWidth, base, min: 0.88, max: 1.1);

    // Container عادي من غير InkWell: الضغط على الكارت مش بيعمل حاجة
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.spaceM + 2,
        AppSizes.spaceM + 2,
        AppSizes.spaceM + 2,
        AppSizes.spaceXS,
      ),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(_radius),
        border: Border.all(
          color: AppColors.beigeTapsColor.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. الميعاد والمسار على الشمال، وشارة الحالة على اليمين
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Expanded عشان النص الطويل يتقص بدل ما يزق الشارة برّه الكارت
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateTimeFormatter.dayAndTime(group.pickupTime),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyles.cardTitle.copyWith(fontSize: size(15)),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      group.routeText, // "Nasr City → Cairo Univ."
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyles.cardSubtitle.copyWith(
                        fontSize: size(11.5),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSizes.spaceS),
              TagBadge(
                text: group.status.label, // "Upcoming"
                fontSize: size(10.5),
              ),
            ],
          ),

          const SizedBox(height: AppSizes.spaceM),

          // 2. أفاتارات السائق والركاب + الملخص "Karim S. + 3 riders"
          Row(
            children: [
              RiderAvatarStack(group: group, diameter: size(28)),
              const SizedBox(width: AppSizes.spaceS),
              Expanded(
                child: Text(
                  group.membersSummary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyles.cardSubtitle.copyWith(
                    color: AppColors.blackColor,
                    fontSize: size(12),
                  ),
                ),
              ),
            ],
          ),

          // 2ب. الرحلة خلصت ← شريط "Rate your trip" (أو "You rated this trip")
          if (group.isCompleted && onRateTrip != null) ...[
            const SizedBox(height: AppSizes.spaceM),
            RateTripPrompt(
              submittedRating: submittedRating,
              onRate: onRateTrip!,
            ),
          ],

          const SizedBox(height: AppSizes.spaceS + 2),
          Divider(
            height: 1,
            color: AppColors.beigeTapsColor.withValues(alpha: 0.7),
          ),

          // 3. مكان الركوب + زرار Details
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: size(16),
                color: AppColors.darkGreenColor,
              ),
              const SizedBox(width: AppSizes.spaceXS),
              Expanded(
                child: Text(
                  'Pickup at ${group.pickupPoint}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyles.cardSubtitle.copyWith(
                    color: AppColors.blackColor,
                    fontSize: size(12),
                  ),
                ),
              ),
              // Details: الحاجة الوحيدة في الكارت اللي بتفتح التفاصيل،
              // بـ padding وحد أدنى 48 طول عشان مساحة الضغط تبقى مريحة
              Material(
                color: AppColors.transparentColor,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(AppSizes.radiusS),
                  child: Container(
                    constraints: const BoxConstraints(
                      minHeight: 48,
                      minWidth: 64,
                    ),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.spaceM,
                      vertical: AppSizes.spaceS,
                    ),
                    child: Text(
                      'Details',
                      style: AppStyles.label.copyWith(
                        color: AppColors.darkGreenColor,
                        fontSize: size(12.5),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
