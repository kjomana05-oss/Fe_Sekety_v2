/// دوال مساعدة صغيرة لتنسيق التاريخ والوقت (بدون الحاجة لمكتبة `intl`).
abstract final class DateTimeFormatter {
  static const List<String> _weekdays = [
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun', //
  ];
  static const List<String> _monthsShort = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const List<String> _monthsLong = [
    'January', 'February', 'March', 'April', 'May', 'June', //
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  /// يحذف جزء الوقت حتى يمكن مقارنة التواريخ / استخدامها كمفاتيح في map.
  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// اسم اليوم مختصرًا، مثل "Sun"
  static String weekdayShort(DateTime date) => _weekdays[date.weekday - 1];

  /// اسم الشهر مختصرًا، مثل "Dec"
  static String monthShort(DateTime date) => _monthsShort[date.month - 1];

  /// الشهر والسنة، مثل "December 2026"
  static String monthYear(DateTime date) =>
      '${_monthsLong[date.month - 1]} ${date.year}';

  /// اليوم والتاريخ، مثل "Sun 6 Dec"
  static String dayLabel(DateTime date) =>
      '${weekdayShort(date)} ${date.day} ${monthShort(date)}';

  /// الدقائق بعد منتصف الليل ← "8:00 AM".
  static String time(int minutesOfDay) {
    final int hour = minutesOfDay ~/ 60;
    final int minute = minutesOfDay % 60;
    final String period = hour < 12 ? 'AM' : 'PM';
    final int hour12 = hour % 12 == 0 ? 12 : hour % 12; // 0 و12 تُعرضان كـ 12
    return '$hour12:${minute.toString().padLeft(2, '0')} $period';
  }

  /// الوقت من DateTime، مثل "7:45 AM"
  static String timeOf(DateTime dateTime) =>
      time(dateTime.hour * 60 + dateTime.minute);

  /// اليوم والوقت مع بعض، مثل "Sun 6 Dec · 8:00 AM"
  static String dayAndTime(DateTime dateTime) =>
      '${dayLabel(dateTime)} · ${timeOf(dateTime)}';

  /// نفس اليوم؟ (للتقسيم TODAY / EARLIER)
  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// وقت الإشعار زي التصميم: النهارده "8:35 AM"، امبارح "Yesterday"،
  /// آخر أسبوع "Thu"، وأقدم من كده "6 Dec".
  static String relativeTime(DateTime dateTime, {DateTime? now}) {
    final DateTime today = dateOnly(now ?? DateTime.now());
    final int daysAgo = today.difference(dateOnly(dateTime)).inDays;
    if (daysAgo <= 0) return timeOf(dateTime);
    if (daysAgo == 1) return 'Yesterday';
    if (daysAgo < 7) return weekdayShort(dateTime);
    return '${dateTime.day} ${monthShort(dateTime)}';
  }

  /// تواريخ مرتبة ← "Sun 6, Tue 8, Thu 10 Dec".
  /// يُكتب الشهر مرة واحدة لكل مجموعة متتالية من نفس الشهر؛ وما يزيد عن
  /// [maxShown] يُختصر في "+N more".
  static String daysSummary(List<DateTime> sortedDates, {int maxShown = 4}) {
    final shown = sortedDates.take(maxShown).toList();
    final parts = <String>[];
    for (int i = 0; i < shown.length; i++) {
      final date = shown[i];
      final bool lastOfMonth = // آخر تاريخ في مجموعة الشهر ← نضيف اسم الشهر
          i == shown.length - 1 || shown[i + 1].month != date.month;
      parts.add(
        '${weekdayShort(date)} ${date.day}'
        '${lastOfMonth ? ' ${monthShort(date)}' : ''}',
      );
    }
    final int hidden = sortedDates.length - shown.length;
    return parts.join(', ') + (hidden > 0 ? ' +$hidden more' : '');
  }
}
