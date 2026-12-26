import 'package:fe_sekty/data/models/booked_rider_model.dart';
import 'package:fe_sekty/data/models/driver_ride_group_model.dart';
import 'package:fe_sekty/data/models/trip_status.dart';
import 'package:fe_sekty/data/services/driver_ride_group_repository.dart';
import 'package:fe_sekty/data/services/trip_state_store.dart';
import 'package:fe_sekty/ui/reusable_widget/app_back_button.dart';
import 'package:fe_sekty/ui/reusable_widget/loading_button.dart';
import 'package:fe_sekty/ui/screens/home/drivier/ride_groups/group_details/widgets/booked_rider_tile.dart';
import 'package:fe_sekty/ui/screens/home/drivier/ride_groups/widgets/return_trip_sheet.dart';
import 'package:fe_sekty/ui/screens/home/ratings/rate_riders/rate_riders_screen.dart';
import 'package:fe_sekty/utils/helpers/date_time_formatter.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Clipboard لنسخ رقم التليفون

/// N06d · Group details (Driver): الطلاب اللي حجزوا في رحلة واحدة.
/// السواق بيبدأ الرحلة، يعلّم مين ركب (أثناء الرحلة بس)، ينسخ رقم أي طالب،
/// وينهي الرحلة؛ بعدها بيتفتح "Rate your riders" (N04b).
/// وقبل ما الرحلة تبدأ يقدر يلغيها لكل الطلاب ("Cancel trip").
class DriverGroupDetailsScreen extends StatefulWidget {
  final DriverRideGroupModel group;
  final DriverRideGroupRepository
  repository; // لطلبات "Start trip" و "End trip"

  const DriverGroupDetailsScreen({
    super.key,
    required this.group,
    this.repository = DriverRideGroupRepository.instance,
  });

  @override
  State<DriverGroupDetailsScreen> createState() =>
      _DriverGroupDetailsScreenState();
}

class _DriverGroupDetailsScreenState extends State<DriverGroupDetailsScreen> {
  final TripStateStore _store = TripStateStore.instance;

  // مرحلة الرحلة: upcoming ← inProgress ← completed
  // (المحفوظة في الجلسة لو موجودة، وإلا اللي جاية مع الرحلة)
  late TripStatus _status =
      _store.statusOf(widget.group.id) ?? widget.group.status.tripStatus;

  // الطلاب اللي اتعلّموا إنهم ركبوا (محفوظين في الـ store عشان الرجوع ميمسحهمش)
  late final Set<String> _onBoardIds = _store.onBoardIdsOf(
    widget.group.id,
    initial: [
      for (final rider in widget.group.riders)
        if (rider.isOnBoard) rider.id,
    ],
  );

  bool _isBusy = false; // جاري إرسال Start / End
  String _busyLabel = ''; // نص زرار التحميل

  bool get _canMarkOnBoard => _status == TripStatus.inProgress;

  // فاضل طلاب لسه متقيّموش؟ (بعد ما الرحلة تخلص)
  bool get _hasUnratedRiders => widget.group.riders.any(
    (rider) => !_store.isRiderRated(widget.group.id, rider.id),
  );

  // الضغط على صف الطالب: يركب ↔ ميركبش (أثناء الرحلة بس)
  // TODO(backend): إرسال حالة الركوب للـ API (مثلًا PATCH /rides/{id}/riders/{riderId}).
  void _toggleOnBoard(BookedRiderModel rider) {
    if (!_canMarkOnBoard) return;
    setState(() {
      if (!_onBoardIds.remove(rider.id)) _onBoardIds.add(rider.id);
    });
  }

  // الضغط على رقم التليفون: نسخه (بالشكل الأصلي من الـ API) ورسالة تأكيد
  Future<void> _copyPhone(BookedRiderModel rider) async {
    await Clipboard.setData(ClipboardData(text: rider.phoneNumber));
    if (!mounted) return;
    _showMessage('Phone number copied');
  }

