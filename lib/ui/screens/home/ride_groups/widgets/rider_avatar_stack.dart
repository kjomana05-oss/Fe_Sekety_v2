import 'package:fe_sekty/data/models/ride_group_model.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/widgets/initials_avatar.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:flutter/material.dart';

/// أفاتارات السائق والركاب متداخلة جنب بعض (زي "KS ME LF YM" في التصميم).
class RiderAvatarStack extends StatelessWidget {
  final RideGroupModel group;
  final double diameter;

  // أقصى عدد دواير بيظهر؛ الباقي بيتجمع في دايرة "+N"
  final int maxVisible;

  const RiderAvatarStack({
    super.key,
    required this.group,
    required this.diameter,
    this.maxVisible = 4,
  });

  @override
  Widget build(BuildContext context) {
    // السائق الأول، وبعده الركاب بالترتيب اللي جاي من الـ API
    final List<({String initials, AvatarTone tone})> members = [
      (initials: group.driver.initials, tone: AvatarTone.driver),
      for (final rider in group.riders)
        (
          initials: rider.initials,
          tone: rider.isCurrentUser ? AvatarTone.you : AvatarTone.rider,
        ),
    ];

    // لو العدد أكبر من المسموح: نعرض (maxVisible - 1) ودايرة أخيرة "+N"
    final bool overflow = members.length > maxVisible;
    final List<({String initials, AvatarTone tone})> visible = overflow
        ? [
            ...members.take(maxVisible - 1),
            (
              initials: '+${members.length - (maxVisible - 1)}',
              tone: AvatarTone.rider,
            ),
          ]
        : members;

    // كل دايرة بتدخل جوه اللي قبلها بخُمس قطرها (الأحرف تفضل باينة كاملة)
    final double step = diameter * 0.8;
    final double totalWidth = diameter + step * (visible.length - 1);

    return SizedBox(
      width: totalWidth,
      height: diameter,
      child: Stack(
        children: [
          for (int i = 0; i < visible.length; i++)
            Positioned(
              left: step * i, // إزاحة كل دايرة عن اللي قبلها
              child: InitialsAvatar(
                initials: visible[i].initials,
                tone: visible[i].tone,
                diameter: diameter,
                ringColor: AppColors.whiteColor, // حلقة بيضا تفصل الدواير
              ),
            ),
        ],
      ),
    );
  }
}
