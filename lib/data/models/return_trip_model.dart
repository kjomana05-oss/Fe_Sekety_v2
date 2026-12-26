// رحلة الرجوع: السواق بيعكس اتجاه رحلة الذهاب (مثلًا Cairo Univ. → Nasr City)،
// وطلاب رحلة الذهاب بيوصلهم سؤال "راجعين؟" وقدامهم 5 دقايق يردوا.
// رحلة الذهاب نفسها مبتتغيرش خالص (تاريخها وركابها زي ما هم).

/// مدة الرد على سؤال الرجوع لكل طالب.
const Duration returnResponseWindow = Duration(minutes: 5);

/// الساعة اللي حسابات المهلة بتعتمد عليها (بتتبدل في الاختبارات).
// TODO: connect to updated backend
// (مزامنة الوقت مع السيرفر: المهلة الحقيقية بيحسبها الـ backend من sent_at بتاعه
// عشان ساعة الموبايل لو متأخرة أو متقدمة متأثرش على العد التنازلي)
abstract final class ReturnTripClock {
  static DateTime Function() now = DateTime.now;
}

/// رد الطالب نفسه.
enum ReturnResponse {
  going, // "Going back" ← مقعده في الرجوع محجوز
  notReturning; // "Not returning"

  static ReturnResponse? fromJson(String? value) => switch (value) {
    'going' => going,
    'not_returning' => notReturning,
    _ => null, // لسه مردّش
  };

  String get jsonValue => this == going ? 'going' : 'not_returning';
}

/// حالة الطالب في رحلة الرجوع (بتتحسب من الرد + الوقت).
enum ReturnRiderStatus {
  waiting('Waiting'), // المهلة لسه شغالة ومردّش
  going('Going back'),
  notReturning('Not returning'),
  expired('No reply'); // المهلة خلصت من غير رد ← معتبر مش راجع

  final String label; // النص اللي بيظهر في الشارة

  const ReturnRiderStatus(this.label);
}

/// طالب اتبعتله سؤال الرجوع.
class ReturnInvitee {
  final String id;
  final String name; // مثل "Omar K."

  const ReturnInvitee({required this.id, required this.name});

