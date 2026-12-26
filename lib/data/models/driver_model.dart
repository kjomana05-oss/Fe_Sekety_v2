import 'package:fe_sekty/utils/helpers/name_formatter.dart';

/// سائق رحلة المجموعة (كارت "YOUR DRIVER" في شاشة Group details).
class DriverModel {
  final String id;
  final String name; // مثل "Karim S."
  final String carModel; // مثل "Kia Cerato"
  final String carColor; // مثل "White"
  final String plateNumber; // مثل "ABC 482"
  final String phoneNumber; // بيتعرض كنص بس (من غير زرار اتصال)

  const DriverModel({
    required this.id,
    required this.name,
    required this.carModel,
    required this.carColor,
    required this.plateNumber,
    required this.phoneNumber,
  });

  // الأحرف الأولى للأفاتار، مثل "KS"
  String get initials => NameFormatter.initials(name);

  // سطر العربية زي التصميم: "Kia Cerato · White · ABC 482"
  String get carDescription => [carModel, carColor, plateNumber]
      .where((part) => part.isNotEmpty) // تخطي أي جزء فاضي
      .join(' · ');

  // من رد الـ API ← موديل (أي مفتاح ناقص بيبقى نص فاضي بدل crash)
  factory DriverModel.fromJson(Map<String, dynamic> json) {
    return DriverModel(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String? ?? '',
      carModel: json['car_model'] as String? ?? '',
      carColor: json['car_color'] as String? ?? '',
      plateNumber: json['plate_number'] as String? ?? '',
      phoneNumber: json['phone_number'] as String? ?? '',
    );
  }

  // موديل ← JSON بنفس مفاتيح الـ API
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'car_model': carModel,
    'car_color': carColor,
    'plate_number': plateNumber,
    'phone_number': phoneNumber,
  };
}
