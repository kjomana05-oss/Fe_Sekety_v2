import 'package:fe_sekty/ui/reusable_widget/loading_button.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// زرار أخضر غامق بعرض الشاشة تحت شاشات التقييم.
/// [onPressed] = null ← بيتقفل (بيج)، و [isLoading] ← بيتحول لـ LoadingButton.
class RatingPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final String loadingLabel;

  const RatingPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.loadingLabel = 'Submitting…',
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) return LoadingButton(label: loadingLabel);
    final bool enabled = onPressed != null;
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.darkGreenColor,
          foregroundColor: AppColors.whiteColor,
          disabledBackgroundColor: AppColors.beigeTapsColor,
          disabledForegroundColor: AppColors.grayColor,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppStyles.label.copyWith(
            color: enabled ? AppColors.whiteColor : AppColors.grayColor,
            fontWeight: FontWeight.w700,
            fontSize: 14.5,
          ),
        ),
      ),
    );
  }
}
