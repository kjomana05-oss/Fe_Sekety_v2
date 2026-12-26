import 'package:fe_sekty/data/models/driver_model.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/widgets/initials_avatar.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// الكارت الأخضر "YOUR DRIVER": الأفاتار والاسم والعربية ورقم التليفون.
/// رقم التليفون نص بس (من غير زرار اتصال) حسب تعديل التصميم.
class DriverInfoCard extends StatelessWidget {
  final DriverModel driver;

  const DriverInfoCard({super.key, required this.driver});

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    double size(double base) =>
        AppSizes.scaled(screenWidth, base, min: 0.88, max: 1.1);

    // لون النصوص الثانوية فوق الأخضر (أبيض شفاف شوية)
    final Color mutedOnGreen = AppColors.whiteColor.withValues(alpha: 0.75);

    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceL),
      decoration: BoxDecoration(
        color: AppColors.darkGreenColor,
        borderRadius: BorderRadius.circular(AppSizes.radiusL),
      ),
      child: Row(
        children: [
          InitialsAvatar(
            initials: driver.initials,
            diameter: size(46),
            tone: AvatarTone.onDark, // دايرة فاتحة فوق الخلفية الخضرا
          ),
          const SizedBox(width: AppSizes.spaceM),

          // Expanded: النصوص تاخد باقي العرض وتتقص لو طويلة
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'YOUR DRIVER',
                  style: AppStyles.caption.copyWith(
                    color: mutedOnGreen,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8, // مسافة بين الحروف زي التصميم
                    fontSize: size(10),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  driver.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyles.cardTitle.copyWith(
                    color: AppColors.whiteColor,
                    fontSize: size(16),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  driver.carDescription, // "Kia Cerato · White · ABC 482"
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyles.cardSubtitle.copyWith(
                    color: mutedOnGreen,
                    fontSize: size(11.5),
                  ),
                ),
                const SizedBox(height: AppSizes.spaceXS),

                // رقم التليفون كنص عادي (أيقونة صغيرة للتوضيح، مش زرار)
                Row(
                  children: [
                    Icon(
                      Icons.phone_outlined,
                      size: size(13),
                      color: AppColors.whiteColor,
                    ),
                    const SizedBox(width: AppSizes.spaceXS),
                    Flexible(
                      child: Text(
                        driver.phoneNumber,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyles.label.copyWith(
                          color: AppColors.whiteColor,
                          fontSize: size(12.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