  // بدء الرحلة: upcoming ← inProgress، والزرار بيتحول لـ "End trip"
  Future<void> _startTrip() async {
    setState(() {
      _isBusy = true;
      _busyLabel = 'Starting trip…';
    });
    try {
      await widget.repository.startTrip(widget.group.id);
      if (!mounted) return;
      setState(() => _status = TripStatus.inProgress);
      _showMessage('Trip started. Your riders have been notified.');
    } catch (_) {
      if (!mounted) return;
      _showMessage("Couldn't start the trip. Please try again.", isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  // إنهاء الرحلة: تأكيد سريع، وبعدين inProgress ← completed وفتح التقييم
  Future<void> _endTrip() async {
    final bool confirmed = await _confirmEndTrip();
    if (!confirmed || !mounted) return;
    setState(() {
      _isBusy = true;
      _busyLabel = 'Ending trip…';
    });
    try {
      await widget.repository.endTrip(widget.group.id);
      if (!mounted) return;
      setState(() {
        _status = TripStatus.completed;
        _isBusy = false;
      });
      _showMessage('Trip completed. Rate your riders.');
      await _openRateRiders();
    } catch (_) {
      if (!mounted) return;
      setState(() => _isBusy = false);
      _showMessage("Couldn't end the trip. Please try again.", isError: true);
    }
  }

  // الـ dialog: "End this trip?" ← Cancel / End trip
  Future<bool> _confirmEndTrip() => _confirm(
    title: 'End this trip?',
    message:
        'Make sure all riders have been dropped off. '
        "You'll be able to rate your riders next.",
    confirmLabel: 'End trip',
  );

  // إلغاء الرحلة لكل الطلاب (قبل Start trip بس): تأكيد، وبعدين upcoming ← cancelled
  // الـ repository بيحفظ الحالة في الـ store ويبعت "Trip cancelled" للطلاب
  Future<void> _cancelTrip() async {
    final bool confirmed = await _confirm(
      title: 'Cancel this trip for all riders?',
      message:
          'Everyone booked on this ride will be notified. '
          "This can't be undone.",
      dismissLabel: 'Keep trip',
      confirmLabel: 'Cancel trip',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _isBusy = true;
      _busyLabel = 'Cancelling trip…';
    });
    try {
      await widget.repository.cancelTrip(widget.group.id);
      if (!mounted) return;
      setState(() => _status = TripStatus.cancelled);
      _showMessage('Trip cancelled. Your riders have been notified.');
    } on TripCancellationException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } catch (_) {
      if (mounted) {
        _showMessage(
          "Couldn't cancel the trip. Please try again.",
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  // dialog تأكيد موحد (End trip / Cancel trip)؛ القفل من برّه = رجوع
  Future<bool> _confirm({
    required String title,
    required String message,
    required String confirmLabel,
    String dismissLabel = 'Cancel',
    bool isDestructive = false,
  }) async {
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.whiteColor,
        title: Text(title, style: AppStyles.cardTitle),
        content: Text(message, style: AppStyles.body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            style: TextButton.styleFrom(foregroundColor: AppColors.grayColor),
            child: Text(dismissLabel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(
              // الإلغاء بالأحمر عشان واضح إنه مينفعش يترجع
              foregroundColor: isDestructive
                  ? AppColors.redColor
                  : AppColors.darkGreenColor,
            ),
            child: Text(
              confirmLabel,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  // فتح N04b، وبعد الرجوع بنحدّث الزرار ("Rate your riders" ولا "All riders rated")
  Future<void> _openRateRiders() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RateRidersScreen(group: widget.group)),
    );
    if (mounted) setState(() {});
  }

  // نص الزرار اللي تحت وأكشن الضغط عليه حسب مرحلة الرحلة
  (String, VoidCallback?) _bottomAction() {
    return switch (_status) {
      TripStatus.upcoming => (
        'Start trip',
        widget.group.riders.isEmpty ? null : _startTrip,
      ),
      TripStatus.inProgress => ('End trip', _endTrip),
      TripStatus.completed =>
        _hasUnratedRiders
            ? ('Rate your riders', _openRateRiders)
            : ('All riders rated', null),
      TripStatus.cancelled => ('Trip cancelled', null), // مرحلة نهائية
    };
  }

  // السطر الصغير تحت قائمة الطلاب
  String get _caption => switch (_status) {
    TripStatus.upcoming =>
      'Riders get a notification as soon as you start the trip.',
    TripStatus.inProgress =>
      'Tap each rider as they get in. End the trip when you arrive.',
    TripStatus.completed => 'Trip completed.',
    TripStatus.cancelled =>
      'You cancelled this trip. Your riders have been notified.',
  };

  void _showMessage(String text, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          backgroundColor: isError ? AppColors.redColor : null,
          // floating فوق الزرار اللي تحت عشان الرسالة متغطيهوش
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 84),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final DriverRideGroupModel group = widget.group;
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final double horizontalPadding = AppSizes.screenPadding(screenWidth);
    double size(double base) =>
        AppSizes.scaled(screenWidth, base, min: 0.88, max: 1.1);
    final (String buttonLabel, VoidCallback? onButtonPressed) = _bottomAction();

    return Scaffold(
      backgroundColor: AppColors.beigeBackGroundColor,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSizes.maxContentWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. الهيدر: زرار الرجوع + الميعاد + "Makram Ebeid → Cairo Univ. · 3 riders"
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    AppSizes.spaceL,
                    horizontalPadding,
                    AppSizes.spaceS,
                  ),
                  child: Row(
                    children: [
                      AppBackButton(onTap: () => Navigator.maybePop(context)),
                      const SizedBox(width: AppSizes.spaceM),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              DateTimeFormatter.dayAndTime(group.departureTime),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppStyles.cardTitle.copyWith(
                                fontSize: size(16),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              group.detailsSubtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppStyles.caption.copyWith(
                                fontSize: size(11.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // ⇄ رحلة رجوع: بيفتح شيت الإعداد/الردود (مش للرحلة الملغية)
                      if (_status != TripStatus.cancelled)
                        IconButton(
                          key: const ValueKey('details_return_swap_button'),
                          tooltip: 'Plan return trip',
                          onPressed: () =>
                              showReturnTripSheet(context, group: group),
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.lightGreenColor,
                          ),
                          icon: const Icon(
                            Icons.swap_horiz_rounded,
                            color: AppColors.darkGreenColor,
                          ),
                        ),
                    ],
                  ),
                ),

                // 2. قائمة الطلاب (بتتسكرول لو كتير أو الشاشة صغيرة)
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      AppSizes.spaceL,
                      horizontalPadding,
                      AppSizes.spaceL,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // عنوان "Riders" وعلى اليمين التلميح
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              'Riders',
                              style: AppStyles.cardTitle.copyWith(
                                fontSize: size(15),
                              ),
                            ),
                            const SizedBox(width: AppSizes.spaceS),
                            Expanded(
                              // التلميح شغال أثناء الرحلة بس (قبلها وبعدها باهت)
                              child: Text(
                                'Tap to mark on board',
                                textAlign: TextAlign.end,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppStyles.caption.copyWith(
                                  fontSize: size(11),
                                  color: _canMarkOnBoard
                                      ? AppColors.darkGreenColor
                                      : AppColors.grayColor.withValues(
                                          alpha: 0.5,
                                        ),
                                  fontWeight: _canMarkOnBoard
                                      ? FontWeight.w600
                                      : null,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSizes.spaceS + 2),

                        // كارت فيه كل الطلاب، وبين كل صف والتاني خط رفيع
                        _RidersCard(
                          riders: group.riders,
                          onBoardIds: _onBoardIds,
                          // قبل Start trip وبعد End trip الصفوف مبتتعلّمش
                          onToggle: _canMarkOnBoard ? _toggleOnBoard : null,
                          onCopyPhone: _copyPhone,
                        ),
                        const SizedBox(height: AppSizes.spaceM),

                        Text(
                          _caption,
                          style: AppStyles.caption.copyWith(fontSize: size(11)),
                        ),
                      ],
                    ),
                  ),
                ),

                // 3. أزرار السواق تحت: الأساسي فوق، و"Cancel trip" في زرار لوحده تحته
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    AppSizes.spaceS,
                    horizontalPadding,
                    AppSizes.spaceL,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 3أ. الزرار الأساسي: Start trip ← End trip ← Rate your riders
                      _isBusy
                          ? LoadingButton(label: _busyLabel)
                          : SizedBox(
                              height: 52,
                              child: ElevatedButton(
                                onPressed: onButtonPressed,
                                style: ElevatedButton.styleFrom(
                                  // أخضر غابي #06443D للزرار الأساسي (Start / End / Rate)
                                  backgroundColor: AppColors.forestGreenColor,
                                  foregroundColor: AppColors.whiteColor,
                                  disabledBackgroundColor:
                                      AppColors.beigeTapsColor,
                                  disabledForegroundColor: AppColors.grayColor,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: Text(
                                  buttonLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppStyles.label.copyWith(
                                    color: onButtonPressed == null
                                        ? AppColors.grayColor
                                        : AppColors.whiteColor,
                                    fontWeight: FontWeight.w700,
                                    fontSize: size(14.5),
                                  ),
                                ),
                              ),
                            ),

                      // 3ب. "Cancel trip" (قبل ما الرحلة تبدأ بس): زرار أبيض
                      // بإطار أحمر خفيف ونص أحمر طوبي، نفس عرض وانحناء الأساسي
                      if (_status.canCancel && !_isBusy) ...[
                        const SizedBox(height: AppSizes.spaceM),
                        SizedBox(
                          height: 52,
                          child: OutlinedButton(
                            onPressed:
                                _cancelTrip, // بيفتح dialog التأكيد الأول
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.brickRedColor,
                              // إطار أحمر شفاف عشان يبان من غير ما يزعّق
                              side: BorderSide(
                                color: AppColors.brickRedColor.withValues(
                                  alpha: 0.3,
                                ),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: Text(
                              'Cancel trip',
                              style: AppStyles.label.copyWith(
                                color: AppColors.brickRedColor,
                                fontWeight: FontWeight.w700,
                                fontSize: size(14.5),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// الكارت الأبيض اللي فيه صفوف الطلاب.
class _RidersCard extends StatelessWidget {
  final List<BookedRiderModel> riders;
  final Set<String> onBoardIds;
  final ValueChanged<BookedRiderModel>? onToggle; // null = التعليم مقفول
  final ValueChanged<BookedRiderModel> onCopyPhone;

  const _RidersCard({
    required this.riders,
    required this.onBoardIds,
    required this.onToggle,
    required this.onCopyPhone,
  });

  @override
  Widget build(BuildContext context) {
    final Color lineColor = AppColors.beigeTapsColor.withValues(alpha: 0.7);

    return Material(
      color: AppColors.whiteColor,
      clipBehavior: Clip.antiAlias, // تأثير الضغط ميخرجش برّه الحواف المدورة
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusM + 2),
        side: BorderSide(color: lineColor),
      ),
      child: riders.isEmpty
          // مفيش حد حجز لسه
          ? Padding(
              padding: const EdgeInsets.all(AppSizes.spaceL),
              child: Text(
                'No riders booked yet.',
                textAlign: TextAlign.center,
                style: AppStyles.caption,
              ),
            )
          : Column(
              children: [
                for (int i = 0; i < riders.length; i++) ...[
                  if (i > 0) // خط فاصل قبل كل طالب ما عدا الأول
                    Divider(height: 1, color: lineColor),
                  BookedRiderTile(
                    rider: riders[i],
                    isOnBoard: onBoardIds.contains(riders[i].id),
                    onToggleOnBoard: onToggle == null
                        ? null
                        : () => onToggle!(riders[i]),
                    onCopyPhone: () => onCopyPhone(riders[i]),
                  ),
                ],
              ],
            ),
    );
  }
}
