import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// "Comment (optional)" وتحته مربع كتابة بيج بحواف مدورة.
class RatingCommentField extends StatelessWidget {
  final TextEditingController controller;
  final String hint; // مثل "Anything to add about Omar?"
  final ValueChanged<String>? onChanged;
  final bool enabled;

  const RatingCommentField({
    super.key,
    required this.controller,
    required this.hint,
    this.onChanged,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final OutlineInputBorder border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusS + 2),
      borderSide: BorderSide(
        color: AppColors.beigeTapsColor.withValues(alpha: 0.9),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Comment (optional)', style: AppStyles.label.copyWith(fontSize: 11.5)),
        const SizedBox(height: AppSizes.spaceXS + 2),
        TextField(
          controller: controller,
          onChanged: onChanged,
          enabled: enabled,
          minLines: 2,
          maxLines: 4,
          maxLength: 300, // حد معقول للتعليق
          textCapitalization: TextCapitalization.sentences,
          style: AppStyles.body.copyWith(color: AppColors.blackColor),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppStyles.body,
            counterText: '', // من غير عدّاد الحروف تحت
            filled: true,
            fillColor: AppColors.beigeBackGroundColor,
            isDense: true,
            contentPadding: const EdgeInsets.all(AppSizes.spaceM),
            border: border,
            enabledBorder: border,
            disabledBorder: border,
            focusedBorder: border.copyWith(
              borderSide: const BorderSide(color: AppColors.darkGreenColor),
            ),
          ),
        ),
      ],
    );
  }
}
