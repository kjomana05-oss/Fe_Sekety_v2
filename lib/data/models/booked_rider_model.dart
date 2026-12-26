import 'package:fe_sekty/utils/helpers/name_formatter.dart';

/// طالب حاجز مقعد في رحلة السواق (صف في قسم "Riders" في N06d).
class BookedRiderModel {
  final String id;
  final String name; // مثل "Omar K."
  final DateTime pickupTime; // ميعاد ركوبه، مثل 8:02 AM
  final String pickupPoint; // مكان ركوبه، مثل "Makram Ebeid" (بيظهر في شاشة التقييم)
  final String phoneNumber; // بيتعرض كنص، والضغط عليه بينسخه
  final bool isOnBoard; // true = السواق علّم إنه ركب

  const BookedRiderModel({
    required this.id,
    required this.name,
    required this.pickupTime,
    this.pickupPoint = '',
    this.phoneNumber = '',
    this.isOnBoard = false,
  });

  // الأحرف الأولى للأفاتار، مثل "OK"
  String get initials => NameFormatter.initials(name);

  // الرقم مقسّم عشان يتقري بسهولة: "01012345678" ← "010 1234 5678".
  // أي شكل تاني (مثلًا بـ +20) بيتعرض زي ما هو
  String get formattedPhone {
    final String digits = phoneNumber.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 11 && digits.startsWith('0')) {
      return '${digits.substring(0, 3)} ${digits.substring(3, 7)} '
          '${digits.substring(7)}';
    }
    return phoneNumber.trim();
  }

  // نسخة بنفس البيانات مع تغيير حالة الركوب (الموديل نفسه مبيتغيرش)
  BookedRiderModel copyWith({bool? isOnBoard}) => BookedRiderModel(
    id: id,
    name: name,
    pickupTime: pickupTime,
    pickupPoint: pickupPoint,
    phoneNumber: phoneNumber,
    isOnBoard: isOnBoard ?? this.isOnBoard,
  );

  // من رد الـ API ← موديل
  factory BookedRiderModel.fromJson(Map<String, dynamic> json) {
    return BookedRiderModel(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String? ?? '',
      // الوقت بصيغة ISO 8601؛ toLocal عشان يتعرض بتوقيت الجهاز
      pickupTime: DateTime.parse(json['pickup_time'] as String).toLocal(),
      pickupPoint: json['pickup_point'] as String? ?? '',
      phoneNumber: json['phone_number'] as String? ?? '',
      isOnBoard: json['is_on_board'] as bool? ?? false,
    );
  }

  // موديل ← JSON بنفس مفاتيح الـ API
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'pickup_time': pickupTime.toIso8601String(),
    'pickup_point': pickupPoint,
    'phone_number': phoneNumber,
    'is_on_board': isOnBoard,
  };
}
