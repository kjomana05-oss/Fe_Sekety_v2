import 'package:fe_sekty/data/models/app_notification_model.dart';
import 'package:fe_sekty/utils/helpers/date_time_formatter.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// كارت إشعار واحد في N07: أيقونة في مربع، العنوان والوقت والنقطة الخضرا،
/// وتحتهم النص. الإشعار المستعجل (مثل "Karim is on the way") بيبقى أخضر غامق.
class NotificationTile extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;
  final DateTime? now; // للاختبارات (الافتراضي الوقت الحالي)

  const NotificationTile({
    super.key,
    required this.notification,
    required this.onTap,
    this.now,
  });

  // أيقونة كل نوع
  static IconData iconFor(NotificationType type) => switch (type) {
    NotificationType.rateRiders || NotificationType.rateTrip =>
      Icons.star_outline_rounded,
    NotificationType.driverOnTheWay => Icons.directions_car_outlined,
    NotificationType.pickupReminder => Icons.notifications_none_rounded,
    NotificationType.riderJoined => Icons.person_add_alt_outlined,
    NotificationType.tripCancelled => Icons.event_busy_outlined,
    NotificationType.riderCancelledSeat => Icons.person_remove_outlined,
    NotificationType.returnTripOffer => Icons.swap_horiz_rounded, // رحلة رجوع ⇄
  };

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    double size(double base) =>
        AppSizes.scaled(screenWidth, base, min: 0.88, max: 1.1);

    final bool urgent = notification.isUrgent;
    final bool unread = !notification.isRead;
    // ألوان الكارت العادي والمستعجل
    final Color background = urgent ? AppColors.darkGreenColor : AppColors.whiteColor;
    final Color titleColor = urgent ? AppColors.whiteColor : AppColors.blackColor;
    final Color bodyColor = urgent
        ? AppColors.whiteColor.withValues(alpha: 0.85)
        : AppColors.grayColor;
    final BorderRadius radius = BorderRadius.circular(AppSizes.radiusM + 2);

    return Semantics(
      button: true,
      label: '${notification.title}${unread ? ', unread' : ''}',
      child: Material(
        color: background,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            padding: const EdgeInsets.all(AppSizes.spaceM),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: urgent
                  ? null
                  : Border.all(color: AppColors.beigeTapsColor.withValues(alpha: 0.7)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. الأيقونة في مربع (بيج عادي، أبيض على الأخضر)
                Container(
                  width: size(38),
                  height: size(38),
                  decoration: BoxDecoration(
                    color: urgent
                        ? AppColors.whiteColor
                        : AppColors.beigeBackGroundColor,
                    borderRadius: BorderRadius.circular(AppSizes.radiusS),
                  ),
                  child: Icon(
                    iconFor(notification.type),
                    size: size(19),
                    color: AppColors.darkGreenColor,
                  ),
                ),
                const SizedBox(width: AppSizes.spaceM),

                // 2. العنوان + شارة الدور + الوقت + النقطة، وتحتهم النص
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              notification.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppStyles.label.copyWith(
                                color: titleColor,
                                fontSize: size(13),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSizes.spaceXS),
                          _AudienceTag(
                            label: notification.audience.label,
                            onDark: urgent,
                            fontSize: size(9),
                          ),
                          const SizedBox(width: AppSizes.spaceXS + 2),
                          Text(
                            DateTimeFormatter.relativeTime(
                              notification.createdAt,
                              now: now,
                            ),
                            style: AppStyles.caption.copyWith(
                              color: bodyColor,
                              fontSize: size(10.5),
                            ),
                          ),
                          if (unread) ...[
                            const SizedBox(width: AppSizes.spaceXS + 2),
                            // النقطة: إشعار متقريش
                            Container(
                              key: const ValueKey('unread_dot'),
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: urgent
                                    ? AppColors.whiteColor
                                    : AppColors.darkGreenColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        notification.body,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyles.cardSubtitle.copyWith(
                          color: bodyColor,
                          fontSize: size(11.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// شارة صغيرة هادية "Rider" / "Driver" عشان المستخدم يفرّق بينهم بنظرة.
class _AudienceTag extends StatelessWidget {
  final String label;
  final bool onDark; // فوق الكارت الأخضر الغامق
  final double fontSize;

  const _AudienceTag({
    required this.label,
    required this.onDark,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: onDark
            ? AppColors.whiteColor.withValues(alpha: 0.16)
            : AppColors.beigeBackGroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: AppStyles.caption.copyWith(
          color: onDark ? AppColors.whiteColor : AppColors.grayColor,
          fontWeight: FontWeight.w600,
          fontSize: fontSize,
        ),
      ),
    );
  }
}
