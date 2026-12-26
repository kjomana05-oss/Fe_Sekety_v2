import 'package:fe_sekty/ui/reusable_widget/app_back_button.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// هيدر شاشات التقييم: زرار رجوع + عنوان كبير مائل ("Rate your trip").
class RatingScreenHeader extends StatelessWidget {
  final String title;
  final VoidCallback onBack;

  const RatingScreenHeader({super.key, required this.title, required this.onBack});

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    return Row(
      children: [
        AppBackButton(onTap: onBack),
        const SizedBox(width: AppSizes.spaceM),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppStyles.headline.copyWith(
              fontSize: AppSizes.scaled(screenWidth, 22, min: 0.85, max: 1.1),
            ),
          ),
        ),
      ],
    );
  }
}
