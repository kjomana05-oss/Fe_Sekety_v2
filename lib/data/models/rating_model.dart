/// تقييم واحد: عدد النجوم (1–5) وتعليق اختياري.
/// بيُستخدم لتقييم الراكب للسواق (N04) وتقييم السواق لكل راكب (N04b).
class RatingModel {
  final int stars; // 0 = لسه مختارش (مسودة فاضية)
  final String comment;

  const RatingModel({this.stars = 0, this.comment = ''});

  static const int maxStars = 5;

  // اختار نجوم؟ (التعليق لوحده مش كفاية عشان يتبعت)
  bool get hasStars => stars > 0;

  // الكلمة اللي بتظهر في الشارة/تحت النجوم، مثل "Great"
  String get label => labelFor(stars);

  static String labelFor(int stars) => switch (stars) {
    1 => 'Poor',
    2 => 'Fair',
    3 => 'Good',
    4 => 'Great',
    5 => 'Excellent',
    _ => 'Not rated',
  };

  RatingModel copyWith({int? stars, String? comment}) => RatingModel(
    stars: stars ?? this.stars,
    comment: comment ?? this.comment,
  );

  // موديل ← JSON (شكل مقترح للـ backend)
  Map<String, dynamic> toJson() => {'stars': stars, 'comment': comment.trim()};
}
