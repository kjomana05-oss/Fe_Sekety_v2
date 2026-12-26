import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// شارة صغيرة مدورة بنص قصير، مثل "Upcoming" و "You" و "Rider".
class TagBadge extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;
  final double fontSize;

  const TagBadge({
    super.key,
    required this.text,
    this.background = AppColors.lightGreenColor,
    this.foreground = AppColors.darkGreenColor,
    this.fontSize = 10.5,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20), // شكل كبسولة
      ),
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        style: AppStyles.caption.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
          fontSize: fontSize,
        ),
      ),
    );
  }
}
