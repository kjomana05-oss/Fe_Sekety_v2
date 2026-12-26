import 'package:fe_sekty/data/services/ride_mode_repository.dart';
import 'package:fe_sekty/ui/reusable_widget/app_bottom_nav_bar.dart';
import 'package:fe_sekty/utils/resources/app_routes.dart';
import 'package:flutter/material.dart';

/// تنقل الشريط السفلي حسب وضع المستخدم المختار في Home:
/// * Join a ride (راكب): Ride ← Rides near you، و Group ← Ride groups (N09).
/// * Create a ride (سواق): Ride مقفول (رسالة بس)، و Group ← Ride groups (Driver) (N06c).
/// كل الشاشات اللي فيها الشريط بتنادي [open] عشان القواعد دي تبقى في مكان واحد.
abstract final class AppTabNavigator {
  // الرسالة اللي بتظهر لما السواق يضغط Ride
  static const String rideTabBlockedMessage =
      'This section is for rider requests only. '
      'Switch to Join a ride on Home to request a ride.';

  /// التابات اللي بتظهر باهتة في الشريط حسب الوضع.
  static Set<AppTab> disabledTabs(RideMode mode) =>
      mode == RideMode.create ? const {AppTab.ride} : const {};

  /// Group بيفتح شاشة الراكب أو شاشة السواق حسب الوضع.
  static String groupRouteFor(RideMode mode) => mode == RideMode.create
      ? AppRoutes.driverRideGroupsRouteName
      : AppRoutes.rideGroupsRouteName;

  /// بيفتح [tab] من الشاشة الحالية [from].
  /// [replace] = true من شاشات التابات (عشان الـ stack ميكبرش)، و false من Home
  /// (عشان Back يرجع لها).
  static void open(
    BuildContext context,
    AppTab tab, {
    required AppTab from,
    RideMode? mode,
    bool replace = true,
  }) {
    // الوضع الحالي؛ Home بتبعته بنفسها، والباقي بياخده من الـ repository
    final RideMode currentMode =
        mode ?? RideModeRepository.instance.cachedMode;

    // Ride مقفول للسواق حتى لو هو نفس التاب الحالي
    if (tab == AppTab.ride && currentMode == RideMode.create) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text(rideTabBlockedMessage)));
      return;
    }
    if (tab == from) return; // إحنا بالفعل في التاب ده

    switch (tab) {
      case AppTab.home:
        // الرجوع لـ Home ومسح اللي فوقها
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.homeRouteName,
          (route) => false,
        );
      case AppTab.ride:
        _go(context, AppRoutes.ridesNearYouRouteName, replace);
      case AppTab.group:
        _go(context, groupRouteFor(currentMode), replace);
      case AppTab.profile: // نفس الشاشة في الوضعين
        _go(context, AppRoutes.profileRouteName, replace);
    }
  }

  // push عادي أو استبدال الشاشة الحالية
  static void _go(BuildContext context, String route, bool replace) {
    if (replace) {
      Navigator.pushReplacementNamed(context, route);
    } else {
      Navigator.pushNamed(context, route);
    }
  }
}
