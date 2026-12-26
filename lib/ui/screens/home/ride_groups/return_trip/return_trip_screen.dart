import 'package:fe_sekty/data/models/return_trip_model.dart';
import 'package:fe_sekty/data/models/ride_group_model.dart';
import 'package:fe_sekty/data/models/rider_model.dart';
import 'package:fe_sekty/data/services/return_trip_repository.dart';
import 'package:fe_sekty/ui/reusable_widget/app_back_button.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/widgets/groups_message_view.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/widgets/return_countdown.dart';
import 'package:fe_sekty/utils/helpers/date_time_formatter.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// Return trip (الراكب): السواق عرض رحلة رجوع، والطالب قدامه 5 دقايق يرد
/// "Going back" أو "Not returning". لو المهلة خلصت من غير رد يبقى مش راجع،
/// ويقدر يعمل "Join return" بعدين لو فيه مقاعد. رحلة الذهاب مبتتأثرش.
class ReturnTripScreen extends StatefulWidget {
  final RideGroupModel group; // رحلة الذهاب عند الراكب
  final ReturnTripRepository repository;

  const ReturnTripScreen({
    super.key,
    required this.group,
    this.repository = ReturnTripRepository.instance,
  });

  @override
  State<ReturnTripScreen> createState() => _ReturnTripScreenState();
}

class _ReturnTripScreenState extends State<ReturnTripScreen> {
  ReturnTrip? _trip;
  bool _isLoading = true;
  bool _hasError = false;
  bool _isBusy = false; // جاري إرسال الرد

