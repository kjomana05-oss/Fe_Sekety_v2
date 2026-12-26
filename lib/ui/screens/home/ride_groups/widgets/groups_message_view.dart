import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// رسالة في نص الشاشة بأيقونة وعنوان ووصف، وزرار اختياري.
/// بتستخدم لحالة "مفيش رحلات" ولحالة الخطأ في Ride groups.
class GroupsMessageView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel; // نص الزرار (null = من غير زرار)
  final VoidCallback? onAction;

  const GroupsMessageView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    // LayoutBuilder + SingleChildScrollView: الرسالة في النص، ولو الشاشة قصيرة
    // (أو الخط كبير) بتتسكرول بدل overflow، وكمان بتسمح بـ pull-to-refresh
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.spaceXL),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // دايرة الأيقونة
                  Container(
                    width: 64,
                    height: 64,
                    decoration: const BoxDecoration(
                      color: AppColors.lightGreenColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: AppColors.darkGreenColor, size: 30),
                  ),
                  const SizedBox(height: AppSizes.spaceL),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: AppStyles.cardTitle,
                  ),
                  const SizedBox(height: AppSizes.spaceXS),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: AppStyles.cardSubtitle,
                  ),
                  if (actionLabel != null) ...[
                    const SizedBox(height: AppSizes.spaceL),
                    OutlinedButton(
                      onPressed: onAction,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.darkGreenColor,
                        side: const BorderSide(color: AppColors.darkGreenColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppSizes.radiusS),
                        ),
                      ),
                      child: Text(actionLabel!, style: AppStyles.button),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
