import 'package:fe_sekty/data/models/driver_model.dart';
import 'package:fe_sekty/data/models/location_model.dart';
import 'package:fe_sekty/data/models/rider_model.dart';
import 'package:fe_sekty/data/models/trip_status.dart';

/// حالة رحلة المجموعة (بتظهر كشارة على الكارت، مثل "Upcoming").
enum RideGroupStatus {
  upcoming('Upcoming'),
  inProgress('On the way'), // السواق بدأ الرحلة
  completed('Completed'),
  cancelled('Cancelled');

  final String label; // النص اللي بيظهر في الشارة

  const RideGroupStatus(this.label);

  // من نص الـ API (مثل "upcoming") ← enum؛ "in_progress" / "ongoing" ← inProgress،
  // وأي قيمة مش معروفة تبقى upcoming
  static RideGroupStatus fromJson(String? value) {
    if (value == 'in_progress' || value == 'ongoing') return inProgress;
    return RideGroupStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => upcoming,
    );
  }

  // مرحلة محفوظة ← حالة الكارت (لو لسه مبدأتش بنسيب الحالة الأصلية)
  RideGroupStatus withTripStatus(TripStatus trip) => switch (trip) {
    TripStatus.inProgress => inProgress,
    TripStatus.completed => completed,
    TripStatus.cancelled => cancelled, // السواق لغى الرحلة
    TripStatus.upcoming => this,
  };

  // العكس: حالة الكارت ← مرحلة الرحلة (عشان نعرف الإلغاء مسموح ولا لأ)
  TripStatus get tripStatus => switch (this) {
    inProgress => TripStatus.inProgress,
    completed => TripStatus.completed,
    cancelled => TripStatus.cancelled,
    upcoming => TripStatus.upcoming,
  };
}

/// رحلة مجموعة انضم لها المستخدم: كارت في N09 · Ride groups، وتفاصيلها في
/// N10 · Group details.
// TODO(backend): مفاتيح الـ JSON هنا snake_case زي RideModel؛ لازم تتأكد مع
// الـ backend (الموديل api/model/ride.dart بيستخدم camelCase).
class RideGroupModel {
  final String id;
  final DateTime pickupTime; // ميعاد ركوب المستخدم (التاريخ + الوقت)
  final String origin; // بداية المسار، مثل "Nasr City"
  final String destination; // نهاية المسار، مثل "Cairo Univ."
  final RideGroupStatus status;
  final DriverModel driver;
  final List<RiderModel> riders; // كل الركاب، والمستخدم الحالي منهم

  // مكان ركوب المستخدم
  final String pickupPoint; // اسم قصير، مثل "Makram Ebeid"
  final LocationModel pickupLocation; // العنوان الكامل + الإحداثيات للخريطة
  final String pickupNote; // وصف إضافي، مثل "In front of the main entrance"
  final int? walkMinutes; // دقايق المشي لنقطة الركوب (null = مش معروفة)

  const RideGroupModel({
    required this.id,
    required this.pickupTime,
    required this.origin,
    required this.destination,
    required this.status,
    required this.driver,
    required this.riders,
    required this.pickupPoint,
    required this.pickupLocation,
    this.pickupNote = '',
    this.walkMinutes,
  });

  // سطر المسار، مثل "Nasr City → Cairo Univ."
  String get routeText => '$origin → $destination';

  // الرحلة خلصت ← الراكب يقدر يقيّمها
  bool get isCompleted => status == RideGroupStatus.completed;

  // نسخة بنفس البيانات مع حالة جديدة (أو ركاب أقل بعد إلغاء مقعد)
  RideGroupModel copyWith({
    RideGroupStatus? status,
    List<RiderModel>? riders,
  }) => RideGroupModel(
    id: id,
    pickupTime: pickupTime,
    origin: origin,
    destination: destination,
    status: status ?? this.status,
    driver: driver,
    riders: riders ?? this.riders,
    pickupPoint: pickupPoint,
    pickupLocation: pickupLocation,
    pickupNote: pickupNote,
    walkMinutes: walkMinutes,
  );

  // ملخص المجموعة، مثل "Karim S. + 3 riders"
  String get membersSummary {
    final int count = riders.length;
    return '${driver.name} + $count ${count == 1 ? 'rider' : 'riders'}';
  }

  // من رد الـ API ← موديل (الأجزاء المتداخلة بتتحول بموديلاتها)
  factory RideGroupModel.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> pickup =
        json['pickup'] as Map<String, dynamic>? ?? const {};
    return RideGroupModel(
      id: json['id']?.toString() ?? '',
      pickupTime: DateTime.parse(json['pickup_time'] as String).toLocal(),
      origin: json['origin'] as String? ?? '',
      destination: json['destination'] as String? ?? '',
      status: RideGroupStatus.fromJson(json['status'] as String?),
      driver: DriverModel.fromJson(json['driver'] as Map<String, dynamic>),
      riders: [
        for (final rider in json['riders'] as List<dynamic>? ?? const [])
          RiderModel.fromJson(rider as Map<String, dynamic>),
      ],
      pickupPoint: pickup['name'] as String? ?? '',
      pickupLocation: LocationModel(
        address: pickup['address'] as String? ?? '',
        latitude: (pickup['latitude'] as num?)?.toDouble(),
        longitude: (pickup['longitude'] as num?)?.toDouble(),
      ),
      pickupNote: pickup['note'] as String? ?? '',
      walkMinutes: (pickup['walk_minutes'] as num?)?.toInt(),
    );
  }

  // موديل ← JSON بنفس شكل رد الـ API
  Map<String, dynamic> toJson() => {
    'id': id,
    'pickup_time': pickupTime.toIso8601String(),
    'origin': origin,
    'destination': destination,
    'status': status.name,
    'driver': driver.toJson(),
    'riders': riders.map((rider) => rider.toJson()).toList(),
    'pickup': {
      'name': pickupPoint,
      'address': pickupLocation.address,
      'latitude': pickupLocation.latitude,
      'longitude': pickupLocation.longitude,
      'note': pickupNote,
      'walk_minutes': walkMinutes,
    },
  };
}
