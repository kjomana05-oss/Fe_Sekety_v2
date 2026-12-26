import 'package:fe_sekty/data/models/app_notification_model.dart';
import 'package:fe_sekty/data/models/ride_group_model.dart';
import 'package:fe_sekty/data/models/rider_model.dart';
import 'package:fe_sekty/data/models/trip_status.dart';
import 'package:fe_sekty/data/services/notification_repository.dart';
import 'package:fe_sekty/data/services/trip_state_store.dart';
import 'package:fe_sekty/utils/helpers/date_time_formatter.dart';

/// مصدر رحلات المجموعات اللي المستخدم منضم لها (تاب Group).
/// الشاشات بتعتمد على الـ interface دي بس، فاستبدال الـ mock بالـ API الحقيقي
/// بيتم من مكان واحد ([instance]) من غير أي تغيير في الـ UI.
abstract interface class RideGroupRepository {
  // نقطة الربط الوحيدة: غيّر الـ instance هنا لما الـ API يجهز
  // TODO(backend): استبدال MockRideGroupRepository بتنفيذ بيعمل GET لرحلات المستخدم.
  static const RideGroupRepository instance = MockRideGroupRepository();

  /// رحلات المجموعات للمستخدم الحالي، مرتبة بالميعاد
  /// (ومعاها آخر رحلة خلصت لو لسه متقيّمتش).
  Future<List<RideGroupModel>> getMyRideGroups();

  /// إلغاء مقعد المستخدم الحالي (قبل ما الرحلة تبدأ بس)؛ الرحلة بتختفي من
  /// قائمته والسواق بيوصله إشعار. بترمي [TripCancellationException] لو مش مسموح.
  Future<void> cancelSeat(String groupId);
}

/// بيانات تجريبية بنفس شكل رد الـ API، بتتحول بـ RideGroupModel.fromJson
/// زي ما هيحصل بالظبط مع الـ API الحقيقي.
class MockRideGroupRepository implements RideGroupRepository {
  const MockRideGroupRepository();

  static const Duration _delay = Duration(milliseconds: 700); // محاكاة زمن الشبكة

  @override
  Future<List<RideGroupModel>> getMyRideGroups() async {
    // TODO: connect to updated backend
    // TODO(backend): GET (مثلًا /rides/groups/me) بتوكن المستخدم في الـ headers،
    // والرد List بنفس شكل RideGroupMockData.json اللي تحت.
    await Future.delayed(_delay);
    return _groupsWithSessionState()
        // لغيت مقعدي ← الرحلة مبقتش من رحلاتي
        .where((group) => group.riders.any((rider) => rider.isCurrentUser))
        .toList();
  }

  @override
  Future<void> cancelSeat(String groupId) async {
    // TODO: connect to updated backend
    // (مثلًا DELETE /rides/{groupId}/seat؛ الـ backend يشيل الراكب ويبعت إشعار للسواق)
    await Future.delayed(_delay);
    final RideGroupModel? group = _groupsWithSessionState()
        .where((g) => g.id == groupId)
        .firstOrNull;
    final RiderModel? me = group?.riders
        .where((rider) => rider.isCurrentUser)
        .firstOrNull;
    if (group == null || me == null) {
      throw const TripCancellationException("You're not on this ride anymore.");
    }
    if (!group.status.tripStatus.canCancel) {
      throw const TripCancellationException(
        'You can only cancel your seat before the trip starts.',
      );
    }

    // 1. شيل الراكب من الرحلة في الذاكرة
    TripStateStore.instance.removeRider(groupId, me.id);

    // 2. إشعار للسواق "A rider cancelled their seat"
    // (في الداتا التجريبية الإشعارات كلها في قائمة واحدة، فبيظهر في N07 على طول)
    MockNotificationRepository.add(
      AppNotification(
        id: 'n_seat_cancelled_${groupId}_${DateTime.now().microsecondsSinceEpoch}',
        type: NotificationType.riderCancelledSeat,
        audience: NotificationAudience.driver,
        title: 'A rider cancelled their seat',
        body:
            '${me.name} cancelled a seat on your '
            '${DateTimeFormatter.weekdayShort(group.pickupTime)} ride.',
        createdAt: DateTime.now(),
        groupId: RideGroupMockData.linkedDriverGroups[groupId],
      ),
    );
  }

  // الداتا + اللي اتغير في الجلسة دي (مرحلة الرحلة، والركاب اللي لغوا)
  List<RideGroupModel> _groupsWithSessionState() {
    final TripStateStore store = TripStateStore.instance;
    return RideGroupMockData.json
        .map(RideGroupModel.fromJson) // JSON ← موديل
        .map((group) {
          // لو السواق بدأ/أنهى/لغى الرحلة في الجلسة دي، الحالة المحفوظة هي اللي تتعرض
          final TripStatus? saved = store.statusOf(group.id);
          final Set<String> removed = store.removedRiderIdsOf(group.id);
          return group.copyWith(
            status: saved == null ? null : group.status.withTripStatus(saved),
            riders: removed.isEmpty
                ? null
                : group.riders.where((r) => !removed.contains(r.id)).toList(),
          );
        })
        .toList();
  }
}

/// شكل رد الـ API المتوقع (مرجع لفريق الـ backend).
abstract final class RideGroupMockData {
  // للتجربة بس: رحلة الراكب ← نفس الرحلة في داتا السواق (عكس
  // DriverRideGroupMockData.linkedRiderGroups)، عشان إشعار إلغاء المقعد يفتح N06d.
  static const Map<String, String> linkedDriverGroups = {
    'group_1': 'driver_group_1',
  };

