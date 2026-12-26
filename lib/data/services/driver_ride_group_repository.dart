import 'package:fe_sekty/data/models/app_notification_model.dart';
import 'package:fe_sekty/data/models/driver_ride_group_model.dart';
import 'package:fe_sekty/data/models/trip_status.dart';
import 'package:fe_sekty/data/services/notification_repository.dart';
import 'package:fe_sekty/data/services/trip_state_store.dart';
import 'package:fe_sekty/utils/helpers/date_time_formatter.dart';

/// مصدر رحلات السواق والطلاب اللي حجزوا فيها (تاب Group في وضع Create a ride).
/// الشاشات بتعتمد على الـ interface دي بس، فاستبدال الـ mock بالـ API الحقيقي
/// بيتم من مكان واحد ([instance]) من غير أي تغيير في الـ UI.
abstract interface class DriverRideGroupRepository {
  // نقطة الربط الوحيدة: غيّر الـ instance هنا لما الـ API يجهز
  // TODO(backend): استبدال MockDriverRideGroupRepository بتنفيذ بيكلم الـ API.
  static const DriverRideGroupRepository instance =
      MockDriverRideGroupRepository();

  /// رحلات السواق الحالي القادمة، مرتبة بالميعاد.
  Future<List<DriverRideGroupModel>> getMyDriverGroups();

  /// بدء الرحلة (الطلاب بيوصلهم إشعار): upcoming ← inProgress.
  Future<void> startTrip(String groupId);

  /// إنهاء الرحلة: inProgress ← completed (بعدها التقييم بيتفتح للكل).
  Future<void> endTrip(String groupId);

  /// إلغاء الرحلة لكل الطلاب (قبل ما تبدأ بس): upcoming ← cancelled،
  /// والطلاب بيوصلهم "Trip cancelled". بترمي [TripCancellationException] لو مش مسموح.
  Future<void> cancelTrip(String groupId);
}

/// بيانات تجريبية بنفس شكل رد الـ API، بتتحول بـ DriverRideGroupModel.fromJson
/// زي ما هيحصل بالظبط مع الـ API الحقيقي.
class MockDriverRideGroupRepository implements DriverRideGroupRepository {
  const MockDriverRideGroupRepository();

  @override
  Future<List<DriverRideGroupModel>> getMyDriverGroups() async {
    // TODO: connect to updated backend
    // TODO(backend): GET (مثلًا /rides/driver/groups) بتوكن السواق في الـ headers،
    // والرد List بنفس شكل DriverRideGroupMockData.json اللي تحت.
    await Future.delayed(const Duration(milliseconds: 700)); // محاكاة زمن الشبكة
    return _currentGroups();
  }

  @override
  Future<void> startTrip(String groupId) async {
    // TODO: connect to updated backend
    // TODO(backend): POST (مثلًا /rides/{groupId}/start)؛ الـ backend بيبعت
    // إشعار للطلاب ويرجّع حالة الرحلة الجديدة.
    await Future.delayed(const Duration(milliseconds: 700));
    _saveStatus(groupId, TripStatus.inProgress);
  }

  @override
  Future<void> endTrip(String groupId) async {
    // TODO: connect to updated backend
    // (مثلًا POST /rides/{groupId}/end؛ الـ backend يبعت للطلاب طلب تقييم الرحلة)
    await Future.delayed(const Duration(milliseconds: 700));
    _saveStatus(groupId, TripStatus.completed);
  }

  @override
  Future<void> cancelTrip(String groupId) async {
    // TODO: connect to updated backend
    // (مثلًا POST /rides/{groupId}/cancel؛ الـ backend يلغي الرحلة ويبعت إشعار لكل الطلاب)
    await Future.delayed(const Duration(milliseconds: 700));
    final DriverRideGroupModel? group = _currentGroups()
        .where((g) => g.id == groupId)
        .firstOrNull;
    if (group == null) {
      throw const TripCancellationException("This trip couldn't be found.");
    }
    if (!group.status.tripStatus.canCancel) {
      throw const TripCancellationException(
        'You can only cancel a trip before it starts.',
      );
    }

    // 1. الرحلة (والرحلة المربوطة عند الراكب) تبقى cancelled في الذاكرة
    _saveStatus(groupId, TripStatus.cancelled);

    // 2. إشعار "Trip cancelled" للطلاب
    // (في الداتا التجريبية الإشعارات كلها في قائمة واحدة، فبيظهر في N07 على طول)
    MockNotificationRepository.add(
      AppNotification(
        id: 'n_trip_cancelled_${groupId}_${DateTime.now().microsecondsSinceEpoch}',
        type: NotificationType.tripCancelled,
        audience: NotificationAudience.rider,
        title: 'Trip cancelled',
        body:
            'Your ${DateTimeFormatter.dayAndTime(group.departureTime)} ride '
            'was cancelled by the driver.',
        createdAt: DateTime.now(),
        groupId: DriverRideGroupMockData.linkedRiderGroups[groupId],
      ),
    );
  }

