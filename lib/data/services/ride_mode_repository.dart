import 'package:shared_preferences/shared_preferences.dart';

/// طريقة الركوب اللي المستخدم اختارها في Home: يدوّر على رحلة ولا يعمل رحلة.
enum RideMode {
  join, // "Join a ride" (طالب)
  create; // "Create a ride" (سواق)

  // من النص المحفوظ ← enum؛ أي قيمة ناقصة أو غريبة ترجع join (الافتراضي)
  static RideMode fromName(String? name) => RideMode.values.firstWhere(
    (mode) => mode.name == name,
    orElse: () => RideMode.join,
  );
}

/// بيحفظ آخر اختيار للمستخدم (join / create) على الجهاز عشان يفضل متلوّن
/// بالأخضر بعد الرجوع لـ Home أو بعد ما التطبيق يتقفل ويتفتح تاني.
abstract interface class RideModeRepository {
  // نقطة الربط الوحيدة: الشاشات بتستخدم instance بس، فتغيير طريقة الحفظ
  // (مثلًا حفظها في حساب المستخدم على الـ backend) بيتم من هنا.
  static const RideModeRepository instance = SharedPrefsRideModeRepository();

  /// آخر قيمة معروفة فورًا من غير انتظار (join لو لسه متقراش حاجة).
  /// Home بتبدأ بيها عشان الكارت الصح يظهر أخضر من أول frame من غير وميض.
  RideMode get cachedMode;

  /// بيقرا القيمة المحفوظة من الجهاز (ويحدّث cachedMode).
  Future<RideMode> loadMode();

  /// بيحفظ الاختيار الجديد على الجهاز.
  Future<void> saveMode(RideMode mode);
}

/// تنفيذ بـ SharedPreferences (تخزين key/value بسيط على الجهاز).
class SharedPrefsRideModeRepository implements RideModeRepository {
  const SharedPrefsRideModeRepository();

  static const String _key = 'home_ride_mode'; // اسم المفتاح في التخزين

  // نسخة في الذاكرة من آخر قيمة؛ static عشان كل الشاشات تشوف نفس القيمة
  static RideMode? _cache;

  @override
  RideMode get cachedMode => _cache ?? RideMode.join;

  @override
  Future<RideMode> loadMode() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      _cache = RideMode.fromName(prefs.getString(_key));
    } catch (_) {
      // لو التخزين فشل لأي سبب: نكمّل بالقيمة الحالية بدل ما التطبيق يقع
      _cache ??= RideMode.join;
    }
    return cachedMode;
  }

  @override
  Future<void> saveMode(RideMode mode) async {
    _cache = mode; // الذاكرة الأول، عشان أي شاشة تتبني بعد كده تاخد القيمة الجديدة
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, mode.name);
    } catch (_) {
      // فشل الحفظ على الجهاز مش هيوقف المستخدم؛ الاختيار فاضل في الجلسة دي
    }
  }
}
