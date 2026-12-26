/// مراحل الرحلة نفسها: upcoming ← inProgress ← completed.
/// السواق بيحركها ("Start trip" ثم "End trip")، والراكب بيشوف نتيجتها.
/// وقبل ما تبدأ السواق يقدر يلغيها: upcoming ← cancelled.
enum TripStatus {
  upcoming,
  inProgress,
  completed,
  cancelled; // السواق لغى الرحلة قبل ما تبدأ (مرحلة نهائية)

  // الإلغاء (مقعد أو رحلة) مسموح بس قبل ما الرحلة تبدأ
  bool get canCancel => this == upcoming;

  // من نص الـ API ← enum؛ بيقبل "in_progress" و "ongoing" كمان، وأي قيمة تانية upcoming
  static TripStatus fromJson(String? value) => switch (value) {
    'inProgress' || 'in_progress' || 'ongoing' => inProgress,
    'completed' => completed,
    'cancelled' || 'canceled' => cancelled,
    _ => upcoming,
  };
}

/// إلغاء المقعد أو الرحلة اترفض (مثلًا الرحلة بدأت خلاص)؛ [message] بتتعرض للمستخدم.
class TripCancellationException implements Exception {
  final String message;

  const TripCancellationException(this.message);

  @override
  String toString() => message;
}