  factory ReturnInvitee.fromJson(Map<String, dynamic> json) => ReturnInvitee(
    id: json['id']?.toString() ?? '',
    name: json['name'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}

/// يرميه الـ repository برسالة جاهزة للعرض (المهلة خلصت، الرحلة مليانة، ...).
class ReturnTripException implements Exception {
  final String message;

  const ReturnTripException(this.message);

  @override
  String toString() => message;
}

// TODO(backend): مفاتيح الـ JSON snake_case زي باقي موديلاتنا؛ لازم تتأكد مع الـ backend.
class ReturnTrip {
  final String id;
  final String outboundGroupId; // رحلة الذهاب عند السواق (N06c / N06d)
  final String? riderGroupId; // نفس الرحلة عند الراكب (N09 / N10) لو معروفة
  final String origin; // بداية الرجوع = نهاية الذهاب، مثل "Cairo Univ."
  final String destination; // نهاية الرجوع = بداية الذهاب، مثل "Nasr City"
  final DateTime departureTime; // ميعاد الرجوع
  final DateTime sentAt; // إمتى السؤال اتبعت (بداية الـ 5 دقايق)
  final int totalSeats;
  final List<ReturnInvitee> invitees; // طلاب رحلة الذهاب
  final Map<String, ReturnResponse> responses; // riderId ← رده (اللي ردوا بس)

  const ReturnTrip({
    required this.id,
    required this.outboundGroupId,
    this.riderGroupId,
    required this.origin,
    required this.destination,
    required this.departureTime,
    required this.sentAt,
    required this.totalSeats,
    required this.invitees,
    this.responses = const {},
  });

  // "Cairo Univ. → Nasr City"
  String get routeText => '$origin → $destination';

  // آخر لحظة للرد
  DateTime get deadline => sentAt.add(returnResponseWindow);

  bool isOpenAt(DateTime now) => now.isBefore(deadline);

  // الوقت الباقي على قفل المهلة (صفر بعد ما تخلص)
  Duration remainingAt(DateTime now) =>
      isOpenAt(now) ? deadline.difference(now) : Duration.zero;

  bool isInvited(String riderId) => invitees.any((r) => r.id == riderId);

  // الحالة = الرد لو موجود؛ وإلا "Waiting" جوه المهلة و"No reply" بعدها
  ReturnRiderStatus statusOf(String riderId, DateTime now) =>
      switch (responses[riderId]) {
        ReturnResponse.going => ReturnRiderStatus.going,
        ReturnResponse.notReturning => ReturnRiderStatus.notReturning,
        null => isOpenAt(now) ? ReturnRiderStatus.waiting : ReturnRiderStatus.expired,
      };

  int get goingCount =>
      responses.values.where((r) => r == ReturnResponse.going).length;

  int get seatsLeft => (totalSeats - goingCount).clamp(0, totalSeats);

  // عدد اللي لسه مستنيين ردهم (جوه المهلة بس)
  int waitingCountAt(DateTime now) => invitees
      .where((r) => statusOf(r.id, now) == ReturnRiderStatus.waiting)
      .length;

  // "Join return" المتأخر: رفض أو المهلة خلصت، وفيه مقاعد، والرجوع لسه مطلعش
  bool canJoinLate(String riderId, DateTime now) {
    final ReturnRiderStatus status = statusOf(riderId, now);
    return (status == ReturnRiderStatus.notReturning ||
            status == ReturnRiderStatus.expired) &&
        seatsLeft > 0 &&
        now.isBefore(departureTime);
  }

  ReturnTrip withResponse(String riderId, ReturnResponse response) => ReturnTrip(
    id: id,
    outboundGroupId: outboundGroupId,
    riderGroupId: riderGroupId,
    origin: origin,
    destination: destination,
    departureTime: departureTime,
    sentAt: sentAt,
    totalSeats: totalSeats,
    invitees: invitees,
    responses: {...responses, riderId: response},
  );

  // من رد الـ API ← موديل
  factory ReturnTrip.fromJson(Map<String, dynamic> json) => ReturnTrip(
    id: json['id']?.toString() ?? '',
    outboundGroupId: json['outbound_group_id']?.toString() ?? '',
    riderGroupId: json['rider_group_id'] as String?,
    origin: json['origin'] as String? ?? '',
    destination: json['destination'] as String? ?? '',
    departureTime: DateTime.parse(json['departure_time'] as String).toLocal(),
    sentAt: DateTime.parse(json['sent_at'] as String).toLocal(),
    totalSeats: (json['total_seats'] as num?)?.toInt() ?? 0,
    invitees: [
      for (final rider in json['invitees'] as List<dynamic>? ?? const [])
        ReturnInvitee.fromJson(rider as Map<String, dynamic>),
    ],
    responses: {
      for (final MapEntry<String, dynamic> entry
          in (json['responses'] as Map<String, dynamic>? ?? const {}).entries)
        // الردود المش معروفة بتتشال (null = لسه مردّش)
        entry.key: ?ReturnResponse.fromJson(entry.value as String?),
    },
  );

  // موديل ← JSON بنفس مفاتيح الـ API
  Map<String, dynamic> toJson() => {
    'id': id,
    'outbound_group_id': outboundGroupId,
    'rider_group_id': riderGroupId,
    'origin': origin,
    'destination': destination,
    'departure_time': departureTime.toIso8601String(),
    'sent_at': sentAt.toIso8601String(),
    'total_seats': totalSeats,
    'invitees': invitees.map((r) => r.toJson()).toList(),
    'responses': {
      for (final entry in responses.entries) entry.key: entry.value.jsonValue,
    },
  };
}
