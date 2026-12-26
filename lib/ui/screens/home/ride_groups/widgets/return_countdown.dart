import 'dart:async';

import 'package:fe_sekty/data/models/return_trip_model.dart';
import 'package:flutter/material.dart';

/// عد تنازلي "4:59" لحد [deadline] (مهلة الرد على رحلة الرجوع).
/// بيتحدث كل ثانية، وبينادي [onExpired] مرة واحدة لما يوصل صفر ويقف.
class ReturnCountdown extends StatefulWidget {
  final DateTime deadline;
  final VoidCallback? onExpired;
  // بيبني النص من الوقت الباقي، مثل (left) => Text('$left left')
  final Widget Function(BuildContext context, String left) builder;

  const ReturnCountdown({
    super.key,
    required this.deadline,
    required this.builder,
    this.onExpired,
  });

  /// "4:05" من مدة.
  static String format(Duration left) {
    final int seconds = left.inSeconds.clamp(0, 59 * 60 + 59);
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  State<ReturnCountdown> createState() => _ReturnCountdownState();
}

class _ReturnCountdownState extends State<ReturnCountdown> {
  Timer? _timer;

  // الوقت الباقي من ساعة رحلات الرجوع (اللي بتتبدل في الاختبارات)
  // TODO: connect to updated backend (الوقت من السيرفر بدل ساعة الموبايل)
  Duration get _left {
    final Duration left = widget.deadline.difference(ReturnTripClock.now());
    return left.isNegative ? Duration.zero : left;
  }

  @override
  void initState() {
    super.initState();
    if (_left > Duration.zero) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    }
  }

  void _tick() {
    if (!mounted) return;
    setState(() {}); // نعيد رسم الرقم
    if (_left == Duration.zero) {
      _timer?.cancel(); // خلصت ← نوقف ونبلغ الشاشة
      widget.onExpired?.call();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, ReturnCountdown.format(_left));
}
