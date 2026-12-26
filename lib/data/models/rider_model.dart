import 'package:fe_sekty/utils/helpers/name_formatter.dart';

/// راكب في رحلة المجموعة (صف في قسم "On this ride").
class RiderModel {
  final String id;
  final String name; // مثل "Laila F."
  final String pickupPoint; // مكان ركوبه، مثل "Makram Ebeid"
  final DateTime pickupTime; // ميعاد ركوبه
  final bool isCurrentUser; // true = المستخدم الحالي (بيتعرض "You")

  const RiderModel({
    required this.id,
    required this.name,
    required this.pickupPoint,
    required this.pickupTime,
    this.isCurrentUser = false,
  });

  // الأحرف الأولى للأفاتار، مثل "LF"
  String get initials => NameFormatter.initials(name);

  // الاسم اللي بيظهر: "You" للمستخدم الحالي، وغير كده اسم الراكب
  String get displayName => isCurrentUser ? 'You' : name;

  // من رد الـ API ← موديل
  factory RiderModel.fromJson(Map<String, dynamic> json) {
    return RiderModel(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String? ?? '',
      pickupPoint: json['pickup_point'] as String? ?? '',
      // الوقت بصيغة ISO 8601؛ toLocal عشان لو جه بتوقيت UTC يتعرض بتوقيت الجهاز
      pickupTime: DateTime.parse(json['pickup_time'] as String).toLocal(),
      isCurrentUser: json['is_current_user'] as bool? ?? false,
    );
  }

  // موديل ← JSON بنفس مفاتيح الـ API
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'pickup_point': pickupPoint,
    'pickup_time': pickupTime.toIso8601String(),
    'is_current_user': isCurrentUser,
  };
}
