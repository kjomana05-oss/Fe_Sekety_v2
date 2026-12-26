import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// كارت صغير بعنوان وقيمة، مثل "Pickup time / 7:45 AM" و "Your pickup / Makram Ebeid".
class TripInfoTile extends StatelessWidget {
  final String label;
  final String value;

  const TripInfoTile({super.key, required this.label, required this.value});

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
        border: Border.all(
          color: AppColors.beigeTapsColor.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppStyles.caption.copyWith(fontSize: size(11)),
          ),
          const SizedBox(height: AppSizes.spaceXS),
          Text(
            value,
            maxLines: 2, // اسم المكان الطويل ينزل سطرين
            overflow: TextOverflow.ellipsis,
            style: AppStyles.cardTitle.copyWith(fontSize: size(15)),
          ),
        ],
      ),
    );
  }
}
