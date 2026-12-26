import 'package:fe_sekty/data/models/app_notification_model.dart';
import 'package:flutter/foundation.dart';

/// مصدر إشعارات المستخدم (راكب وسواق في قائمة واحدة).
/// الشاشات بتعتمد على الـ interface دي بس، فاستبدال الـ mock بالـ API الحقيقي
/// بيتم من مكان واحد ([instance]).
abstract interface class NotificationRepository {
  // نقطة الربط الوحيدة: غيّر الـ instance هنا لما الـ API يجهز
  static const NotificationRepository instance = MockNotificationRepository();

  /// عدد الإشعارات اللي متقريتش؛ الجرس في Home بيسمع له ويتحدث لوحده.
  ValueListenable<int> get unreadCount;

  /// كل الإشعارات، الأحدث الأول.
  Future<List<AppNotification>> getNotifications();

  Future<void> markAsRead(String id);

  Future<void> markAllAsRead();
}

/// الإشعارات في الذاكرة (بتتمسح لما التطبيق يتقفل)، مع Future.delayed قصير.
class MockNotificationRepository implements NotificationRepository {
  const MockNotificationRepository();

  static const Duration _delay = Duration(milliseconds: 600); // محاكاة زمن الشبكة

  // الحالة مشتركة بين كل النسخ (static) عشان القائمة والجرس يشوفوا نفس الحاجة
  static List<AppNotification>? _items;
  static final ValueNotifier<int> _unread = ValueNotifier<int>(0);

  // أول استخدام: نبني الداتا التجريبية بأوقات نسبةً للنهارده
  static List<AppNotification> get _all {
    if (_items == null) {
      _items = NotificationMockData.json(DateTime.now())
          .map(AppNotification.fromJson)
          .toList();
      _sortAndCount();
    }
    return _items!;
  }

  // الأحدث الأول + تحديث عدد اللي متقريتش (الجرس بيتحدث لوحده)
  static void _sortAndCount() {
    _items!.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _unread.value = _items!.where((n) => !n.isRead).length;
  }

  static void _replace(String id, AppNotification Function(AppNotification) change) {
    final List<AppNotification> items = _all;
    final int index = items.indexWhere((n) => n.id == id);
    if (index != -1) items[index] = change(items[index]);
    _sortAndCount();
  }

  @override
  ValueListenable<int> get unreadCount {
    _all; // يضمن إن العدد محسوب حتى قبل ما الشاشة تتفتح
    return _unread;
  }

  @override
  Future<List<AppNotification>> getNotifications() async {
    // TODO: connect to updated backend
    // (مثلًا GET /notifications بتوكن المستخدم؛ الرد List بنفس شكل NotificationMockData)
    await Future.delayed(_delay);
    return List.unmodifiable(_all);
  }

  @override
  Future<void> markAsRead(String id) async {
    // TODO: connect to updated backend (مثلًا PATCH /notifications/{id}/read)
    // بنحدّث الذاكرة على طول عشان النقطة والجرس يتغيروا من غير انتظار
    _replace(id, (n) => n.copyWith(isRead: true));
  }

  @override
  Future<void> markAllAsRead() async {
    // TODO: connect to updated backend (مثلًا POST /notifications/read-all)
    final List<AppNotification> items = _all;
    for (int i = 0; i < items.length; i++) {
      items[i] = items[i].copyWith(isRead: true);
    }
    _unread.value = 0;
  }

  /// إشعار جديد في الذاكرة (الـ mock repositories بتناديها بعد الإلغاء مثلًا).
  /// مش جزء من الـ interface: مع الـ backend الحقيقي الإشعار بيتعمل على السيرفر
  /// ويوصل للطرف التاني، والتطبيق بيجيبه بـ getNotifications.
  // TODO: connect to updated backend (الإشعارات تيجي من السيرفر / push بدل الإضافة هنا)
  static void add(AppNotification notification) {
    _all.add(notification);
    _sortAndCount(); // يتحط في مكانه (الأحدث فوق) والجرس يتحدث
  }

