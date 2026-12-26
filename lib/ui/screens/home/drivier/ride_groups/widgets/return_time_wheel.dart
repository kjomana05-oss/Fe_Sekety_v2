import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/cupertino.dart'; // CupertinoPicker (جزء من Flutter، مش package)
import 'package:flutter/material.dart';

/// عجلات اختيار ميعاد الرجوع جوه الشيت: الساعة 1–12، الدقايق 00–59، و AM/PM.
/// اليوم ثابت (نفس يوم [initial])، وكل تغيير بيرجع DateTime كامل في [onChanged].
class ReturnTimeWheel extends StatefulWidget {
  final DateTime initial;
  final ValueChanged<DateTime> onChanged;
  final bool enabled; // بيتقفل أثناء الإرسال

  const ReturnTimeWheel({
    super.key,
    required this.initial,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  State<ReturnTimeWheel> createState() => _ReturnTimeWheelState();
}

class _ReturnTimeWheelState extends State<ReturnTimeWheel> {
  static const double _itemExtent = 40; // ارتفاع كل صف في العجلة

  // من 24 ساعة ← 12 ساعة (0 ← 12 AM، 13 ← 1 PM)
  late int _hour12 = widget.initial.hour % 12 == 0
      ? 12
      : widget.initial.hour % 12;
  late int _minute = widget.initial.minute;
  late bool _isPm = widget.initial.hour >= 12;

  late final FixedExtentScrollController _hourController =
      FixedExtentScrollController(initialItem: _hour12 - 1);
  late final FixedExtentScrollController _minuteController =
      FixedExtentScrollController(initialItem: _minute);
  late final FixedExtentScrollController _periodController =
      FixedExtentScrollController(initialItem: _isPm ? 1 : 0);

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    _periodController.dispose();
    super.dispose();
  }

  // الاختيار الحالي ← DateTime في نفس يوم رحلة الذهاب
  void _emit() {
    final DateTime day = widget.initial;
    final int hour24 = _hour12 % 12 + (_isPm ? 12 : 0);
    widget.onChanged(DateTime(day.year, day.month, day.day, hour24, _minute));
  }

  Widget _wheel({
    required Key key,
    required FixedExtentScrollController controller,
    required List<String> labels,
    required ValueChanged<int> onSelected,
    bool looping = false,
  }) {
    return Expanded(
      child: CupertinoPicker(
        key: key,
        scrollController: controller,
        itemExtent: _itemExtent,
        looping: looping, // الساعات والدقايق بتلف (بعد 12 ترجع 1)
        backgroundColor: Colors.transparent,
        selectionOverlay:
            null, // الشريط المختار مرسوم تحت العجلات الـ 3 مرة واحدة
        onSelectedItemChanged: (index) {
          onSelected(index);
          _emit();
        },
        children: [
          for (final String label in labels)
            Center(
              child: Text(
                label,
                style: AppStyles.cardTitle.copyWith(
                  fontSize: 20,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !widget.enabled,
      child: SizedBox(
        height: _itemExtent * 3.6, // صف مختار + صف ونص فوق وتحت
        child: Stack(
          alignment: Alignment.center,
          children: [
            // شريط الاختيار بلون التطبيق الفاتح
            Container(
              height: _itemExtent,
              decoration: BoxDecoration(
                color: AppColors.lightGreenColor,
                borderRadius: BorderRadius.circular(AppSizes.radiusS),
              ),
            ),
            Row(
              children: [
                _wheel(
                  key: const ValueKey('return_hour_wheel'),
                  controller: _hourController,
                  labels: [for (int h = 1; h <= 12; h++) '$h'],
                  onSelected: (index) => _hour12 = index + 1,
                  looping: true,
                ),
                Text(':', style: AppStyles.cardTitle.copyWith(fontSize: 20)),
                _wheel(
                  key: const ValueKey('return_minute_wheel'),
                  controller: _minuteController,
                  labels: [
                    for (int m = 0; m < 60; m++) m.toString().padLeft(2, '0'),
                  ],
                  onSelected: (index) => _minute = index,
                  looping: true,
                ),
                _wheel(
                  key: const ValueKey('return_period_wheel'),
                  controller: _periodController,
                  labels: const ['AM', 'PM'],
                  onSelected: (index) => _isPm = index == 1,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
