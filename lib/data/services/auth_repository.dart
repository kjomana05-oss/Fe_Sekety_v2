import 'package:fe_sekty/api/api_client.dart';
import 'package:fe_sekty/api/model/api_constants.dart';
import 'package:fe_sekty/data/models/user_profile_model.dart';
import 'package:fe_sekty/data/services/session_store.dart';
import 'package:fe_sekty/data/services/user_session.dart';
import 'package:fe_sekty/utils/helpers/validators.dart';
import 'package:flutter/foundation.dart';

/// يرميه [AuthRepository] برسالة يمكن عرضها للمستخدم كما هي.
class AuthException implements Exception {
  final String message; // رسالة الخطأ الجاهزة للعرض

  const AuthException(this.message);

  @override
  String toString() => message;
}

/// عمليات الحساب التي تستخدمها شاشات الـ auth (05–10).
/// الشاشات تعتمد على هذه الـ interface فقط؛ الافتراضي حاليًا [MockAuthRepository].
abstract interface class AuthRepository {
  // إنشاء حساب جديد.
  Future<void> register({
    required String firstName,
    required String lastName,
    required String phone, // 10 أرقام، بدون +20
    required String email,
    required String password,
  });

  // تسجيل الدخول.
  Future<void> signIn({required String email, required String password});

  /// يرسل كودًا لمرة واحدة إلى [email] لاستعادة كلمة المرور.
  Future<void> sendResetCode(String email);

  /// يتحقق من الكود الذي كتبه المستخدم.
  Future<void> verifyResetCode({required String email, required String code});

  // تعيين كلمة المرور الجديدة.
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  });
}

/// الـ repository اللي الشاشات بتستخدمه افتراضيًا: mock أو الـ API حسب USE_MOCK_API.
const AuthRepository defaultAuthRepository =
    ApiConstants.useMockData ? MockAuthRepository() : HttpAuthRepository();

/// backend تجريبي: ينتظر لحظة ثم ينجح، حتى تظهر حالات التحميل.
/// أي كود من 5 أرقام مقبول. بعد التسجيل أو الدخول المستخدم بيتحط في
/// [SessionStore] عشان Profile وباقي الشاشات يعرضوا بياناته الحقيقية.
class MockAuthRepository implements AuthRepository {
  const MockAuthRepository();

  static const Duration _delay = Duration(milliseconds: 900); // مدة الانتظار

  // الحسابات اللي اتعملت في الجلسة دي (الإيميل ← بياناته) عشان Sign in يلاقيها
  static final Map<String, UserProfile> _accounts = {};

  // TODO: connect to updated backend
  // (الـ backend يرجّع المستخدم الجديد بالـ id بتاعه، ونحطه في SessionStore)
  @override
  Future<void> register({
    required String firstName,
    required String lastName,
    required String phone,
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(_delay);
    final UserProfile user = UserProfile(
      id: 'user_${email.toLowerCase()}',
      firstName: firstName.trim(),
      lastName: lastName.trim(),
      email: email.trim(),
      phone: phone.trim(), // 10 أرقام من غير +20 (زي خانة Create account)
    );
    _accounts[user.email.toLowerCase()] = user;
    SessionStore.instance.start(user);
  }

  // TODO: connect to updated backend
  // (الـ backend يرجّع بيانات المستخدم مع التوكن بدل ما نبنيها هنا)
  @override
  Future<void> signIn({required String email, required String password}) async {
    await Future<void>.delayed(_delay);
    final String key = email.trim().toLowerCase();
    // حساب اتعمل في الجلسة دي ← بياناته؛ وإلا بنبني الاسم من الإيميل نفسه
    // (مثل youssef.hassan@… ← "Youssef Hassan") والتليفون فاضي لحد ما يكتبه
    SessionStore.instance.start(_accounts[key] ?? _userFromEmail(email.trim()));
  }

  // "youssef.hassan@uni.edu.eg" ← Youssef Hassan (الاسم بس، من غير أرقام)
  static UserProfile _userFromEmail(String email) {
    final List<String> parts = email
        .split('@')
        .first
        .split(RegExp(r'[._\-+0-9]+'))
        .where((part) => part.isNotEmpty)
        .map((part) => part[0].toUpperCase() + part.substring(1).toLowerCase())
        .toList();
    return UserProfile(
      id: 'user_${email.toLowerCase()}',
      firstName: parts.isEmpty ? 'Student' : parts.first,
      lastName: parts.length > 1 ? parts.sublist(1).join(' ') : '',
      email: email,
      phone: '',
    );
  }

  /// مسح الحسابات المحفوظة (للاختبارات بس).
  @visibleForTesting
  static void reset() => _accounts.clear();

  // TODO: connect to updated backend
  @override
  Future<void> sendResetCode(String email) => Future<void>.delayed(_delay);

  // TODO: connect to updated backend
  @override
  Future<void> verifyResetCode({required String email, required String code}) =>
      Future<void>.delayed(_delay);

  // TODO: connect to updated backend
  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) => Future<void>.delayed(_delay);
}