  /// يرجّع الداتا التجريبية للأول (للاختبارات بس).
  @visibleForTesting
  static void reset({List<AppNotification>? items}) {
    if (items == null) {
      _items = null;
      _all; // يبني الداتا التجريبية من جديد ويحسب العدد
    } else {
      _items = [...items];
      _sortAndCount();
    }
  }
}

/// شكل رد الـ API المتوقع (مرجع لفريق الـ backend). الأوقات نسبةً لـ [now]
/// عشان قسم TODAY يبقى فيه إشعارات دايمًا.
abstract final class NotificationMockData {
  static List<Map<String, dynamic>> json(DateTime now) {
    final DateTime today = DateTime(now.year, now.month, now.day);
    // وقت النهارده؛ لو لسه بدري عن الوقت ده بنرجع لـ "من شوية" عشان ميبقاش في
    // المستقبل (ومن غير ما نرجع لامبارح لو الساعة بعد نص الليل على طول)
    String todayAt(int hour, int minute, int fallbackMinutesAgo) {
      DateTime time = today.add(Duration(hours: hour, minutes: minute));
      if (time.isAfter(now)) {
        time = now.subtract(Duration(minutes: fallbackMinutesAgo));
        if (time.isBefore(today)) time = today;
      }
      return time.toIso8601String();
    }

    String daysAgo(int days, int hour, int minute) => today
        .subtract(Duration(days: days))
        .add(Duration(hours: hour, minutes: minute))
        .toIso8601String();

    return [
      // ---------------------------------------------------------------- TODAY
      {
        'id': 'n_rate_riders',
        'type': 'rateRiders',
        'audience': 'driver',
        'title': 'Rate your riders',
        'body': 'Your Sun ride ended. How were Omar, Salma and Youssef?',
        'created_at': todayAt(8, 35, 2),
        'group_id': 'driver_group_1',
      },
      {
        'id': 'n_on_the_way',
        'type': 'driverOnTheWay',
        'audience': 'rider',
        'title': 'Karim is on the way',
        'body': "He'll reach Makram Ebeid in about 6 min.",
        'created_at': todayAt(7, 52, 10),
        'is_read': true,
        'is_urgent': true, // الكارت الأخضر الغامق
        'group_id': 'group_1',
      },
      {
        'id': 'n_pickup',
        'type': 'pickupReminder',
        'audience': 'rider',
        'title': 'Pickup in 15 minutes',
        'body': 'Be at Makram Ebeid by 7:45 AM.',
        'created_at': todayAt(7, 45, 15),
        'group_id': 'group_1',
      },
      // ---------------------------------------------------------------- EARLIER
      // الانضمام فوري، فالسواق بيوصله إشعار إن حد انضم (مفيش طلب يقبله)
      {
        'id': 'n_rider_joined',
        'type': 'riderJoined',
        'audience': 'driver',
        'title': 'New rider joined your ride',
        'body': 'Karim T. joined your Thu ride. 3 of 3 seats are booked.',
        'created_at': daysAgo(1, 18, 20),
        'group_id': 'driver_group_3',
      },
      {
        'id': 'n_rider_cancelled',
        'type': 'riderCancelledSeat',
        'audience': 'driver',
        'title': 'A rider cancelled their seat',
        'body': 'Laila F. cancelled a seat on your Tue ride.',
        'created_at': daysAgo(2, 21, 10),
        'is_read': true,
        'group_id': 'driver_group_2',
      },
      {
        'id': 'n_rate_trip',
        'type': 'rateTrip',
        'audience': 'rider',
        'title': 'Rate your trip',
        'body': 'How was your ride with Karim S.?',
        'created_at': daysAgo(3, 8, 40),
        'is_read': true,
        'group_id': 'group_past_1',
      },
      {
        'id': 'n_trip_cancelled',
        'type': 'tripCancelled',
        'audience': 'rider',
        'title': 'Trip cancelled',
        'body': 'Your Wed ride with Omar Z. was cancelled by the driver.',
        'created_at': daysAgo(5, 7, 15),
        'is_read': true,
      },
    ];
  }
}
