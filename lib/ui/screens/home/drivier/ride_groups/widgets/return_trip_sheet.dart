import 'package:fe_sekty/data/models/driver_ride_group_model.dart';
import 'package:fe_sekty/data/models/return_trip_model.dart';
import 'package:fe_sekty/data/services/return_trip_repository.dart';
import 'package:fe_sekty/ui/screens/home/drivier/ride_groups/widgets/return_time_wheel.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/return_trip/return_trip_screen.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/widgets/return_countdown.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/widgets/tag_badge.dart';
import 'package:fe_sekty/utils/helpers/date_time_formatter.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// بيفتح شيت رحلة الرجوع من زرار ⇄ (كارت N06c أو هيدر N06d):
/// لو لسه متبعتتش ← إعداد (الاتجاه المعكوس + ميعاد الرجوع) ثم "Send to riders"؛
/// لو اتبعتت ← ردود الطلاب والعد التنازلي. الضغط على ⇄ عمره ما بيغيّر حاجة لوحده.
Future<void> showReturnTripSheet(
  BuildContext context, {
  required DriverRideGroupModel group,
  ReturnTripRepository repository = ReturnTripRepository.instance,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.beigeBackGroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => ReturnTripSheet(group: group, repository: repository),
  );
}

class ReturnTripSheet extends StatefulWidget {
  final DriverRideGroupModel group; // رحلة الذهاب
  final ReturnTripRepository repository;

  const ReturnTripSheet({
    super.key,
    required this.group,
    this.repository = ReturnTripRepository.instance,
  });

  @override
  State<ReturnTripSheet> createState() => _ReturnTripSheetState();
}

class _ReturnTripSheetState extends State<ReturnTripSheet> {
  ReturnTrip? _trip; // null = لسه متبعتتش
  bool _isLoading = true;
  bool _isSending = false;
  String? _error;

  // ميعاد الرجوع الافتراضي: بعد الذهاب بـ 8 ساعات (8:00 AM ← 4:00 PM)
  late DateTime _returnTime = widget.group.departureTime.add(
    const Duration(hours: 8),
  );

  @override
  void initState() {
    super.initState();
    _load();
  }