/// التنفيذ الحقيقي على الباك (/api/mobile/v1 + /connect/token).
class HttpAuthRepository implements AuthRepository {
  const HttpAuthRepository();

  // أي خطأ من الـ API بيتحول لـ AuthException عشان الشاشات تعرضه زي ما هو.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on ApiException catch (e) {
      throw AuthException(e.message);
    }
  }

  @override
  Future<void> register({
    required String firstName,
    required String lastName,
    required String phone,
    required String email,
    required String password,
  }) => _guard(() async {
    await ApiClient.post('/auth/register', body: {
      'firstName': firstName,
      'lastName': lastName,
      'phone': phone,
      'email': email,
      'password': password,
    });
    // الحساب بيتفعل على طول، فبندخل بيه عشان ناخد التوكن.
    await _signIn(email, password);
  });

  @override
  Future<void> signIn({required String email, required String password}) =>
      _guard(() => _signIn(email, password));

  Future<void> _signIn(String email, String password) async {
    final dynamic token = await ApiClient.postForm(ApiConstants.tokenUrl, {
      'grant_type': 'password',
      'client_id': ApiConstants.clientId,
      'scope': ApiConstants.scope,
      'username': email.trim(),
      'password': password,
    });
    UserSession.setTokens(
      accessToken: token['access_token'] as String,
      refreshToken: token['refresh_token'] as String?,
    );
    // الجامعة الحقيقية من حساب المستخدم (بدل التخمين من الإيميل).
    final dynamic me = await ApiClient.get('/profile/me');
    UserSession.setUniversityName(me['universityName'] as String?);
    // نفس المستخدم في الجلسة المشتركة عشان Profile يعرض بياناته الحقيقية
    // (التليفون جاي بـ +20، والتطبيق بيخزنه 10 أرقام)
    SessionStore.instance.start(
      UserProfile(
        id: me['id']?.toString() ?? '',
        firstName: me['name'] as String? ?? '',
        lastName: me['surname'] as String? ?? '',
        email: me['email'] as String? ?? email.trim(),
        phone: Validators.normalizeEgyptianPhone(me['phone'] as String? ?? ''),
      ),
    );
  }

  @override
  Future<void> sendResetCode(String email) =>
      _guard(() => ApiClient.post('/auth/password/forgot', body: {'email': email}));

  @override
  Future<void> verifyResetCode({required String email, required String code}) =>
      _guard(() => ApiClient.post('/auth/password/verify-code', body: {'email': email, 'code': code}));

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) => _guard(() => ApiClient.post('/auth/password/reset', body: {
    'email': email,
    'code': code,
    'newPassword': newPassword,
  }));
}

/// بيانات تُنقل من "Enter the code" (08) إلى "Change password" (09).
class PasswordResetArgs {
  final String email;
  final String code; // الكود الذي تم التحقق منه

  const PasswordResetArgs({required this.email, required this.code});
}
