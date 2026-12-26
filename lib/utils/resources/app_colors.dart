import 'package:flutter/material.dart';

/// ألوان هوية التطبيق المشتركة بين كل الشاشات.
abstract final class AppColors{
static const Color blackColor =Color(0xff001E1D); // لون النصوص الأساسي
static const Color whiteColor =Color(0xffFBFAF6);
static const Color transparentColor =Colors.transparent;
static const Color darkGreenColor =Color(0xff004643); // اللون الأساسي للهوية
static const Color beigeTapsColor =Color(0xffD9D3C4);
static const Color beigeTextColor =Color(0xffF0EDE5);
static const Color beigeBackGroundColor =Color(0xffF0EDE5); // خلفية الشاشات
static const Color grayColor =Color(0xff4E5A57);
static const Color redColor =Color(0xffB23B2F); // الأخطاء ونقطة الإشعارات
static const Color lightGreenColor =Color(0xffD3E0D2);
static const Color lightRedColor =Color(0xffF4D9D5);
static const Color coralRedColor =Color(0xffFF8A80); // أحمر فاتح للنص فوق الأخضر الغامق (تباين ~4.7:1)
static const Color brickRedColor =Color(0xffB33A3A); // أحمر طوبي لنص "Cancel seat"
static const Color forestGreenColor =Color(0xff06443D); // أخضر غابي لزراري "Start trip" و"Cancel seat"

}