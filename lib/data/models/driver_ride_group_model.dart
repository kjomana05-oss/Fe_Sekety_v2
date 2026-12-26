import 'package:fe_sekty/data/models/booked_rider_model.dart';
import 'package:fe_sekty/data/models/trip_status.dart';

/// حالة رحلة السواق (الشارة على الكارت في N06c).
enum DriverRideGroupStatus {
  today('Today'), // شارة خضرا غامقة + زرار "Open group"
  upcoming('Upcoming'), // شارة خضرا فاتحة + زرار "Details"
  inProgress('On the way'), // بعد "Start trip"
  completed('Completed'),
  cancelled('Cancelled');

  final String label; // النص اللي بيظهر في الشارة

  const DriverRideGroupStatus(this.label);

  // من نص الـ API ← enum؛ "in_progress" / "ongoing" ← inProgress، وأي قيمة مش معروفة upcoming
  static DriverRideGroupStatus fromJson(String? value) {
    if (value == 'in_progress' || value == 'ongoing') return inProgress;
    return DriverRideGroupStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => upcoming,
    );
  }

  // مرحلة الرحلة (today و upcoming الاتنين لسه مبدأتش)
  TripStatus get tripStatus => switch (this) {
    inProgress => TripStatus.inProgress,
    completed => TripStatus.completed,
    cancelled => TripStatus.cancelled,
    _ => TripStatus.upcoming,
  };

  // العكس: مرحلة محفوظة ← حالة الكارت (لو لسه مبدأتش بنسيب الحالة الأصلية)
  DriverRideGroupStatus withTripStatus(TripStatus trip) => switch (trip) {
    TripStatus.inProgress => inProgress,
    TripStatus.completed => completed,
    TripStatus.cancelled => cancelled, // "Cancelled" على الكارت في N06c
    TripStatus.upcoming => this,
  };
}

/// رحلة نشرها السواق ومعاها الطلاب اللي حجزوا فيها:
/// كارت في N06c · Ride groups (Driver)، وتفاصيلها في N06d · Group details.
// TODO(backend): مفاتيح الـ JSON snake_case زي باقي موديلاتنا؛ لازم تتأكد مع الـ backend.
class DriverRideGroupModel {
  final String id;
  final DateTime departureTime; // ميعاد الرحلة (التاريخ + الوقت)
  final String origin; // مثل "Nasr City"
  final String destination; // مثل "Cairo Univ."
  final String pickupPoint; // نقطة التجمع، مثل "Makram Ebeid"
  final DriverRideGroupStatus status;
  final int totalSeats; // عدد المقاعد اللي السواق عرضها
  final List<BookedRiderModel> riders; // الطلاب اللي حجزوا

  const DriverRideGroupModel({
    required this.id,
    required this.departureTime,
    required this.origin,
    required this.destination,
    required this.pickupPoint,
    required this.status,
    required this.totalSeats,
    required this.riders,
  });

  // سطر المسار في الكارت، مثل "Nasr City → Cairo Univ."
  String get routeText => '$origin → $destination';

  // "3 riders" أو "1 rider"
  String get ridersCountText =>
      '${riders.length} ${riders.length == 1 ? 'rider' : 'riders'}';

  // ملخص الحجز، مثل "3 riders booked · 3/3 seats"
  String get bookingSummary =>
      '$ridersCountText booked · ${riders.length}/$totalSeats seats';

  // سطر تحت التاريخ في N06d، مثل "Makram Ebeid → Cairo Univ. · 3 riders"
  String get detailsSubtitle => '$pickupPoint → $destination · $ridersCountText';

  // رحلة النهارده بتفتح بـ "Open group"، والباقي "Details"
  bool get isToday => status == DriverRideGroupStatus.today;

  // نسخة بنفس البيانات مع حالة جديدة (بعد Start trip / End trip)
  DriverRideGroupModel copyWith({DriverRideGroupStatus? status}) =>
      DriverRideGroupModel(
        id: id,
        departureTime: departureTime,
        origin: origin,
        destination: destination,
        pickupPoint: pickupPoint,
        status: status ?? this.status,
        totalSeats: totalSeats,
        riders: riders,
      );

  // من رد الـ API ← موديل
  factory DriverRideGroupModel.fromJson(Map<String, dynamic> json) {
    return DriverRideGroupModel(
      id: json['id']?.toString() ?? '',
      departureTime: DateTime.parse(json['departure_time'] as String).toLocal(),
      origin: json['origin'] as String? ?? '',
      destination: json['destination'] as String? ?? '',
      pickupPoint: json['pickup_point'] as String? ?? '',
      status: DriverRideGroupStatus.fromJson(json['status'] as String?),
      totalSeats: (json['total_seats'] as num?)?.toInt() ?? 0,
      riders: [
        for (final rider in json['riders'] as List<dynamic>? ?? const [])
          BookedRiderModel.fromJson(rider as Map<String, dynamic>),
      ],
    );
  }

  // موديل ← JSON بنفس شكل رد الـ API
  Map<String, dynamic> toJson() => {
    'id': id,
    'departure_time': departureTime.toIso8601String(),
    'origin': origin,
    'destination': destination,
    'pickup_point': pickupPoint,
    'status': status.name,
    'total_seats': totalSeats,
    'riders': riders.map((rider) => rider.toJson()).toList(),
  };
}
