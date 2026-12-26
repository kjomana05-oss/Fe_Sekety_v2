import 'package:fe_sekty/data/models/rating_model.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:flutter/material.dart';

/// 5 مربعات نجوم بعرض الكارت (زي التصميم): المختار أخضر فاتح بنجمة مليانة،
/// والباقي بيج بنجمة فاضية. لو [onChanged] = null الصف بيبقى للعرض بس.
class StarRatingBar extends StatelessWidget {
  final int value; // عدد النجوم المختارة (0–5)
  final ValueChanged<int>? onChanged;
  final double height;

  const StarRatingBar({
    super.key,
    required this.value,
    this.onChanged,
    this.height = 44,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (int star = 1; star <= RatingModel.maxStars; star++) ...[
          if (star > 1) const SizedBox(width: AppSizes.spaceS - 2),
          Expanded(child: _StarBox(star: star, value: value, height: height, onChanged: onChanged)),
        ],
      ],
    );
  }
}

class _StarBox extends StatelessWidget {
  final int star; // رقم النجمة دي (1–5)
  final int value;
  final double height;
  final ValueChanged<int>? onChanged;

  const _StarBox({
    required this.star,
    required this.value,
    required this.height,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final bool selected = star <= value;
    final BorderRadius radius = BorderRadius.circular(AppSizes.radiusS);

    return Semantics(
      button: onChanged != null,
      selected: selected,
      label: '$star star${star == 1 ? '' : 's'}',
      child: Material(
        color: selected
            ? AppColors.lightGreenColor
            : AppColors.beigeTapsColor.withValues(alpha: 0.55),
        borderRadius: radius,
        child: InkWell(
          // الضغط على نجمة بيختار لحد هنا (والضغط على نفس العدد تاني بيلغيه)
          onTap: onChanged == null
              ? null
              : () => onChanged!(star == value ? 0 : star),
          borderRadius: radius,
          child: SizedBox(
            height: height,
            child: Icon(
              selected ? Icons.star_rounded : Icons.star_outline_rounded,
              size: height * 0.5,
              color: selected ? AppColors.darkGreenColor : AppColors.grayColor,
            ),
          ),
        ),
      ),
    );
  }
}
