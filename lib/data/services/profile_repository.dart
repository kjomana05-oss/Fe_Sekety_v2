import 'package:fe_sekty/data/models/user_profile_model.dart';
import 'package:fe_sekty/data/services/car_media_picker.dart';
import 'package:fe_sekty/data/services/session_store.dart';

/// مفيش مستخدم عامل تسجيل دخول.
class NotSignedInException implements Exception {
  const NotSignedInException();
}

/// مصدر بيانات شاشة Profile. الشاشة بتعتمد على الـ interface دي بس، فاستبدال
/// الـ mock بالـ API الحقيقي بيتم من مكان واحد ([instance]).
abstract interface class ProfileRepository {
  // نقطة الربط الوحيدة: غيّر الـ instance هنا لما الـ API يجهز
  static const ProfileRepository instance = MockProfileRepository();

  /// بيانات المستخدم الحالي (الاسم والإيميل للقراءة بس).
  /// بترمي [NotSignedInException] لو مفيش تسجيل دخول.
  Future<UserProfile> getProfile();

  /// تغيير رقم التليفون؛ [phone] عشر أرقام من غير +20 (بعد التحقق).
  Future<UserProfile> updatePhone(String phone);

  /// رفع صورة جديدة للبروفايل.
  Future<UserProfile> updatePhoto(PickedMediaFile file);
}

/// بيقرا ويكتب في [SessionStore] (المستخدم اللي عمل Sign in / Create account)،
/// مع Future.delayed قصير عشان حالات التحميل تبان.
class MockProfileRepository implements ProfileRepository {
  const MockProfileRepository();

  static const Duration _delay = Duration(milliseconds: 500); // محاكاة زمن الشبكة

  SessionStore get _session => SessionStore.instance;

  UserProfile _requireUser() =>
      _session.user ?? (throw const NotSignedInException());

  @override
  Future<UserProfile> getProfile() async {
    // TODO: connect to updated backend
    // (مثلًا GET /me بتوكن المستخدم؛ الاسم والإيميل read-only ومتأكد منهم بإيميل الجامعة)
    await Future.delayed(_delay);
    return _requireUser();
  }

  @override
  Future<UserProfile> updatePhone(String phone) async {
    // TODO: connect to updated backend
    // (مثلًا PATCH /me/phone؛ ممكن الـ backend يطلب OTP على الرقم الجديد قبل ما يحفظه)
    // دلوقتي الرقم محفوظ في الجلسة بس (بيضيع لما التطبيق يتقفل) لحد ما السيرفر يحفظه دايمًا
    await Future.delayed(_delay);
    _requireUser();
    // الجلسة المشتركة ← الرقم الجديد بيبان في كل التابات
    _session.update((user) => user.copyWith(phone: phone));
    return _requireUser();
  }

  @override
  Future<UserProfile> updatePhoto(PickedMediaFile file) async {
    // TODO: connect to updated backend
    // (مثلًا POST /me/photo multipart؛ الرد فيه photo_url الجديد)
    // دلوقتي مسار الصورة في الجلسة بس؛ السيرفر هو اللي هيخزنها ويرجّع رابط دايم
    await Future.delayed(_delay);
    _requireUser();
    _session.update((user) => user.copyWith(photoUrl: file.path));
    return _requireUser();
  }
}