  // المستخدم الحالي في رحلة الذهاب (null لو لغى مقعده)
  RiderModel? get _me =>
      widget.group.riders.where((rider) => rider.isCurrentUser).firstOrNull;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // TODO: connect to updated backend (رحلة الرجوع وحالة الرد من السيرفر)
  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });
    try {
      final ReturnTrip? trip = await widget.repository.getForRiderGroup(
        widget.group.id,
      );
      if (mounted) setState(() => _trip = trip);
    } catch (_) {
      if (mounted) setState(() => _hasError = true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // "Going back" أو "Not returning" (جوه المهلة بس)
  Future<void> _reply({required bool going}) => _send(
    () => widget.repository.respond(
      returnTripId: _trip!.id,
      riderId: _me!.id,
      going: going,
    ),
    success: going
        ? "You're going back. Your return seat is saved."
        : "Got it. You're not on the return trip.",
  );

  // "Join return" المتأخر (بعد الرفض أو انتهاء المهلة، لو فيه مقاعد)
  Future<void> _join() => _send(
    () => widget.repository.joinReturn(
      returnTripId: _trip!.id,
      riderId: _me!.id,
    ),
    success: "You joined the return trip. The driver has been notified.",
  );

  Future<void> _send(
    Future<ReturnTrip> Function() request, {
    required String success,
  }) async {
    setState(() => _isBusy = true);
    try {
      final ReturnTrip updated = await request();
      if (!mounted) return;
      setState(() => _trip = updated);
      _showMessage(success);
    } on ReturnTripException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, isError: true);
      await _load(); // نعرض الحالة الحقيقية (مثلًا المهلة خلصت)
    } catch (_) {
      if (mounted) {
        _showMessage("Couldn't send your reply. Try again.", isError: true);
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _showMessage(String text, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          backgroundColor: isError ? AppColors.redColor : null,
          behavior: SnackBarBehavior.floating,
        ),
      );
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
            constraints: const BoxConstraints(
              maxWidth: AppSizes.maxContentWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. الهيدر: رجوع + "Return trip" + ميعاد رحلة الذهاب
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
                            Text('Return trip', style: AppStyles.cardTitle),
                            const SizedBox(height: 2),
                            Text(
                              'After your '
                              '${DateTimeFormatter.dayAndTime(widget.group.pickupTime)} ride',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppStyles.caption,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(child: _content(horizontalPadding)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(double horizontalPadding) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.darkGreenColor),
      );
    }
    if (_hasError) {
      return GroupsMessageView(
        icon: Icons.wifi_off_rounded,
        title: "Couldn't load the return trip",
        message: 'Check your connection and try again.',
        actionLabel: 'Try again',
        onAction: _load,
      );
    }
    final ReturnTrip? trip = _trip;
    final RiderModel? me = _me;
    if (trip == null || me == null || !trip.isInvited(me.id)) {
      return const GroupsMessageView(
        icon: Icons.swap_horiz_rounded,
        title: 'No return trip',
        message: "Your driver hasn't offered a return trip for this ride.",
      );
    }

    final DateTime now = ReturnTripClock.now();
    final ReturnRiderStatus status = trip.statusOf(me.id, now);
    final bool canJoin = trip.canJoinLate(me.id, now);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              AppSizes.spaceS,
              horizontalPadding,
              AppSizes.spaceL,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 2. كارت الرحلة: الاتجاه المعكوس + الميعاد + السواق + المقاعد
                _ReturnRouteCard(trip: trip, driverName: widget.group.driver.name),
                const SizedBox(height: AppSizes.spaceL),
                // 3. حالة الطالب (عد تنازلي، أو رده، أو المهلة خلصت)
                _statusSection(trip, status, canJoin),
              ],
            ),
          ),
        ),

        // 4. الأزرار مثبّتة تحت
        Padding(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            AppSizes.spaceS,
            horizontalPadding,
            AppSizes.spaceL,
          ),
          child: _actions(status, canJoin),
        ),
      ],
    );
  }

  Widget _statusSection(
    ReturnTrip trip,
    ReturnRiderStatus status,
    bool canJoin,
  ) {
    final String time = DateTimeFormatter.timeOf(trip.departureTime);
    final String seatsLine = canJoin
        ? 'Changed your mind? You can still join while seats are left.'
        : trip.seatsLeft == 0
        ? 'The return trip is full.'
        : '';

    return switch (status) {
      // جوه المهلة: العد التنازلي واضح فوق
      ReturnRiderStatus.waiting => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.spaceL,
              vertical: AppSizes.spaceM,
            ),
            decoration: BoxDecoration(
              color: AppColors.lightGreenColor,
              borderRadius: BorderRadius.circular(AppSizes.radiusM),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.timer_outlined,
                  color: AppColors.darkGreenColor,
                ),
                const SizedBox(width: AppSizes.spaceS),
                Expanded(
                  child: ReturnCountdown(
                    key: const ValueKey('return_countdown'),
                    deadline: trip.deadline,
                    // المهلة خلصت ← نعيد الرسم فتظهر حالة "Time's up"
                    onExpired: () {
                      if (mounted) setState(() {});
                    },
                    builder: (context, left) => Text(
                      '$left left to reply',
                      style: AppStyles.cardTitle.copyWith(
                        color: AppColors.darkGreenColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.spaceS),
          Text(
            "If you don't reply in time, you won't be on the return trip. "
            'Your outbound ride stays the same.',
            style: AppStyles.caption,
          ),
        ],
      ),
      ReturnRiderStatus.going => _StatusCard(
        icon: Icons.check_circle_rounded,
        title: "You're going back",
        message: 'Your seat on the $time return trip is saved.',
        positive: true,
      ),
      ReturnRiderStatus.notReturning => _StatusCard(
        icon: Icons.do_not_disturb_on_outlined,
        title: "You're not returning",
        message: seatsLine.isEmpty
            ? 'Your outbound ride stays the same.'
            : seatsLine,
      ),
      ReturnRiderStatus.expired => _StatusCard(
        icon: Icons.timer_off_outlined,
        title: "Time's up",
        message:
            "You didn't reply within 5 minutes, so you're not on the return "
            "trip. Your outbound ride isn't affected."
            '${seatsLine.isEmpty ? '' : '\n$seatsLine'}',
      ),
    };
  }

  Widget _actions(ReturnRiderStatus status, bool canJoin) {
    if (_isBusy) {
      return const SizedBox(
        height: 52,
        child: Center(
          child: CircularProgressIndicator(color: AppColors.darkGreenColor),
        ),
      );
    }
    if (status == ReturnRiderStatus.waiting) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PrimaryButton(
            label: 'Going back',
            onPressed: () => _reply(going: true),
          ),
          const SizedBox(height: AppSizes.spaceM),
          // "Not returning" هادي (أبيض بإطار) عشان "Going back" هو الأساسي
          SizedBox(
            height: 52,
            child: OutlinedButton(
              onPressed: () => _reply(going: false),
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.blackColor,
                side: const BorderSide(color: AppColors.beigeTapsColor),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text('Not returning', style: AppStyles.label),
            ),
          ),
        ],
      );
    }
    // بعد الرفض أو انتهاء المهلة: "Join return" لو فيه مقاعد
    if (canJoin) return _PrimaryButton(label: 'Join return', onPressed: _join);
    return const SizedBox.shrink();
  }
}

