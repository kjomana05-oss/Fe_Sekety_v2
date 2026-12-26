import 'package:fe_sekty/data/models/app_notification_model.dart';
import 'package:fe_sekty/data/models/driver_ride_group_model.dart';
import 'package:fe_sekty/data/models/return_trip_model.dart';
import 'package:fe_sekty/data/models/trip_status.dart';
import 'package:fe_sekty/data/services/driver_ride_group_repository.dart';
import 'package:fe_sekty/data/services/notification_repository.dart';
import 'package:fe_sekty/data/services/ride_group_repository.dart';
import 'package:fe_sekty/data/services/trip_state_store.dart';
import 'package:fe_sekty/utils/helpers/date_time_formatter.dart';
import 'package:flutter/foundation.dart';

/// رحلات الرجوع (⇄): السواق بيبعت، والطلاب بيردوا في 5 دقايق.
/// الشاشات بتعتمد على الـ interface دي بس، والـ mock بيتبدل من [instance].
abstract interface class ReturnTripRepository {
  // نقطة الربط الوحيدة: غيّر الـ instance هنا لما الـ API يجهز
  static const ReturnTripRepository instance = MockReturnTripRepository();

  /// رحلة الرجوع اللي السواق بعتها لرحلة الذهاب دي، أو null.
  Future<ReturnTrip?> getForOutbound(String outboundGroupId);

  /// رحلة الرجوع المربوطة برحلة الراكب (N10)، أو null.
  Future<ReturnTrip?> getForRiderGroup(String riderGroupId);

  /// السواق بيأكد الرجوع ← سؤال "راجعين؟" يتبعت لطلاب الذهاب وتبدأ الـ 5 دقايق.
  /// بترمي [ReturnTripException] لو الرحلة اتلغت، أو مفيهاش طلاب، أو الميعاد غلط.
  Future<ReturnTrip> create({
    required DriverRideGroupModel outbound,
    required DateTime departureTime,
  });

  /// رد الطالب جوه المهلة: Going back (going: true) أو Not returning.
  Future<ReturnTrip> respond({
    required String returnTripId,
    required String riderId,
    required bool going,
  });

  /// "Join return" المتأخر بعد الرفض أو انتهاء المهلة، لو فيه مقاعد.
  Future<ReturnTrip> joinReturn({
    required String returnTripId,
    required String riderId,
  });
}

/// رحلات الرجوع في الذاكرة (بتتمسح لما التطبيق يتقفل).
class MockReturnTripRepository implements ReturnTripRepository {
  const MockReturnTripRepository();

  static const Duration _delay = Duration(milliseconds: 600); // محاكاة زمن الشبكة

  // outboundGroupId (rideId) ← رحلة الرجوع بتاعتها بس (واحدة لكل رحلة ذهاب).
  // الردود والمهلة والعدّادات جوه كل رحلة لوحدها (responses بالـ riderId)،
  // فركاب رحلة مستحيل يظهروا أو يردوا في رحلة تانية.
  static final Map<String, ReturnTrip> _byOutbound = {};

  @override
  Future<ReturnTrip?> getForOutbound(String outboundGroupId) async {
    // TODO: connect to updated backend (مثلًا GET /rides/{id}/return)
    await Future.delayed(_delay);
    return _byOutbound[outboundGroupId];
  }

  @override
  Future<ReturnTrip?> getForRiderGroup(String riderGroupId) async {
    // TODO: connect to updated backend (مثلًا GET /rides/groups/{id}/return)
    // في الـ mock: مفيش ولا رحلة رجوع ← نرجع على طول من غير انتظار
    // (N10 بيسأل كل مرة يتفتح، فمنأخرش الشاشات اللي ملهاش رحلة رجوع)
    if (_byOutbound.isEmpty) return null;
    await Future.delayed(_delay);
    return _byOutbound.values
        .where((trip) => trip.riderGroupId == riderGroupId)
        .firstOrNull;
  }

  @override
  Future<ReturnTrip> create({
    required DriverRideGroupModel outbound,
    required DateTime departureTime,
  }) async {
    // TODO: connect to updated backend
    // (مثلًا POST /rides/{id}/return بالميعاد؛ السيرفر يعمل الرحلة، ويبعت push
    // لكل طالب، ويبدأ الـ 5 دقايق عنده هو ويرجّع sent_at)
    await Future.delayed(_delay);
    if (outbound.status.tripStatus == TripStatus.cancelled) {
      throw const ReturnTripException(
        "This trip was cancelled, so it can't have a return trip.",
      );
    }
    if (outbound.riders.isEmpty) {
      throw const ReturnTripException('There are no riders to invite yet.');
    }
    if (!departureTime.isAfter(outbound.departureTime)) {
      throw ReturnTripException(
        'Pick a time after the outbound trip '
        '(${DateTimeFormatter.timeOf(outbound.departureTime)}).',
      );
    }
    if (_byOutbound.containsKey(outbound.id)) {
      throw const ReturnTripException(
        'A return trip was already sent for this ride.',
      );
    }

    final String? riderGroupId =
        DriverRideGroupMockData.linkedRiderGroups[outbound.id];
    final ReturnTrip trip = ReturnTrip(
      id: 'return_${outbound.id}',
      outboundGroupId: outbound.id,
      riderGroupId: riderGroupId,
      // الاتجاه معكوس: من نهاية الذهاب لبدايته
      origin: outbound.destination,
      destination: outbound.origin,
      departureTime: departureTime,
      sentAt: ReturnTripClock.now(),
      totalSeats: outbound.totalSeats,
      invitees: [
        for (final rider in outbound.riders)
          ReturnInvitee(id: rider.id, name: rider.name),
        // في الداتا التجريبية المستخدم الحالي (كراكب) موجود في نسخة الراكب بس؛
        // مع الـ backend الاتنين نفس قائمة الركاب
        ?_currentUserIn(riderGroupId),
      ],
    );
    _byOutbound[outbound.id] = trip;

    // سؤال واحد بس لكل طالب (مفيش تكرار)، والإشعار بيفتح شاشة الرد
    // TODO: connect to updated backend (push notification حقيقي لكل طالب)
    MockNotificationRepository.add(
      AppNotification(
        id: 'n_return_offer_${outbound.id}_${trip.sentAt.microsecondsSinceEpoch}',
        type: NotificationType.returnTripOffer,
        audience: NotificationAudience.rider,
        title: 'Going back? Reply in 5 min',
        body:
            'Return trip ${trip.routeText} at '
            '${DateTimeFormatter.timeOf(departureTime)}. '
            "No reply in 5 minutes means you're not returning.",
        createdAt: trip.sentAt,
        isUrgent: true, // الكارت الأخضر الغامق عشان الوقت محدود
        groupId: riderGroupId,
      ),
    );
    return trip;
  }