  // الداتا + مرحلة كل رحلة لو اتغيرت في الجلسة دي (بدأت / خلصت / اتلغت)
  List<DriverRideGroupModel> _currentGroups() {
    final TripStateStore store = TripStateStore.instance;
    return DriverRideGroupMockData.json
        .map(DriverRideGroupModel.fromJson) // JSON ← موديل
        .map((group) {
          final TripStatus? saved = store.statusOf(group.id);
          return saved == null
              ? group
              : group.copyWith(status: group.status.withTripStatus(saved));
        })
        .toList();
  }

  // حفظ المرحلة للرحلة دي، وكمان لرحلة الراكب المربوطة بيها في الداتا التجريبية
  void _saveStatus(String groupId, TripStatus status) {
    final TripStateStore store = TripStateStore.instance;
    store.setStatus(groupId, status);
    final String? riderGroupId =
        DriverRideGroupMockData.linkedRiderGroups[groupId];
    if (riderGroupId != null) store.setStatus(riderGroupId, status);
  }
}

/// شكل رد الـ API المتوقع (مرجع لفريق الـ backend).
abstract final class DriverRideGroupMockData {
  // للتجربة بس: رحلة السواق ← نفس الرحلة في داتا الراكب (Sun 6 Dec · Makram Ebeid)،
  // عشان لما السواق ينهي الرحلة، الراكب يلاقي "Rate your trip" في تاب Group.
  // مع الـ backend الحقيقي الاتنين هيبقوا نفس الرحلة بنفس الـ id.
  static const Map<String, String> linkedRiderGroups = {
    'driver_group_1': 'group_1',
  };

  static const List<Map<String, dynamic>> json = [
    // الرحلة الأولى (النهارده): 3 طلاب، العربية مليانة
    {
      'id': 'driver_group_1',
      'departure_time': '2026-12-06T08:00:00',
      'origin': 'Nasr City',
      'destination': 'Cairo Univ.',
      'pickup_point': 'Makram Ebeid',
      'status': 'today',
      'total_seats': 3,
      'riders': [
        {
          'id': 'student_1',
          'name': 'Omar K.',
          'pickup_time': '2026-12-06T08:00:00',
          'pickup_point': 'Makram Ebeid',
          'phone_number': '01012345678',
        },
        {
          'id': 'student_2',
          'name': 'Salma H.',
          'pickup_time': '2026-12-06T08:00:00',
          'pickup_point': 'Abbas El Akkad',
          'phone_number': '01123456789',
        },
        {
          'id': 'student_3',
          'name': 'Youssef M.',
          'pickup_time': '2026-12-06T08:02:00',
          'pickup_point': 'Mostafa El Nahas',
          'phone_number': '01234567890',
        },
      ],
    },
    // الرحلة التانية: طالبين، فاضل مقعد
    {
      'id': 'driver_group_2',
      'departure_time': '2026-12-08T09:30:00',
      'origin': 'Nasr City',
      'destination': 'Cairo Univ.',
      'pickup_point': 'Abbas El Akkad',
      'status': 'upcoming',
      'total_seats': 3,
      'riders': [
        {
          'id': 'student_4',
          'name': 'Nour A.',
          'pickup_time': '2026-12-08T09:30:00',
          'pickup_point': 'Abbas El Akkad',
          'phone_number': '01098765432',
        },
        {
          'id': 'student_5',
          'name': 'Laila F.',
          'pickup_time': '2026-12-08T09:32:00',
          'pickup_point': 'Abbas El Akkad',
          'phone_number': '01555123456',
        },
      ],
    },
    // الرحلة التالتة: 3 طلاب
    {
      'id': 'driver_group_3',
      'departure_time': '2026-12-10T08:00:00',
      'origin': 'Nasr City',
      'destination': 'Cairo Univ.',
      'pickup_point': 'Mostafa El Nahas',
      'status': 'upcoming',
      'total_seats': 3,
      'riders': [
        {
          'id': 'student_6',
          'name': 'Mariam R.',
          'pickup_time': '2026-12-10T08:00:00',
          'pickup_point': 'Mostafa El Nahas',
          'phone_number': '01001122334',
        },
        {
          'id': 'student_7',
          'name': 'Ahmed H.',
          'pickup_time': '2026-12-10T08:00:00',
          'pickup_point': 'Mostafa El Nahas',
          'phone_number': '01112233445',
        },
        {
          'id': 'student_8',
          'name': 'Karim T.',
          'pickup_time': '2026-12-10T08:05:00',
          'pickup_point': 'Makram Ebeid',
          'phone_number': '01223344556',
        },
      ],
    },
  ];
}
