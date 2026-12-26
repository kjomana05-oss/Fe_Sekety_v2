import 'package:fe_sekty/data/models/user_profile_model.dart';
import 'package:flutter/foundation.dart';

/// المستخدم اللي عامل تسجيل دخول دلوقتي (في الذاكرة بس، بيتمسح لما التطبيق يتقفل).
/// Sign in / Create account بيملوه، وأي شاشة (زي Profile) بتقرا منه أو تسمع له،
/// فأي تعديل (زي رقم التليفون) بيبان في كل التابات على طول.
// TODO: connect to updated backend
// (الـ backend يرجّع بيانات المستخدم مع التوكن، والـ store ده يبقى cache للجلسة)
class SessionStore {
  SessionStore._();

  // نسخة واحدة مشتركة في التطبيق كله
  static final SessionStore instance = SessionStore._();

  final ValueNotifier<UserProfile?> _currentUser = ValueNotifier(null);

  /// المستخدم الحالي (null = مفيش تسجيل دخول)؛ الشاشات تقدر تسمع له.
  ValueListenable<UserProfile?> get currentUser => _currentUser;

  UserProfile? get user => _currentUser.value;

  bool get isSignedIn => _currentUser.value != null;

  /// بداية الجلسة بعد Sign in أو Create account.
  void start(UserProfile user) => _currentUser.value = user;

  /// تحديث بيانات المستخدم الحالي (رقم التليفون أو الصورة).
  void update(UserProfile Function(UserProfile user) change) {
    final UserProfile? user = _currentUser.value;
    if (user != null) _currentUser.value = change(user);
  }

  void end() => _currentUser.value = null;

  /// مسح الجلسة (للاختبارات بس).
  @visibleForTesting
  void reset() => _currentUser.value = null;
}
