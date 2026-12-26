import 'package:fe_sekty/ui/screens/home/ride_groups/widgets/initials_avatar.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:flutter/material.dart';

/// دواير أحرف أولى متداخلة جنب بعض (زي "OK SH YM" في كارت السواق).
class InitialsAvatarRow extends StatelessWidget {
  final List<String> initials;
  final double diameter;
  final AvatarTone tone;

  // أقصى عدد دواير؛ الباقي بيتجمع في دايرة "+N"
  final int maxVisible;

  const InitialsAvatarRow({
    super.key,
    required this.initials,
    required this.diameter,
    this.tone = AvatarTone.rider,
    this.maxVisible = 4,
  });

  @override
  Widget build(BuildContext context) {
    if (initials.isEmpty) return const SizedBox.shrink(); // مفيش حجوزات لسه

    // لو العدد كبير: (maxVisible - 1) دواير + دايرة "+N"
    final bool overflow = initials.length > maxVisible;
    final List<String> visible = overflow
        ? [
            ...initials.take(maxVisible - 1),
            '+${initials.length - (maxVisible - 1)}',
          ]
        : initials;

    // نفس التداخل المستخدم في كروت الراكب (الأحرف تفضل باينة كاملة)
    final double step = diameter * 0.8;

    return SizedBox(
      width: diameter + step * (visible.length - 1),
      height: diameter,
      child: Stack(
        children: [
          for (int i = 0; i < visible.length; i++)
            Positioned(
              left: step * i,
              child: InitialsAvatar(
                initials: visible[i],
                diameter: diameter,
                tone: tone,
                ringColor: AppColors.whiteColor, // حلقة بيضا تفصل الدواير
              ),
            ),
        ],
      ),
    );
  }
}
