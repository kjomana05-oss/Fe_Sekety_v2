import 'package:fe_sekty/data/models/rider_model.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/widgets/initials_avatar.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/widgets/tag_badge.dart';
import 'package:fe_sekty/utils/helpers/date_time_formatter.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// صف راكب واحد في "On this ride": الأفاتار، الاسم، مكان وميعاد الركوب، والشارة.
class CoRiderTile extends StatelessWidget {
  final RiderModel rider;

  const CoRiderTile({super.key, required this.rider});

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    double size(double base) =>
        AppSizes.scaled(screenWidth, base, min: 0.88, max: 1.1);

    final bool isYou = rider.isCurrentUser; // المستخدم الحالي بيتعرض بشكل مختلف

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.spaceM),
      child: Row(
        children: [
          InitialsAvatar(
            initials: rider.initials,
            diameter: size(38),
            tone: isYou ? AvatarTone.you : AvatarTone.rider,
          ),
          const SizedBox(width: AppSizes.spaceM),

          // الاسم وتحته "Makram Ebeid · 8:00 AM"
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rider.displayName, // "You" أو اسم الراكب
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyles.label.copyWith(fontSize: size(13.5)),
                ),
                const SizedBox(height: 2),
                Text(
                  '${rider.pickupPoint} · '
                  '${DateTimeFormatter.timeOf(rider.pickupTime)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyles.caption.copyWith(fontSize: size(11)),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.spaceS),

          // شارة "You" غامقة للمستخدم، و "Rider" فاتحة لباقي الركاب
          isYou
              ? TagBadge(
                  text: 'You',
                  background: AppColors.blackColor,
                  foreground: AppColors.whiteColor,
                  fontSize: size(10),
                )
              : TagBadge(
                  text: 'Rider',
                  background: AppColors.beigeTapsColor.withValues(alpha: 0.6),
                  foreground: AppColors.grayColor,
                  fontSize: size(10),
                ),
        ],
      ),
    );
  }
}
