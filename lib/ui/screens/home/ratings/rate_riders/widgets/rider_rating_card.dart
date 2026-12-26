import 'package:fe_sekty/data/models/booked_rider_model.dart';
import 'package:fe_sekty/data/models/rating_model.dart';
import 'package:fe_sekty/ui/screens/home/ratings/widgets/rating_comment_field.dart';
import 'package:fe_sekty/ui/screens/home/ratings/widgets/star_rating_bar.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/widgets/initials_avatar.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/widgets/tag_badge.dart';
import 'package:fe_sekty/utils/helpers/date_time_formatter.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// كارت تقييم طالب واحد في N04b: الأفاتار والاسم ومكان الركوب، شارة الحالة،
/// النجوم، والتعليق. لو [isSubmitted] الكارت بيتقفل (منع التقييم المكرر).
class RiderRatingCard extends StatelessWidget {
  final BookedRiderModel rider;
  final RatingModel draft; // المسودة الحالية (نجوم + تعليق)
  final bool isSubmitted; // التقييم اتبعت خلاص
  final bool enabled; // false أثناء الإرسال
  final TextEditingController commentController;
  final ValueChanged<int> onStarsChanged;
  final ValueChanged<String> onCommentChanged;

  const RiderRatingCard({
    super.key,
    required this.rider,
    required this.draft,
    required this.isSubmitted,
    required this.commentController,
    required this.onStarsChanged,
    required this.onCommentChanged,
    this.enabled = true,
  });

  // الاسم الأول للتلميح: "Anything to add about Omar?"
  String get _firstName => rider.name.split(' ').first;

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    double size(double base) =>
        AppSizes.scaled(screenWidth, base, min: 0.88, max: 1.1);

    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceM + 2),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(AppSizes.radiusM + 2),
        border: Border.all(color: AppColors.beigeTapsColor.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. الطالب + شارة الحالة على اليمين
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InitialsAvatar(initials: rider.initials, diameter: size(38)),
              const SizedBox(width: AppSizes.spaceM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rider.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyles.cardTitle.copyWith(fontSize: size(14.5)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      rider.pickupPoint.isEmpty
                          ? 'Pickup ${DateTimeFormatter.timeOf(rider.pickupTime)}'
                          : 'Picked up at ${rider.pickupPoint}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyles.caption.copyWith(fontSize: size(11.5)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSizes.spaceS),
              _statusBadge(size(10)),
            ],
          ),
          const SizedBox(height: AppSizes.spaceM),

          if (isSubmitted)
            // 2أ. اتقيّم خلاص: سطر تأكيد بدل النجوم والتعليق
            Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: size(16),
                  color: AppColors.darkGreenColor,
                ),
                const SizedBox(width: AppSizes.spaceXS + 2),
                Expanded(
                  child: Text(
                    'Rating submitted',
                    style: AppStyles.caption.copyWith(
                      color: AppColors.darkGreenColor,
                      fontWeight: FontWeight.w600,
                      fontSize: size(11.5),
                    ),
                  ),
                ),
              ],
            )
          else ...[
            // 2ب. النجوم + التعليق
            StarRatingBar(
              value: draft.stars,
              height: size(40),
              onChanged: enabled ? onStarsChanged : null,
            ),
            const SizedBox(height: AppSizes.spaceM),
            RatingCommentField(
              controller: commentController,
              hint: 'Anything to add about $_firstName?',
              onChanged: onCommentChanged,
              enabled: enabled,
            ),
          ],
        ],
      ),
    );
  }

  // "Rated" (اتبعت) / "Great" (مسودة) / "Not rated"
  Widget _statusBadge(double fontSize) {
    if (isSubmitted) {
      return TagBadge(text: 'Rated', fontSize: fontSize);
    }
    if (draft.hasStars) {
      return TagBadge(
        text: draft.label,
        background: AppColors.darkGreenColor,
        foreground: AppColors.whiteColor,
        fontSize: fontSize,
      );
    }
    return TagBadge(
      text: 'Not rated',
      background: AppColors.beigeTapsColor.withValues(alpha: 0.6),
      foreground: AppColors.grayColor,
      fontSize: fontSize,
    );
  }
}