  @override
  Future<ReturnTrip> respond({
    required String returnTripId,
    required String riderId,
    required bool going,
  }) async {
    // TODO: connect to updated backend
    // (مثلًا POST /returns/{id}/response؛ السيرفر هو اللي يحكم لو المهلة خلصت
    // ويحجز المقعد، والسواق يشوف الردود من غير إشعار لكل رد)
    await Future.delayed(_delay);
    final ReturnTrip trip = _find(returnTripId);
    final DateTime now = ReturnTripClock.now();
    _requireInvited(trip, riderId);
    if (!trip.isOpenAt(now)) {
      throw const ReturnTripException(
        "Time's up. The 5 minutes to reply have passed.",
      );
    }
    if (trip.statusOf(riderId, now) != ReturnRiderStatus.waiting) {
      throw const ReturnTripException('You already replied to this return trip.');
    }
    if (going && trip.seatsLeft == 0) {
      throw const ReturnTripException('The return trip is already full.');
    }
    return _save(
      trip.withResponse(
        riderId,
        going ? ReturnResponse.going : ReturnResponse.notReturning,
      ),
    );
  }

  @override
  Future<ReturnTrip> joinReturn({
    required String returnTripId,
    required String riderId,
  }) async {
    // TODO: connect to updated backend
    // (مثلًا POST /returns/{id}/join؛ حجز المقعد على السيرفر عشان مقعدين ميتحجزوش لنفس الحد)
    await Future.delayed(_delay);
    final ReturnTrip trip = _find(returnTripId);
    final DateTime now = ReturnTripClock.now();
    _requireInvited(trip, riderId);
    if (!trip.canJoinLate(riderId, now)) {
      throw ReturnTripException(
        trip.seatsLeft == 0
            ? 'The return trip is already full.'
            : "You can't join this return trip right now.",
      );
    }
    final ReturnTrip updated = _save(
      trip.withResponse(riderId, ReturnResponse.going),
    );

    // السواق يعرف إن حد انضم متأخر (نفس نوع "New rider joined" ← N06d)
    final String name = trip.invitees.firstWhere((r) => r.id == riderId).name;
    MockNotificationRepository.add(
      AppNotification(
        id: 'n_return_join_${trip.id}_${now.microsecondsSinceEpoch}',
        type: NotificationType.riderJoined,
        audience: NotificationAudience.driver,
        title: 'Rider joined your return trip',
        body:
            '$name joined your ${DateTimeFormatter.timeOf(trip.departureTime)} '
            'return trip. ${updated.goingCount} of ${updated.totalSeats} seats '
            'are booked.',
        createdAt: now,
        groupId: trip.outboundGroupId,
      ),
    );
    return updated;
  }

  // المستخدم الحالي كراكب في رحلته المربوطة (لو لسه ملغاش مقعده)
  static ReturnInvitee? _currentUserIn(String? riderGroupId) {
    if (riderGroupId == null) return null;
    final Map<String, dynamic>? group = RideGroupMockData.json
        .where((g) => g['id'] == riderGroupId)
        .firstOrNull;
    final Map<String, dynamic>? me = (group?['riders'] as List<dynamic>?)
        ?.cast<Map<String, dynamic>>()
        .where((r) => r['is_current_user'] == true)
        .firstOrNull;
    if (me == null) return null;
    final String id = me['id'] as String;
    if (TripStateStore.instance.removedRiderIdsOf(riderGroupId).contains(id)) {
      return null; // لغى مقعده في الذهاب ← مش مدعو للرجوع
    }
    return ReturnInvitee(id: id, name: me['name'] as String);
  }

  static ReturnTrip _find(String returnTripId) {
    final ReturnTrip? trip = _byOutbound.values
        .where((t) => t.id == returnTripId)
        .firstOrNull;
    if (trip == null) {
      throw const ReturnTripException("This return trip couldn't be found.");
    }
    return trip;
  }

  static void _requireInvited(ReturnTrip trip, String riderId) {
    if (!trip.isInvited(riderId)) {
      throw const ReturnTripException("You weren't on the outbound trip.");
    }
  }

  static ReturnTrip _save(ReturnTrip trip) =>
      _byOutbound[trip.outboundGroupId] = trip;

  /// مسح كل رحلات الرجوع (للاختبارات بس).
  @visibleForTesting
  static void reset() => _byOutbound.clear();
}
