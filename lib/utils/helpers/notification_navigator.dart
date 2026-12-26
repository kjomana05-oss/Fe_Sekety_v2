import 'package:fe_sekty/data/models/app_notification_model.dart';
import 'package:fe_sekty/data/models/driver_ride_group_model.dart';
import 'package:fe_sekty/data/models/ride_group_model.dart';
import 'package:fe_sekty/data/services/driver_ride_group_repository.dart';
import 'package:fe_sekty/data/services/ride_group_repository.dart';
import 'package:fe_sekty/data/services/ride_mode_repository.dart';
import 'package:fe_sekty/ui/screens/home/drivier/ride_groups/group_details/driver_group_details_screen.dart';
import 'package:fe_sekty/ui/screens/home/ratings/rate_riders/rate_riders_screen.dart';
import 'package:fe_sekty/ui/screens/home/ratings/rate_trip/rate_trip_screen.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/group_details/group_details_screen.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/return_trip/return_trip_screen.dart';
import 'package:fe_sekty/utils/resources/app_routes.dart';
import 'package:flutter/material.dart';

/// بيفتح الشاشة المناسبة لكل نوع إشعار، وبيغيّر الوضع (Join / Create) لو لازم،
/// عشان التابات تحت تبقى مظبوطة بعد الرجوع لـ Home.
///
/// | النوع | الشاشة | الوضع |
/// |---|---|---|
/// | rateRiders | N04b Rate your riders | Create |
/// | rateTrip | N04 Rate your trip | Join |
/// | driverOnTheWay / pickupReminder | N10 Group details | Join |
/// | riderJoined / riderCancelledSeat | N06d Group details (Driver) | Create |
/// | returnTripOffer | Return trip (الرد في 5 دقايق) | Join |
/// | tripCancelled | N06d (سواق) أو N09 (راكب، الكارت عليه "Cancelled") | حسب الإشعار |
class NotificationNavigator {
  final RideGroupRepository riderGroups;
  final DriverRideGroupRepository driverGroups;
  final RideModeRepository rideMode;

  const NotificationNavigator({
    this.riderGroups = RideGroupRepository.instance,
    this.driverGroups = DriverRideGroupRepository.instance,
    this.rideMode = RideModeRepository.instance,
  });

  Future<void> open(BuildContext context, AppNotification notification) async {
    final bool isDriver = notification.audience == NotificationAudience.driver;
    // الوضع بيتبع صاحب الإشعار (Driver ← Create، Rider ← Join)
    await rideMode.saveMode(isDriver ? RideMode.create : RideMode.join);
    if (!context.mounted) return;

    switch (notification.type) {
      case NotificationType.rateRiders:
        final DriverRideGroupModel? group = await _driverGroup(notification);
        if (!context.mounted) return;
        if (group == null) return _openList(context, isDriver: true);
        await _push(context, RateRidersScreen(group: group));

      case NotificationType.rateTrip:
        final RideGroupModel? group = await _riderGroup(notification);
        if (!context.mounted) return;
        if (group == null) return _openList(context, isDriver: false);
        await _push(context, RateTripScreen(group: group));

      case NotificationType.driverOnTheWay:
      case NotificationType.pickupReminder:
        final RideGroupModel? group = await _riderGroup(notification);
        if (!context.mounted) return;
        if (group == null) return _openList(context, isDriver: false);
        await _push(context, GroupDetailsScreen(group: group));

      case NotificationType.riderJoined:
      case NotificationType.riderCancelledSeat:
        await _openDriverDetails(context, notification);

      // "راجع؟" ← شاشة الرد (العد التنازلي + Going back / Not returning)
      case NotificationType.returnTripOffer:
        final RideGroupModel? group = await _riderGroup(notification);
        if (!context.mounted) return;
        if (group == null) return _openList(context, isDriver: false);
        await _push(context, ReturnTripScreen(group: group));

      case NotificationType.tripCancelled:
        // إلغاء عند السواق ← تفاصيل رحلته؛ عند الراكب ← قائمة رحلاته
        if (isDriver) {
          await _openDriverDetails(context, notification);
        } else {
          await _openList(context, isDriver: false);
        }
    }
  }

  Future<void> _openDriverDetails(
    BuildContext context,
    AppNotification notification,
  ) async {
    final DriverRideGroupModel? group = await _driverGroup(notification);
    if (!context.mounted) return;
    if (group == null) return _openList(context, isDriver: true);
    await _push(context, DriverGroupDetailsScreen(group: group));
  }

  // الرحلة المرتبطة بالإشعار (null لو مش موجودة أو الطلب فشل ← نفتح القائمة)
  Future<RideGroupModel?> _riderGroup(AppNotification notification) async {
    if (notification.groupId == null) return null;
    try {
      final groups = await riderGroups.getMyRideGroups();
      return groups.where((g) => g.id == notification.groupId).firstOrNull;
    } catch (_) {
      return null;
    }
  }

  Future<DriverRideGroupModel?> _driverGroup(AppNotification notification) async {
    if (notification.groupId == null) return null;
    try {
      final groups = await driverGroups.getMyDriverGroups();
      return groups.where((g) => g.id == notification.groupId).firstOrNull;
    } catch (_) {
      return null;
    }
  }

  Future<void> _push(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  // قائمة الرحلات (تاب Group) للراكب أو السواق
  Future<void> _openList(BuildContext context, {required bool isDriver}) =>
      Navigator.pushNamed(
        context,
        isDriver
            ? AppRoutes.driverRideGroupsRouteName
            : AppRoutes.rideGroupsRouteName,
      );
}
