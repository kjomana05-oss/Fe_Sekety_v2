import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// ألوان الأفاتار حسب صاحبه (زي التصميم).
enum AvatarTone {
  driver(AppColors.darkGreenColor, AppColors.whiteColor), // السائق: أخضر غامق
  you(AppColors.blackColor, AppColors.whiteColor), // المستخدم الحالي: أغمق لون
  rider(Color(0xFFE8E4DA), AppColors.darkGreenColor), // باقي الركاب: بيج فاتح
  onDark(AppColors.beigeBackGroundColor, AppColors.darkGreenColor); // فوق خلفية خضرا

  final Color background;
  final Color foreground;

  const AvatarTone(this.background, this.foreground);
}

/// دائرة فيها الأحرف الأولى من الاسم، مثل "KS".
class InitialsAvatar extends StatelessWidget {
  final String initials;
  final double diameter;
  final AvatarTone tone;

  // حلقة اختيارية حوالين الدائرة (بتفصل الأفاتارات المتداخلة عن بعض)
  final Color? ringColor;

  const InitialsAvatar({
    super.key,
    required this.initials,
    required this.diameter,
    this.tone = AvatarTone.rider,
    this.ringColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: diameter,
      height: diameter,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tone.background,
        shape: BoxShape.circle,
        border: ringColor == null
            ? null
            : Border.all(color: ringColor!, width: diameter * 0.06),
      ),
      // FittedBox بيصغّر الأحرف لو الدائرة صغيرة بدل ما تخرج برّه
      child: Padding(
        // الأحرف في نص الدايرة بس (عشان الدايرة اللي جنبها متغطيهاش)
        padding: EdgeInsets.all(diameter * 0.22),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            initials,
            maxLines: 1,
            style: AppStyles.label.copyWith(
              color: tone.foreground,
              fontWeight: FontWeight.w800,
              fontSize: diameter * 0.34, // حجم الأحرف بيتناسب مع حجم الدائرة
            ),
          ),
        ),
      ),
    );
  }
}
