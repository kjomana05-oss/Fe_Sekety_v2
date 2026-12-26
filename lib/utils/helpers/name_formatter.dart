/// دوال مساعدة لعرض أسماء الأشخاص.
abstract final class NameFormatter {
  /// أول حرف من أول كلمتين في الاسم، مثل "Karim S." ← "KS".
  static String initials(String name) {
    final List<String> words = name
        .trim()
        .split(RegExp(r'\s+')) // تقسيم الاسم على المسافات
        .map((word) => word.replaceAll(RegExp(r'[^\p{L}]', unicode: true), ''))
        .where((word) => word.isNotEmpty) // تجاهل النقط والرموز
        .toList();
    if (words.isEmpty) return '?'; // اسم فاضي ← علامة استفهام بدل دائرة فاضية
    return words.take(2).map((word) => word[0].toUpperCase()).join();
  }
}
