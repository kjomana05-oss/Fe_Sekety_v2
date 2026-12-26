import 'package:fe_sekty/data/models/driver_ride_group_model.dart';
import 'package:fe_sekty/ui/screens/home/drivier/ride_groups/widgets/initials_avatar_row.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/widgets/tag_badge.dart';
import 'package:fe_sekty/utils/helpers/date_time_formatter.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// كارت رحلة واحدة للسواق في N06c · Ride groups (Driver).
/// كل البيانات جاية من [group] (يعني من الـ API).
class DriverRideGroupCard extends StatelessWidget {
  final DriverRideGroupModel group;
  final VoidCallback onTap; // الضغط على Open group / Details بس
  // زرار ⇄ جنب المسار: بيفتح شيت رحلة الرجوع (null = الزرار مش ظاهر)
  final VoidCallback? onSwap;

  const DriverRideGroupCard({
    super.key,
    required this.group,
    required this.onTap,
    this.onSwap,
  });

  // نفس شكل الكروت في باقي التطبيق
  static const double _radius = AppSizes.radiusM + 2;

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    // الخطوط والأحجام بتكبر وتصغر مع عرض الشاشة (بحدود)
    double size(double base) =>
        AppSizes.scaled(screenWidth, base, min: 0.88, max: 1.1);

    final bool isToday = group.isToday;

    // الكارت نفسه مش قابل للضغط: "Open group" / "Details" بس هو اللي بيفتح التفاصيل،
    // و⇄ ليه ضغطة لوحده (شيت رحلة الرجوع)، فمفيش ضغطة غلط بتفتح حاجة تانية
    return Material(
      color: AppColors.whiteColor,
      borderRadius: BorderRadius.circular(_radius),
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.spaceM + 2,
          AppSizes.spaceM + 2,
          AppSizes.spaceM + 2,
          AppSizes.spaceXS,
        ),
        decoration: BoxDecoration(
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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateTimeFormatter.dayAndTime(group.departureTime),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyles.cardTitle.copyWith(fontSize: size(15)),
                      ),
                      const SizedBox(height: 3),
                      // المسار و⇄ على نفس السطر
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              group.routeText, // "Nasr City → Cairo Univ."
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppStyles.cardSubtitle.copyWith(
                                fontSize: size(11.5),
                              ),
                            ),
                          ),
                          if (onSwap != null) ...[
                            const SizedBox(width: AppSizes.spaceXS),
                            _SwapButton(onPressed: onSwap!, size: size(26)),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSizes.spaceS),
                // "Today" غامقة، و "Upcoming" (وباقي الحالات) فاتحة
                TagBadge(
                  text: group.status.label,
                  background: isToday
                      ? AppColors.darkGreenColor
                      : AppColors.lightGreenColor,
                  foreground: isToday
                      ? AppColors.whiteColor
                      : AppColors.darkGreenColor,
                  fontSize: size(10.5),
                ),
              ],
            ),

            const SizedBox(height: AppSizes.spaceM),

            // 2. أفاتارات الطلاب + "3 riders booked · 3/3 seats"
            Row(
              children: [
                InitialsAvatarRow(
                  initials: [for (final r in group.riders) r.initials],
                  diameter: size(28),
                ),
                if (group.riders.isNotEmpty)
                  const SizedBox(width: AppSizes.spaceS),
                Expanded(
                  child: Text(
                    group.bookingSummary,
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

            const SizedBox(height: AppSizes.spaceS + 2),
            Divider(
              height: 1,
              color: AppColors.beigeTapsColor.withValues(alpha: 0.7),
            ),

            // 3. نقطة التجمع + زرار Open group / Details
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
                // الطريق الوحيد لفتح تفاصيل الرحلة من الكارت
                TextButton(
                  onPressed: onTap,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.darkGreenColor,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.spaceS,
                    ),
                    minimumSize: const Size(48, 40), // مساحة ضغط مريحة
                  ),
                  child: Text(
                    isToday ? 'Open group' : 'Details',
                    style: AppStyles.label.copyWith(
                      color: AppColors.darkGreenColor,
                      fontSize: size(12.5),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// ⇄ صغير بألوان التطبيق؛ مساحة الضغط أكبر من الرسمة عشان يبقى سهل.
/// الضغط بيفتح شيت الإعداد بس، ومبيغيّرش الرحلة ولا يبعت حاجة لوحده.
class _SwapButton extends StatelessWidget {
  final VoidCallback onPressed;
  final double size;

  const _SwapButton({required this.onPressed, required this.size});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Plan return trip',
      child: InkResponse(
        key: const ValueKey('return_swap_button'),
        onTap: onPressed,
        radius: 22,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Container(
            width: size,
            height: size * 0.8,
            decoration: BoxDecoration(
              color: AppColors.lightGreenColor,
              borderRadius: BorderRadius.circular(size),
            ),
            child: Icon(
              Icons.swap_horiz_rounded,
              size: size * 0.62,
              color: AppColors.darkGreenColor,
              semanticLabel: 'Plan return trip',
            ),
          ),
        ),
      ),
    );
  }
}
