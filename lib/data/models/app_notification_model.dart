/// نوع الإشعار: بيحدد الأيقونة والشاشة اللي بتتفتح لما المستخدم يضغط عليه.
/// الانضمام للرحلة فوري (مفيش طلب/قبول/رفض)، فالسواق بيوصله "riderJoined" بس.
enum NotificationType {
  rateRiders, // السواق: قيّم الطلاب بعد الرحلة ← N04b
  driverOnTheWay, // الراكب: السواق في الطريق ← N10
  pickupReminder, // الراكب: الركوب بعد 15 دقيقة ← N10
  riderJoined, // السواق: طالب انضم لرحلته ← N06d
  rateTrip, // الراكب: قيّم الرحلة ← N04
  tripCancelled, // الاتنين: الرحلة اتلغت
  riderCancelledSeat, // السواق: طالب لغى مقعده ← N06d
  returnTripOffer; // الراكب: "راجع؟" والرد في 5 دقايق ← شاشة Return trip

  // من نص الـ API ← enum؛ أي نوع مش معروف بيتعامل كإلغاء رحلة (رسالة عامة)
  static NotificationType fromJson(String? value) => NotificationType.values
      .firstWhere((type) => type.name == value, orElse: () => tripCancelled);
}

/// الإشعار تبع أنهي دور: بيظهر كشارة صغيرة ("Rider" / "Driver") في الكارت.
/// كل الإشعارات بتظهر في قائمة واحدة مهما كان الوضع الحالي، عشان محدش يفوته حاجة.
enum NotificationAudience {
  rider('Rider'),
  driver('Driver');

  final String label;

  const NotificationAudience(this.label);

  static NotificationAudience fromJson(String? value) =>
      value == 'driver' ? driver : rider;
}

/// إشعار واحد في N07 · Notifications.
class AppNotification {
  final String id;
  final NotificationType type;
  final NotificationAudience audience;
  final String title; // مثل "Rate your riders"
  final String body; // مثل "Your Sun ride ended. How were Omar, Salma and Youssef?"
  final DateTime createdAt;
  final bool isRead; // false ← النقطة الخضرا
  final bool isUrgent; // true ← الكارت الأخضر الغامق (مثل "Karim is on the way")
  final String? groupId; // الرحلة المرتبطة (عشان نفتح شاشتها)، أو null

  const AppNotification({
    required this.id,
    required this.type,
    required this.audience,
    required this.title,
    required this.body,
    required this.createdAt,
    this.isRead = false,
    this.isUrgent = false,
    this.groupId,
  });

  AppNotification copyWith({bool? isRead}) => AppNotification(
    id: id,
    type: type,
    audience: audience,
    title: title,
    body: body,
    createdAt: createdAt,
    isRead: isRead ?? this.isRead,
    isUrgent: isUrgent,
    groupId: groupId,
  );

  // من رد الـ API ← موديل
  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id']?.toString() ?? '',
      type: NotificationType.fromJson(json['type'] as String?),
      audience: NotificationAudience.fromJson(json['audience'] as String?),
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      isRead: json['is_read'] as bool? ?? false,
      isUrgent: json['is_urgent'] as bool? ?? false,
      groupId: json['group_id'] as String?,
    );
  }

  // موديل ← JSON بنفس مفاتيح الـ API
  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'audience': audience.name,
    'title': title,
    'body': body,
    'created_at': createdAt.toIso8601String(),
    'is_read': isRead,
    'is_urgent': isUrgent,
    'group_id': groupId,
  };
}
