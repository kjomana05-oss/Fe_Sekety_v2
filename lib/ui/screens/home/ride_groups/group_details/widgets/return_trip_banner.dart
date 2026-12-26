import 'package:fe_sekty/data/models/return_trip_model.dart';
import 'package:fe_sekty/data/models/ride_group_model.dart';
import 'package:fe_sekty/data/models/rider_model.dart';
import 'package:fe_sekty/data/services/return_trip_repository.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/return_trip/return_trip_screen.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/widgets/return_countdown.dart';
import 'package:fe_sekty/utils/helpers/date_time_formatter.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// شريط "Return trip" في N10 لو السواق عرض رحلة رجوع للرحلة دي:
/// بيعرض حالة الطالب (العد التنازلي أو رده) وبيفتح شاشة الرد.
/// لو مفيش رحلة رجوع مبيظهرش خالص (ومن غير مسافة فاضية).
class ReturnTripBanner extends StatefulWidget {
  final RideGroupModel group;
  final ReturnTripRepository repository;

  const ReturnTripBanner({
    super.key,
    required this.group,
    this.repository = ReturnTripRepository.instance,
  });

  @override
  State<ReturnTripBanner> createState() => _ReturnTripBannerState();
}

class _ReturnTripBannerState extends State<ReturnTripBanner> {
  ReturnTrip? _trip;

  RiderModel? get _me =>
      widget.group.riders.where((rider) => rider.isCurrentUser).firstOrNull;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // TODO: connect to updated backend (رحلة الرجوع من السيرفر / push بيحدّثها)
  Future<void> _load() async {
    try {
      final ReturnTrip? trip = await widget.repository.getForRiderGroup(
        widget.group.id,
      );
      if (mounted) setState(() => _trip = trip);
    } catch (_) {
      // الشريط إضافي: لو التحميل فشل مبنعرضش حاجة والصفحة تفضل شغالة
    }
  }

  Future<void> _open() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ReturnTripScreen(group: widget.group)),
    );
    if (mounted) await _load(); // الرد اتغير ← الشريط يتحدث
  }

  @override
  Widget build(BuildContext context) {
    final ReturnTrip? trip = _trip;
    final RiderModel? me = _me;
    if (trip == null || me == null || !trip.isInvited(me.id)) {
      return const SizedBox.shrink();
    }
    final DateTime now = ReturnTripClock.now();
    final ReturnRiderStatus status = trip.statusOf(me.id, now);
    final TextStyle lineStyle = AppStyles.cardSubtitle.copyWith(
      color: AppColors.darkGreenColor,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.spaceM),
      child: Material(
        color: AppColors.lightGreenColor,
        borderRadius: BorderRadius.circular(AppSizes.radiusM + 2),
        child: InkWell(
          key: const ValueKey('return_trip_banner'),
          onTap: _open,
          borderRadius: BorderRadius.circular(AppSizes.radiusM + 2),
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.spaceM + 2),
            child: Row(
              children: [
                const ReturnSwapBadge(size: 36),
                const SizedBox(width: AppSizes.spaceM),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Return trip · '
                        '${DateTimeFormatter.timeOf(trip.departureTime)}',
                        style: AppStyles.cardTitle.copyWith(fontSize: 14.5),
                      ),
                      const SizedBox(height: 2),
                      // سطر الحالة: العد التنازلي جوه المهلة، وإلا الرد
                      if (status == ReturnRiderStatus.waiting)
                        ReturnCountdown(
                          deadline: trip.deadline,
                          onExpired: () {
                            if (mounted) setState(() {}); // ← "No reply"
                          },
                          builder: (context, left) =>
                              Text('Reply in $left', style: lineStyle),
                        )
                      else
                        Text(switch (status) {
                          ReturnRiderStatus.going => "You're going back",
                          ReturnRiderStatus.notReturning =>
                            "You're not returning",
                          _ =>
                            trip.canJoinLate(me.id, now)
                                ? 'No reply · You can still join'
                                : 'No reply',
                        }, style: lineStyle),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.darkGreenColor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