/// زرار أخضر غامق بعرض الشاشة (نفس "Start trip").
class _PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const _PrimaryButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 52,
    child: ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.darkGreenColor,
        foregroundColor: AppColors.whiteColor,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: Text(
        label,
        style: AppStyles.label.copyWith(
          color: AppColors.whiteColor,
          fontSize: 14.5,
        ),
      ),
    ),
  );
}

/// كارت الرحلة: "Cairo Univ. → Nasr City" + الميعاد والسواق والمقاعد.
class _ReturnRouteCard extends StatelessWidget {
  final ReturnTrip trip;
  final String driverName;

  const _ReturnRouteCard({required this.trip, required this.driverName});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceL),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(AppSizes.radiusM + 2),
        border: Border.all(
          color: AppColors.beigeTapsColor.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const ReturnSwapBadge(),
              const SizedBox(width: AppSizes.spaceM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(trip.routeText, style: AppStyles.cardTitle),
                    const SizedBox(height: 2),
                    Text(
                      DateTimeFormatter.dayAndTime(trip.departureTime),
                      style: AppStyles.cardSubtitle,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.spaceM),
          Divider(
            height: 1,
            color: AppColors.beigeTapsColor.withValues(alpha: 0.7),
          ),
          const SizedBox(height: AppSizes.spaceM),
          _InfoLine(label: 'Pickup', value: trip.origin),
          _InfoLine(label: 'Driver', value: driverName),
          _InfoLine(
            label: 'Seats left',
            value: '${trip.seatsLeft} of ${trip.totalSeats}',
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;

  const _InfoLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Expanded(child: Text(label, style: AppStyles.cardSubtitle)),
        Text(
          value,
          style: AppStyles.cardSubtitle.copyWith(
            color: AppColors.blackColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

/// كارت حالة الرد (راجع / مش راجع / المهلة خلصت).
class _StatusCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final bool positive; // أخضر لو راجع، رمادي غير كده

  const _StatusCard({
    required this.icon,
    required this.title,
    required this.message,
    this.positive = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color tone = positive ? AppColors.darkGreenColor : AppColors.grayColor;
    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceL),
      decoration: BoxDecoration(
        color: positive ? AppColors.lightGreenColor : AppColors.whiteColor,
        borderRadius: BorderRadius.circular(AppSizes.radiusM),
        border: Border.all(
          color: AppColors.beigeTapsColor.withValues(alpha: 0.7),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: tone),
          const SizedBox(width: AppSizes.spaceM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppStyles.cardTitle.copyWith(color: tone)),
                const SizedBox(height: AppSizes.spaceXS),
                Text(message, style: AppStyles.cardSubtitle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// دايرة صغيرة فيها ⇄ (رمز رحلة الرجوع في كل الشاشات).
class ReturnSwapBadge extends StatelessWidget {
  final double size;

  const ReturnSwapBadge({super.key, this.size = 36});

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: const BoxDecoration(
      color: AppColors.lightGreenColor,
      shape: BoxShape.circle,
    ),
    child: Icon(
      Icons.swap_horiz_rounded,
      size: size * 0.55,
      color: AppColors.darkGreenColor,
    ),
  );
}
