/// بيانات المستخدم الحالي في شاشة Profile.
/// الاسم والإيميل للقراءة بس (متأكد منهم بإيميل الجامعة)، والتليفون والصورة
/// بس اللي المستخدم يقدر يغيّرهم.
class UserProfile {
  final String id;
  final String firstName;
  final String lastName;
  final String email; // إيميل الجامعة (مثل name@uni.edu.eg)
  final String phone; // 10 أرقام من غير +20 ولا الصفر (مثل "1000000000")
  final String? photoUrl; // null ← بنعرض الحروف الأولى

  const UserProfile({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    this.photoUrl,
  });

  // "Youssef Hassan"
  String get fullName => '$firstName $lastName'.trim();

  // "YH" للدايرة لما مفيش صورة
  String get initials {
    String first(String text) =>
        text.trim().isEmpty ? '' : text.trim()[0].toUpperCase();
    final String letters = first(firstName) + first(lastName);
    return letters.isEmpty ? '?' : letters;
  }

  // "010 0000 0000" (الشكل المحلي المعتاد)
  String get formattedPhone => formatPhone(phone);

  /// 10 أرقام ← "0XX XXXX XXXX"؛ أي شكل تاني بيرجع زي ما هو.
  static String formatPhone(String digits) {
    if (digits.length != 10) return digits;
    return '0${digits.substring(0, 2)} ${digits.substring(2, 6)} '
        '${digits.substring(6)}';
  }

  UserProfile copyWith({String? phone, String? photoUrl}) => UserProfile(
    id: id,
    firstName: firstName,
    lastName: lastName,
    email: email,
    phone: phone ?? this.phone,
    photoUrl: photoUrl ?? this.photoUrl,
  );

  // من رد الـ API ← موديل
  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    id: json['id']?.toString() ?? '',
    firstName: json['first_name'] as String? ?? '',
    lastName: json['last_name'] as String? ?? '',
    email: json['email'] as String? ?? '',
    phone: json['phone'] as String? ?? '',
    photoUrl: json['photo_url'] as String?,
  );

  // موديل ← JSON بنفس مفاتيح الـ API
  Map<String, dynamic> toJson() => {
    'id': id,
    'first_name': firstName,
    'last_name': lastName,
    'email': email,
    'phone': phone,
    'photo_url': photoUrl,
  };
}