  static const List<Map<String, dynamic>> json = [
    // الرحلة الأولى: Karim S. + 3 ركاب
    {
      'id': 'group_1',
      'pickup_time': '2026-12-06T08:00:00',
      'origin': 'Nasr City',
      'destination': 'Cairo Univ.',
      'status': 'upcoming',
      'driver': {
        'id': 'driver_1',
        'name': 'Karim S.',
        'car_model': 'Kia Cerato',
        'car_color': 'White',
        'plate_number': 'ABC 482',
        'phone_number': '+20 100 482 7731',
      },
      'riders': [
        {
          'id': 'rider_me',
          'name': 'Mariam E.',
          'pickup_point': 'Makram Ebeid',
          'pickup_time': '2026-12-06T08:00:00',
          'is_current_user': true,
        },
        {
          'id': 'rider_2',
          'name': 'Laila F.',
          'pickup_point': 'Makram Ebeid',
          'pickup_time': '2026-12-06T08:00:00',
        },
        {
          'id': 'rider_3',
          'name': 'Youssef M.',
          'pickup_point': 'Abbas El Akkad',
          'pickup_time': '2026-12-06T08:06:00',
        },
      ],
      'pickup': {
        'name': 'Makram Ebeid',
        'address': 'Makram Ebeid St., Building 12',
        'latitude': 30.0596,
        'longitude': 31.3410,
        'note': 'In front of the main entrance',
        'walk_minutes': 3,
      },
    },
    // الرحلة التانية: Hana M. + 2 ركاب
    {
      'id': 'group_2',
      'pickup_time': '2026-12-08T09:30:00',
      'origin': 'Nasr City',
      'destination': 'Cairo Univ.',
      'status': 'upcoming',
      'driver': {
        'id': 'driver_2',
        'name': 'Hana M.',
        'car_model': 'Kia Cerato',
        'car_color': 'Grey',
        'plate_number': 'HNM 215',
        'phone_number': '+20 111 215 4408',
      },
      'riders': [
        {
          'id': 'rider_4',
          'name': 'Nour A.',
          'pickup_point': 'Abbas El Akkad',
          'pickup_time': '2026-12-08T09:30:00',
        },
        {
          'id': 'rider_me',
          'name': 'Mariam E.',
          'pickup_point': 'Abbas El Akkad',
          'pickup_time': '2026-12-08T09:30:00',
          'is_current_user': true,
        },
      ],
      'pickup': {
        'name': 'Abbas El Akkad',
        'address': 'Abbas El Akkad St., City Stars Gate',
        'latitude': 30.0566,
        'longitude': 31.3301,
        'note': 'Next to the pharmacy',
        'walk_minutes': 5,
      },
    },
    // الرحلة التالتة: Omar Z. + 3 ركاب
    {
      'id': 'group_3',
      'pickup_time': '2026-12-10T08:00:00',
      'origin': 'Nasr City',
      'destination': 'Cairo Univ.',
      'status': 'upcoming',
      'driver': {
        'id': 'driver_3',
        'name': 'Omar Z.',
        'car_model': 'Nissan Sunny',
        'car_color': 'Black',
        'plate_number': 'OMZ 903',
        'phone_number': '+20 122 903 5517',
      },
      'riders': [
        {
          'id': 'rider_5',
          'name': 'Sara H.',
          'pickup_point': 'Mostafa El Nahas',
          'pickup_time': '2026-12-10T08:00:00',
        },
        {
          'id': 'rider_me',
          'name': 'Mariam E.',
          'pickup_point': 'Mostafa El Nahas',
          'pickup_time': '2026-12-10T08:00:00',
          'is_current_user': true,
        },
        {
          'id': 'rider_6',
          'name': 'Omar K.',
          'pickup_point': 'Makram Ebeid',
          'pickup_time': '2026-12-10T08:07:00',
        },
      ],
      'pickup': {
        'name': 'Mostafa El Nahas',
        'address': 'Mostafa El Nahas St., Building 4',
        'latitude': 30.0497,
        'longitude': 31.3460,
        'note': 'At the bus stop',
        'walk_minutes': 2,
      },
    },
    // رحلة خلصت (Thu 3 Dec) ولسه متقيّمتش ← بيظهر عليها "Rate your trip" (N04)
    // (آخر القائمة عشان الرحلات الجاية تفضل فوق)
    {
      'id': 'group_past_1',
      'pickup_time': '2026-12-03T07:45:00',
      'origin': 'Nasr City',
      'destination': 'Cairo Univ.',
      'status': 'completed',
      'driver': {
        'id': 'driver_1',
        'name': 'Karim S.',
        'car_model': 'Kia Cerato',
        'car_color': 'White',
        'plate_number': 'ABC 482',
        'phone_number': '+20 100 482 7731',
      },
      'riders': [
        {
          'id': 'rider_me',
          'name': 'Mariam E.',
          'pickup_point': 'Makram Ebeid',
          'pickup_time': '2026-12-03T07:45:00',
          'is_current_user': true,
        },
        {
          'id': 'rider_2',
          'name': 'Laila F.',
          'pickup_point': 'Makram Ebeid',
          'pickup_time': '2026-12-03T07:45:00',
        },
      ],
      'pickup': {
        'name': 'Makram Ebeid',
        'address': 'Makram Ebeid St., Building 12',
        'latitude': 30.0596,
        'longitude': 31.3410,
        'note': 'In front of the main entrance',
        'walk_minutes': 3,
      },
    },
  ];
}
