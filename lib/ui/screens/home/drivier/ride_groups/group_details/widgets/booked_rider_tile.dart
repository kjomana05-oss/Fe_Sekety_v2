import 'package:fe_sekty/data/models/booked_rider_model.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/widgets/initials_avatar.dart';
import 'package:fe_sekty/utils/helpers/date_time_formatter.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// صف طالب واحد في "Riders" (N06d): الأفاتار، الاسم، ميعاد الركوب، ورقم التليفون.
/// الضغط على الصف بيعلّم الطالب إنه ركب (أو يلغي العلامة)،
/// والضغط على الرقم بينسخه بس (من غير ما يغيّر حالة الركوب).
class BookedRiderTile extends StatelessWidget {
  final BookedRiderModel rider;
  final bool isOnBoard; // الحالة الحالية (الشاشة هي اللي ماسكاها)
  final VoidCallback? onToggleOnBoard; // null = التعليم مقفول (قبل/بعد الرحلة)
  final VoidCallback onCopyPhone;

  const BookedRiderTile({
    super.key,
    required this.rider,
    required this.isOnBoard,
    required this.onToggleOnBoard,
    required this.onCopyPhone,
  });

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    double size(double base) =>
        AppSizes.scaled(screenWidth, base, min: 0.88, max: 1.1);
    final double avatarSize = size(38);
    final String pickupTime = DateTimeFormatter.timeOf(rider.pickupTime);

    return Semantics(
      button: onToggleOnBoard != null,
      toggled: isOnBoard, // قارئ الشاشة يقول ركب ولا لأ
      label: '${rider.name}, ${isOnBoard ? 'on board' : 'not on board'}',
      child: InkWell(
        onTap: onToggleOnBoard,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.spaceM + 2,
            vertical: AppSizes.spaceM,
          ),
          child: Row(
            children: [
              // الأفاتار: بيج عادي، ولما يركب بيبقى أخضر بعلامة صح
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: isOnBoard
                    ? Container(
                        key: const ValueKey('on_board'),
                        width: avatarSize,
                        height: avatarSize,
                        decoration: const BoxDecoration(
                          color: AppColors.darkGreenColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          color: AppColors.whiteColor,
                          size: avatarSize * 0.55,
                        ),
                      )
                    : InitialsAvatar(
                        key: const ValueKey('waiting'),
                        initials: rider.initials,
                        diameter: avatarSize,
                      ),
              ),
              const SizedBox(width: AppSizes.spaceM),

              // الاسم وتحته "Pickup 8:00 AM" (أو "On board" بالأخضر)
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rider.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyles.label.copyWith(fontSize: size(13.5)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isOnBoard
                          ? 'On board · $pickupTime'
                          : 'Pickup $pickupTime',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyles.caption.copyWith(
                        fontSize: size(11),
                        color: isOnBoard ? AppColors.darkGreenColor : null,
                        fontWeight: isOnBoard ? FontWeight.w700 : null,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSizes.spaceS),

              // رقم التليفون كنص (مكان زرار الاتصال)؛ الضغط عليه بينسخه
              if (rider.phoneNumber.isNotEmpty)
                Flexible(
                  flex: 2,
                  child: _PhoneNumberText(
                    phone: rider.formattedPhone,
                    fontSize: size(12),
                    iconSize: size(14),
                    onTap: onCopyPhone,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// الرقم بخط واضح وأيقونة صغيرة. FittedBox بيصغّره بدل ما يعمل overflow
/// على الشاشات الضيقة أو مع الخط الكبير.
class _PhoneNumberText extends StatelessWidget {
  final String phone;
  final double fontSize;
  final double iconSize;
  final VoidCallback onTap;

  const _PhoneNumberText({
    required this.phone,
    required this.fontSize,
    required this.iconSize,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Copy phone number $phone',
      excludeSemantics: true,
      // InkWell جوه الصف: الضغط هنا بينسخ بس ومبيوصلش لضغطة الصف
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusS),
        child: Padding(
          // مساحة ضغط مريحة حوالين الرقم
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.spaceXS,
            vertical: AppSizes.spaceS,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            widthFactor: 1,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.phone_outlined,
                    size: iconSize,
                    color: AppColors.darkGreenColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    phone, // مثل "010 1234 5678"
                    maxLines: 1,
                    softWrap: false,
                    style: AppStyles.label.copyWith(
                      color: AppColors.darkGreenColor,
                      fontSize: fontSize,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
