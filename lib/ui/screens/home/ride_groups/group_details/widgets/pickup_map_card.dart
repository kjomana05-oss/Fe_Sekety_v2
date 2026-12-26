import 'package:fe_sekty/utils/resources/app_assets.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// كارت الخريطة أعلى Group details: صورة خريطة + شارة "3 min walk" + عنوان
/// مكان الركوب وزرار Directions.
///
/// دلوقتي الخريطة صورة ثابتة (نفس صورة Home).
// TODO(backend): استبدال _MapImage بخريطة حقيقية بتتبع مكان السائق لايف
// (موقع السائق من الـ backend عن طريق WebSocket أو polling) ودبوس مكان الركوب.
class PickupMapCard extends StatelessWidget {
  final String address; // مثل "Makram Ebeid St., Building 12"
  final String note; // مثل "In front of the main entrance"
  final int? walkMinutes; // null = الشارة مش بتظهر
  final VoidCallback onDirections; // الشاشة بتقرر تعمل إيه (فتح خرائط لاحقًا)

  const PickupMapCard({
    super.key,
    required this.address,
    required this.note,
    required this.walkMinutes,
    required this.onDirections,
  });

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    double size(double base) =>
        AppSizes.scaled(screenWidth, base, min: 0.88, max: 1.1);

    return LayoutBuilder(
      builder: (context, constraints) {
        // ارتفاع الجزء الظاهر من الخريطة بيتناسب مع عرض الكارت (بحدود)
        final double mapHeight = (constraints.maxWidth * 0.36).clamp(
          110.0,
          180.0,
        );

        return ClipRRect(
          borderRadius: BorderRadius.circular(AppSizes.radiusL),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.beigeTapsColor,
              border: Border.all(color: AppColors.beigeTapsColor),
              borderRadius: BorderRadius.circular(AppSizes.radiusL),
            ),
            child: Stack(
              children: [
                // الخريطة ورا كل حاجة وبتملأ الكارت كله
                const Positioned.fill(child: _MapImage()),

                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // المساحة دي بتسيب الخريطة ظاهرة، والشارة في الركن فوق
                      SizedBox(
                        height: mapHeight,
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: walkMinutes == null
                              ? const SizedBox.shrink()
                              : _WalkBadge(
                                  text: '$walkMinutes min walk',
                                  fontSize: size(11),
                                ),
                        ),
                      ),

                      // شريط العنوان وزرار Directions تحت الخريطة
                      _AddressBar(
                        address: address,
                        note: note,
                        onDirections: onDirections,
                        size: size,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// شارة خضرا صغيرة فوق الخريطة، مثل "3 min walk".
class _WalkBadge extends StatelessWidget {
  final String text;
  final double fontSize;

  const _WalkBadge({required this.text, required this.fontSize});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.darkGreenColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: AppStyles.caption.copyWith(
          color: AppColors.whiteColor,
          fontWeight: FontWeight.w700,
          fontSize: fontSize,
        ),
      ),
    );
  }
}

/// الشريط الأبيض: العنوان والوصف على الشمال، وزرار Directions على اليمين.
class _AddressBar extends StatelessWidget {
  final String address;
  final String note;
  final VoidCallback onDirections;
  final double Function(double) size;

  const _AddressBar({
    required this.address,
    required this.note,
    required this.onDirections,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.spaceM,
        AppSizes.spaceS + 2,
        AppSizes.spaceS + 2,
        AppSizes.spaceS + 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(AppSizes.radiusM),
      ),
      child: Row(
        children: [
          // Expanded: العنوان الطويل ينزل سطرين بدل ما يزق الزرار برّه
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  address,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyles.label.copyWith(fontSize: size(13)),
                ),
                if (note.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyles.caption.copyWith(fontSize: size(11)),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSizes.spaceS),
          FilledButton.icon(
            onPressed: onDirections,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.darkGreenColor,
              foregroundColor: AppColors.whiteColor,
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.spaceM),
              minimumSize: const Size(0, 40),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSizes.radiusS),
              ),
            ),
            icon: Icon(Icons.near_me_outlined, size: size(16)),
            label: Text(
              'Directions',
              style: AppStyles.button.copyWith(fontSize: size(12.5)),
            ),
          ),
        ],
      ),
    );
  }
}

/// صورة الخريطة المؤقتة (لحد ما تتضاف خريطة حقيقية).
class _MapImage extends StatelessWidget {
  const _MapImage();

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      AppAssets.location_home,
      fit: BoxFit.cover, // تملأ الكارت من غير تشويه
      alignment: Alignment.topCenter, // الدبوس قريب من فوق الصورة
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
  }
}