  // TODO: connect to updated backend (رحلة الرجوع والردود من السيرفر)
  Future<void> _load() async {
    try {
      final ReturnTrip? trip = await widget.repository.getForOutbound(
        widget.group.id,
      );
      if (mounted) setState(() => _trip = trip);
    } catch (_) {
      if (mounted) setState(() => _error = "Couldn't load the return trip.");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // "Send to riders": هنا بس الرحلة بتتعمل والسؤال بيتبعت وتبدأ الـ 5 دقايق
  Future<void> _send() async {
    setState(() {
      _isSending = true;
      _error = null;
    });
    try {
      final ReturnTrip trip = await widget.repository.create(
        outbound: widget.group,
        departureTime: _returnTime,
      );
      if (mounted) setState(() => _trip = trip);
    } on ReturnTripException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = "Couldn't send the return trip. Try again.");
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final double horizontalPadding = AppSizes.screenPadding(
      MediaQuery.sizeOf(context).width,
    );
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          AppSizes.spaceM,
          horizontalPadding,
          AppSizes.spaceL + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // مقبض الشيت
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.beigeTapsColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppSizes.spaceL),
              if (_isLoading)
                const SizedBox(
                  height: 160,
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.darkGreenColor,
                    ),
                  ),
                )
              else if (_trip == null)
                ..._setup()
              else
                ..._status(_trip!),
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------------------- الإعداد
  List<Widget> _setup() {
    final DriverRideGroupModel group = widget.group;
    return [
      Text(
        'Plan a return trip',
        style: AppStyles.cardTitle.copyWith(fontSize: 18),
      ),
      const SizedBox(height: AppSizes.spaceXS),
      Text(
        "Swap the route and ask your riders if they're going back.",
        style: AppStyles.cardSubtitle,
      ),
      const SizedBox(height: AppSizes.spaceL),

      // الاتجاه المعكوس: من نهاية الذهاب ⇄ لبدايته
      _Box(
        child: Row(
          children: [
            Expanded(
              child: _Stop(label: 'From', value: group.destination),
            ),
            const SizedBox(width: AppSizes.spaceM),
            const ReturnSwapBadge(size: 32),
            const SizedBox(width: AppSizes.spaceM),
            Expanded(
              child: _Stop(label: 'To', value: group.origin),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSizes.spaceM),

      // ميعاد الرجوع: القيمة فوق، وتحتها عجلات الساعة/الدقايق/AM-PM جوه الشيت نفسه
      _Box(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.schedule_rounded,
                  size: 20,
                  color: AppColors.darkGreenColor,
                ),
                const SizedBox(width: AppSizes.spaceS),
                Expanded(
                  child: _Stop(
                    label: 'Return time',
                    value: DateTimeFormatter.dayAndTime(_returnTime),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSizes.spaceS),
            ReturnTimeWheel(
              initial: _returnTime,
              enabled: !_isSending,
              onChanged: (time) => setState(() {
                _returnTime = time;
                _error = null; // ميعاد جديد ← نمسح رسالة الخطأ القديمة
              }),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSizes.spaceM),

      // قاعدة الـ 5 دقايق واضحة قبل الإرسال
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.timer_outlined,
            size: 18,
            color: AppColors.grayColor,
          ),
          const SizedBox(width: AppSizes.spaceS),
          Expanded(
            child: Text(
              'Your ${group.ridersCountText} get 5 minutes to reply. '
              "No reply means they're not returning, but they can still "
              'join later if seats are left.',
              style: AppStyles.caption,
            ),
          ),
        ],
      ),
      if (_error != null) ...[
        const SizedBox(height: AppSizes.spaceM),
        Text(
          _error!,
          style: AppStyles.caption.copyWith(color: AppColors.redColor),
        ),
      ],
      const SizedBox(height: AppSizes.spaceL),
      SizedBox(
        height: 52,
        child: ElevatedButton(
          onPressed: _isSending ? null : _send,
          style: _primaryStyle,
          child: _isSending
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.whiteColor,
                  ),
                )
              : Text(
                  'Send to riders',
                  style: AppStyles.label.copyWith(
                    color: AppColors.whiteColor,
                    fontSize: 14.5,
                  ),
                ),
        ),
      ),
      const SizedBox(height: AppSizes.spaceS),
      TextButton(
        onPressed: _isSending ? null : () => Navigator.pop(context),
        style: TextButton.styleFrom(
          foregroundColor: AppColors.grayColor,
          minimumSize: const Size.fromHeight(44),
        ),
        child: const Text('Not now'),
      ),
    ];
  }

  // --------------------------------------------------------------- الردود
  List<Widget> _status(ReturnTrip trip) {
    final DateTime now = ReturnTripClock.now();
    final bool isOpen = trip.isOpenAt(now);
    final int waiting = trip.waitingCountAt(now);

    return [
      Row(
        children: [
          const ReturnSwapBadge(),
          const SizedBox(width: AppSizes.spaceM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Return trip sent',
                  style: AppStyles.cardTitle.copyWith(fontSize: 18),
                ),
                Text(
                  '${trip.routeText} · '
                  '${DateTimeFormatter.timeOf(trip.departureTime)}',
                  style: AppStyles.cardSubtitle,
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSizes.spaceL),

      // العد التنازلي للمهلة (أو إنها اتقفلت)
      _Box(
        color: isOpen ? AppColors.lightGreenColor : AppColors.whiteColor,
        child: Row(
          children: [
            Icon(
              isOpen ? Icons.timer_outlined : Icons.timer_off_outlined,
              color: isOpen ? AppColors.darkGreenColor : AppColors.grayColor,
            ),
            const SizedBox(width: AppSizes.spaceS),
            Expanded(
              child: isOpen
                  ? ReturnCountdown(
                      deadline: trip.deadline,
                      onExpired: () {
                        if (mounted) setState(() {}); // "No reply" للي مردوش
                      },
                      builder: (context, left) => Text(
                        'Replies close in $left',
                        style: AppStyles.label.copyWith(
                          color: AppColors.darkGreenColor,
                        ),
                      ),
                    )
                  : Text('Replies closed', style: AppStyles.label),
            ),
            Text(
              '${trip.goingCount} going · $waiting waiting',
              style: AppStyles.caption,
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSizes.spaceM),

      // كل طالب وحالته
      _Box(
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.spaceM + 2),
        child: Column(
          children: [
            for (int i = 0; i < trip.invitees.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  color: AppColors.beigeTapsColor.withValues(alpha: 0.7),
                ),
              _InviteeRow(
                name: trip.invitees[i].name,
                status: trip.statusOf(trip.invitees[i].id, now),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: AppSizes.spaceS),
      Text(
        "Riders who didn't reply can still join later while "
        '${trip.seatsLeft} of ${trip.totalSeats} seats are left.',
        style: AppStyles.caption,
      ),
      const SizedBox(height: AppSizes.spaceL),
      SizedBox(
        height: 52,
        child: ElevatedButton(
          onPressed: () => Navigator.pop(context),
          style: _primaryStyle,
          child: Text(
            'Done',
            style: AppStyles.label.copyWith(
              color: AppColors.whiteColor,
              fontSize: 14.5,
            ),
          ),
        ),
      ),
    ];
  }

  static final ButtonStyle _primaryStyle = ElevatedButton.styleFrom(
    backgroundColor: AppColors.darkGreenColor,
    foregroundColor: AppColors.whiteColor,
    disabledBackgroundColor: AppColors.darkGreenColor.withValues(alpha: 0.7),
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  );
}

/// صندوق أبيض بإطار خفيف (نفس كروت التطبيق).
class _Box extends StatelessWidget {
  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;

  const _Box({
    required this.child,
    this.color = AppColors.whiteColor,
    this.padding = const EdgeInsets.all(AppSizes.spaceM + 2),
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(AppSizes.radiusM),
      border: Border.all(
        color: AppColors.beigeTapsColor.withValues(alpha: 0.7),
      ),
    ),
    child: child,
  );
}

/// عنوان صغير وقيمة تحته (From / To / Return time).
class _Stop extends StatelessWidget {
  final String label;
  final String value;

  const _Stop({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppStyles.caption),
      const SizedBox(height: 2),
      Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppStyles.cardTitle.copyWith(fontSize: 14),
      ),
    ],
  );
}

/// صف طالب: اسمه + شارة حالته في الرجوع.
class _InviteeRow extends StatelessWidget {
  final String name;
  final ReturnRiderStatus status;

  const _InviteeRow({required this.name, required this.status});

  @override
  Widget build(BuildContext context) {
    final (Color background, Color foreground) = switch (status) {
      ReturnRiderStatus.going => (
        AppColors.lightGreenColor,
        AppColors.darkGreenColor,
      ),
      ReturnRiderStatus.waiting => (
        AppColors.beigeBackGroundColor,
        AppColors.grayColor,
      ),
      ReturnRiderStatus.notReturning || ReturnRiderStatus.expired => (
        AppColors.lightRedColor,
        AppColors.redColor,
      ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.spaceM),
      child: Row(
        children: [
          Expanded(
            child: Text(
              name,
              style: AppStyles.cardTitle.copyWith(fontSize: 14),
            ),
          ),
          TagBadge(
            text: status.label,
            background: background,
            foreground: foreground,
          ),
        ],
      ),
    );
  }
}
