import 'package:fe_sekty/data/models/app_notification_model.dart';
import 'package:fe_sekty/data/services/notification_repository.dart';
import 'package:fe_sekty/ui/reusable_widget/app_back_button.dart';
import 'package:fe_sekty/ui/screens/home/notifications/widgets/notification_tile.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/widgets/groups_message_view.dart';
import 'package:fe_sekty/utils/helpers/date_time_formatter.dart';
import 'package:fe_sekty/utils/helpers/notification_navigator.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// N07 · Notifications (بتتفتح من زر الجرس في Home).
///
/// قائمة واحدة لكل إشعارات المستخدم (راكب وسواق) مقسمة TODAY / EARLIER،
/// والضغط على إشعار بيعلّمه مقروء ويفتح شاشته (ويغيّر الوضع لو لازم).
class NotificationScreen extends StatefulWidget {
  final NotificationRepository repository;
  final NotificationNavigator navigator; // بيحدد الشاشة لكل نوع إشعار
  final DateTime? now; // للاختبارات: "النهارده" (الافتراضي الوقت الحالي)

  const NotificationScreen({
    super.key,
    this.repository = NotificationRepository.instance,
    this.navigator = const NotificationNavigator(),
    this.now,
  });

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  List<AppNotification>? _items; // null = لسه بيحمّل أول مرة
  bool _hasError = false;
  bool _isOpening = false; // جاري تحميل شاشة الإشعار اللي اتضغط

  int get _unreadCount => _items?.where((n) => !n.isRead).length ?? 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // تحميل القائمة (أول مرة، وزرار Try again، والسحب لتحت)
  Future<void> _load() async {
    try {
      final List<AppNotification> items = await widget.repository
          .getNotifications();
      if (!mounted) return;
      setState(() {
        _items = items;
        _hasError = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _hasError = true);
    }
  }

  // الضغط على إشعار: مقروء فورًا، وبعدين نفتح الشاشة المناسبة
  Future<void> _open(AppNotification notification) async {
    if (_isOpening) return; // منع الضغط مرتين
    setState(() {
      _isOpening = true;
      _items = [
        for (final n in _items ?? const <AppNotification>[])
          n.id == notification.id ? n.copyWith(isRead: true) : n,
      ];
    });
    await widget.repository.markAsRead(notification.id);
    if (!mounted) return;
    await widget.navigator.open(context, notification);
    if (!mounted) return;
    setState(() => _isOpening = false);
    await _load(); // لو حاجة اتغيرت وإحنا في الشاشة التانية
  }

  Future<void> _markAllAsRead() async {
    setState(() {
      _items = [
        for (final n in _items ?? const <AppNotification>[])
          n.copyWith(isRead: true),
      ];
    });
    await widget.repository.markAllAsRead();
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final double horizontalPadding = AppSizes.screenPadding(screenWidth);

    return Scaffold(
      backgroundColor: AppColors.beigeBackGroundColor,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. الهيدر: رجوع + "Notifications" + "Mark all as read"
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    AppSizes.spaceL,
                    horizontalPadding - AppSizes.spaceS, // الزرار النصي ليه padding لوحده
                    AppSizes.spaceS,
                  ),
                  child: Row(
                    children: [
                      AppBackButton(onTap: () => Navigator.maybePop(context)),
                      const SizedBox(width: AppSizes.spaceM),
                      Expanded(
                        child: Text(
                          'Notifications',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppStyles.headline.copyWith(
                            fontSize: AppSizes.scaled(screenWidth, 22, min: 0.85, max: 1.1),
                          ),
                        ),
                      ),
                      TextButton(
                        // مقفول لو مفيش حاجة متقريتش
                        onPressed: _unreadCount == 0 ? null : _markAllAsRead,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.darkGreenColor,
                          disabledForegroundColor: AppColors.grayColor.withValues(alpha: 0.5),
                          padding: const EdgeInsets.symmetric(horizontal: AppSizes.spaceS),
                          minimumSize: const Size(48, 40),
                        ),
                        child: Text(
                          'Mark all as read',
                          style: AppStyles.button.copyWith(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                // شريط تحميل رفيع وإحنا بنجهز شاشة الإشعار
                SizedBox(
                  height: 2,
                  child: _isOpening
                      ? const LinearProgressIndicator(
                          color: AppColors.darkGreenColor,
                          backgroundColor: AppColors.transparentColor,
                        )
                      : null,
                ),

                // 2. المحتوى حسب الحالة
                Expanded(child: _buildBody(horizontalPadding)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(double horizontalPadding) {
    // أ. خطأ
    if (_hasError && _items == null) {
      return GroupsMessageView(
        icon: Icons.wifi_off_rounded,
        title: "Couldn't load notifications",
        message: 'Check your connection and try again.',
        actionLabel: 'Try again',
        onAction: () {
          setState(() => _hasError = false);
          _load();
        },
      );
    }
    // ب. لسه بيحمّل
    final List<AppNotification>? items = _items;
    if (items == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.darkGreenColor),
      );
    }
    // ج. فاضية
    if (items.isEmpty) {
      return RefreshIndicator(
        color: AppColors.darkGreenColor,
        onRefresh: _load,
        child: const GroupsMessageView(
          icon: Icons.notifications_none_rounded,
          title: 'No notifications yet',
          message: "Ride updates, requests and ratings will show up here.",
        ),
      );
    }

    // د. القائمة مقسمة TODAY / EARLIER
    final DateTime now = widget.now ?? DateTime.now();
    final List<AppNotification> today = [
      for (final n in items)
        if (DateTimeFormatter.isSameDay(n.createdAt, now)) n,
    ];
    final List<AppNotification> earlier = [
      for (final n in items)
        if (!DateTimeFormatter.isSameDay(n.createdAt, now)) n,
    ];

    return RefreshIndicator(
      color: AppColors.darkGreenColor,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          AppSizes.spaceS,
          horizontalPadding,
          AppSizes.spaceXL,
        ),
        children: [
          if (today.isNotEmpty) ..._section('TODAY', today, now),
          if (earlier.isNotEmpty) ..._section('EARLIER', earlier, now),
        ],
      ),
    );
  }

  // عنوان القسم وتحته الكروت
  List<Widget> _section(String title, List<AppNotification> items, DateTime now) {
    return [
      Padding(
        padding: const EdgeInsets.only(top: AppSizes.spaceS, bottom: AppSizes.spaceS),
        child: Text(
          title,
          style: AppStyles.caption.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
      ),
      for (final notification in items) ...[
        NotificationTile(
          key: ValueKey(notification.id),
          notification: notification,
          now: now,
          onTap: () => _open(notification),
        ),
        const SizedBox(height: AppSizes.spaceS + 2),
      ],
    ];
  }
}
