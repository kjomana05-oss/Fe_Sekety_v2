import 'dart:io';

import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:flutter/material.dart';

/// صورة البروفايل (أو الحروف الأولى لو مفيش صورة) وعليها زرار تعديل صغير.
/// الضغط على الدايرة أو الزرار بيفتح اختيار الصورة.
class ProfileAvatar extends StatelessWidget {
  final String initials; // "YH"
  final String? photoUrl; // رابط من الـ API أو مسار ملف محلي
  final bool isUploading; // مؤشر تحميل فوق الصورة أثناء الرفع
  final VoidCallback? onEdit;
  final double size;

  const ProfileAvatar({
    super.key,
    required this.initials,
    this.photoUrl,
    this.isUploading = false,
    this.onEdit,
    this.size = 96,
  });

  @override
  Widget build(BuildContext context) {
    final double badgeSize = size * 0.34;

    return Semantics(
      button: true,
      label: 'Change profile photo',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: isUploading ? null : onEdit,
        child: SizedBox.square(
          dimension: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // 1. الدايرة: الصورة، ولو مش متاحة الحروف الأولى
              ClipOval(
                child: SizedBox.square(
                  dimension: size,
                  child: _buildPhoto(),
                ),
              ),

              // 2. أثناء الرفع: طبقة غامقة خفيفة + مؤشر تحميل
              if (isUploading)
                Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.blackColor.withValues(alpha: 0.35),
                  ),
                  alignment: Alignment.center,
                  child: const SizedBox.square(
                    dimension: 26,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.whiteColor,
                    ),
                  ),
                ),

              // 3. زرار التعديل الصغير تحت على اليمين (زي التصميم)
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: badgeSize,
                  height: badgeSize,
                  decoration: BoxDecoration(
                    color: AppColors.whiteColor,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.beigeBackGroundColor,
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    Icons.edit_outlined,
                    size: badgeSize * 0.5,
                    color: AppColors.darkGreenColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // الحروف الأولى دايمًا تحت، والصورة (من الإنترنت أو الجهاز) فوقها:
  // لسه بتحمّل أو فشلت ← الحروف ظاهرة بدل دايرة فاضية
  Widget _buildPhoto() {
    final String? url = photoUrl;
    if (url == null || url.isEmpty) return _initials();
    const Widget hidden = SizedBox.shrink(); // الفشل بيسيب الحروف ظاهرة
    return Stack(
      fit: StackFit.expand,
      children: [
        _initials(),
        if (url.startsWith('http'))
          Image.network(url, fit: BoxFit.cover, errorBuilder: (_, _, _) => hidden)
        else
          Image.file(File(url), fit: BoxFit.cover, errorBuilder: (_, _, _) => hidden),
      ],
    );
  }

  Widget _initials() => ColoredBox(
    color: AppColors.darkGreenColor,
    child: Center(
      child: Text(
        initials,
        style: TextStyle(
          color: AppColors.whiteColor,
          fontSize: size * 0.32,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    ),
  );
}
