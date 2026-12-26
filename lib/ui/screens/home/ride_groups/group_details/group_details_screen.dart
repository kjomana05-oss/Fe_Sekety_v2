import 'package:fe_sekty/data/models/ride_group_model.dart';
import 'package:fe_sekty/data/models/trip_status.dart';
import 'package:fe_sekty/data/services/ride_group_repository.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/group_details/widgets/return_trip_banner.dart';
import 'package:fe_sekty/data/services/trip_state_store.dart';
import 'package:fe_sekty/ui/screens/home/ratings/rate_trip/rate_trip_screen.dart';
import 'package:fe_sekty/ui/screens/home/ratings/widgets/rate_trip_prompt.dart';
import 'package:fe_sekty/ui/reusable_widget/app_back_button.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/group_details/widgets/co_rider_tile.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/group_details/widgets/driver_info_card.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/group_details/widgets/pickup_map_card.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/group_details/widgets/trip_info_tile.dart';
import 'package:fe_sekty/utils/helpers/date_time_formatter.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// N10 · Group details: تفاصيل رحلة مجموعة واحدة.
/// كل اللي بيتعرض جاي من [group] اللي اتبعت من شاشة Ride groups.
/// قبل ما الرحلة تبدأ الراكب يقدر يلغي مقعده ("Cancel seat")، والشاشة بتقفل
/// وبترجّع true عشان القائمة تتحدث.
class GroupDetailsScreen extends StatelessWidget {
  final RideGroupModel group;

  // اختياري: الشاشة اللي هتفتح الاتجاهات لما الخرائط تتربط
  final VoidCallback? onDirections;

  final RideGroupRepository repository; // لطلب "Cancel seat"

  const GroupDetailsScreen({
    super.key,
    required this.group,
    this.onDirections,
    this.repository = RideGroupRepository.instance,
  });

  // زرار الإلغاء بيظهر بس لو الرحلة لسه مبدأتش والمستخدم من ركابها
  bool get _canCancelSeat =>
      group.status.tripStatus.canCancel &&
      group.riders.any((rider) => rider.isCurrentUser);

  // مؤقتًا: رسالة بدل فتح الخرائط
  // TODO(backend): فتح الاتجاهات لمكان الركوب باستخدام
  // group.pickupLocation.latitude / longitude (خرائط جوجل أو SDK الخرائط).
  void _showDirectionsPlaceholder(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Directions will be available once maps are connected.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    // هامش أفقي متجاوب زي باقي الشاشات
    final double horizontalPadding = AppSizes.screenPadding(screenWidth);
    double size(double base) =>
        AppSizes.scaled(screenWidth, base, min: 0.88, max: 1.1);

    return Scaffold(
      backgroundColor: AppColors.beigeBackGroundColor,
      body: SafeArea(
        // المحتوى بيتسكرول فوق، و"Cancel seat" ثابت تحت مهما عدد الركاب اتغير
        child: Column(
          children: [
            Expanded(
              // الصفحة كلها بتتسكرول عشان الشاشات الصغيرة والخط الكبير ميحصلش overflow
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  AppSizes.spaceL,
                  horizontalPadding,
                  // مسافة تحت كارت الركاب عشان الزرار الثابت ميزحمهوش
                  _canCancelSeat ? AppSizes.spaceL : AppSizes.spaceXL,
                ),
                child: Center(
                  // المحتوى مبيتمدش أعرض من maxContentWidth على الشاشات الكبيرة
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppSizes.maxContentWidth,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 1. الهيدر: زرار الرجوع + الميعاد + ملخص المجموعة
                        Row(
                          children: [
                            AppBackButton(
                              onTap: () => Navigator.maybePop(context),
                            ),
                            const SizedBox(width: AppSizes.spaceM),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    DateTimeFormatter.dayAndTime(
                                      group.pickupTime,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppStyles.cardTitle.copyWith(
                                      fontSize: size(16),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    group
                                        .membersSummary, // "Karim S. + 3 riders"
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppStyles.caption.copyWith(
                                      fontSize: size(11.5),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSizes.spaceL),

                        // 1أ. رحلة رجوع لو السواق عرضها (مبيظهرش لو مفيش)
                  ReturnTripBanner(group: group),

                  // 1ب. الرحلة خلصت ← "Rate your trip" (أو "You rated this trip")
                        if (group.isCompleted) ...[
                          _RateTripSection(group: group),
                          const SizedBox(height: AppSizes.spaceM),
                        ],

                        // 2. الخريطة ومكان الركوب وزرار Directions
                        PickupMapCard(
                          address: group.pickupLocation.address,
                          note: group.pickupNote,
                          walkMinutes: group.walkMinutes,
                          onDirections:
                              onDirections ??
                              () => _showDirectionsPlaceholder(context),
                        ),
                        const SizedBox(height: AppSizes.spaceM),

                        // 3. كارت السائق (رقم التليفون نص بس)
                        DriverInfoCard(driver: group.driver),
                        const SizedBox(height: AppSizes.spaceM),

                        // 4. كارتين جنب بعض بنفس الارتفاع: ميعاد الركوب ومكانه
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: TripInfoTile(
                                  label: 'Pickup time',
                                  value: DateTimeFormatter.timeOf(
                                    group.pickupTime,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSizes.spaceM),
                              Expanded(
                                child: TripInfoTile(
                                  label: 'Your pickup',
                                  value: group.pickupPoint,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSizes.spaceL + 4),

                        // 5. عنوان "On this ride · 3 riders"
                        Text.rich(
                          TextSpan(
                            text: 'On this ride',
                            style: AppStyles.cardTitle.copyWith(
                              fontSize: size(15),
                            ),
                            children: [
                              TextSpan(
                                text:
                                    ' · ${group.riders.length} '
                                    '${group.riders.length == 1 ? 'rider' : 'riders'}',
                                style: AppStyles.cardSubtitle.copyWith(
                                  fontSize: size(13),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSizes.spaceS),

                        // 6. كارت فيه كل الركاب، وبين كل صف والتاني خط رفيع
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSizes.spaceM + 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.whiteColor,
                            borderRadius: BorderRadius.circular(
                              AppSizes.radiusM + 2,
                            ),
                            border: Border.all(
                              color: AppColors.beigeTapsColor.withValues(
                                alpha: 0.7,
                              ),
                            ),
                          ),
                          child: Column(
                            children: [
                              for (int i = 0; i < group.riders.length; i++) ...[
                                if (i > 0) // خط فاصل قبل كل راكب ما عدا الأول
                                  Divider(
                                    height: 1,
                                    color: AppColors.beigeTapsColor.withValues(
                                      alpha: 0.7,
                                    ),
                                  ),
                                CoRiderTile(rider: group.riders[i]),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // 7. "Cancel seat" مثبّت تحت الشاشة (قبل ما الرحلة تبدأ بس)،
            // برّه السكرول فمبيطلعش وينزل مع عدد الركاب
            if (_canCancelSeat)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  AppSizes.spaceS, // + spaceL تحت السكرول = 24px فوق الزرار
                  horizontalPadding,
                  AppSizes.spaceL,
                ),
                child: Center(
                  child: ConstrainedBox(
                    // نفس أقصى عرض للمحتوى فوق
                    constraints: const BoxConstraints(
                      maxWidth: AppSizes.maxContentWidth,
                    ),
                    child: _CancelSeatButton(
                      group: group,
                      repository: repository,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// زرار "Cancel seat": تأكيد ← طلب الإلغاء ← قفل الشاشة بـ true.
/// Stateful عشان يعرض التحميل أثناء الطلب.
class _CancelSeatButton extends StatefulWidget {
  final RideGroupModel group;
  final RideGroupRepository repository;

  const _CancelSeatButton({required this.group, required this.repository});

  @override
  State<_CancelSeatButton> createState() => _CancelSeatButtonState();
}

class _CancelSeatButtonState extends State<_CancelSeatButton> {
  bool _isCancelling = false;

  Future<void> _cancelSeat() async {
    if (!await _confirm() || !mounted) return;
    setState(() => _isCancelling = true);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      // الـ repository بيشيل الراكب من الرحلة في الـ store ويبعت إشعار للسواق
      // TODO: connect to updated backend (طلب إلغاء المقعد بدل الـ mock)
      await widget.repository.cancelSeat(widget.group.id);
      if (!mounted) return;
      // الرسالة بتفضل ظاهرة بعد الرجوع (الـ messenger مشترك في التطبيق)
      _show(
        messenger,
        'Your seat was cancelled. The driver has been notified.',
      );
      Navigator.pop(context, true); // القائمة تتحدث والرحلة تختفي منها
    } on TripCancellationException catch (error) {
      _show(messenger, error.message, isError: true);
    } catch (_) {
      _show(
        messenger,
        "Couldn't cancel your seat. Please try again.",
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isCancelling = false);
    }
  }

  // الـ dialog: "Cancel your seat on this ride?" ← Keep seat / Cancel seat
  Future<bool> _confirm() async {
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.whiteColor,
        title: Text(
          'Cancel your seat on this ride?',
          style: AppStyles.cardTitle,
        ),
        content: Text(
          '${widget.group.driver.name} will be notified and your seat '
          'will open up for other students.',
          style: AppStyles.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            style: TextButton.styleFrom(foregroundColor: AppColors.grayColor),
            child: const Text('Keep seat'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.redColor),
            child: const Text(
              'Cancel seat',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    return result ?? false; // القفل من برّه = Keep seat
  }

  void _show(
    ScaffoldMessengerState messenger,
    String text, {
    bool isError = false,
  }) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          backgroundColor: isError ? AppColors.redColor : null,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 84),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    // عرض الشاشة كله (الـ Column في التفاصيل بيمد العناصر stretch)
    return OutlinedButton(
      onPressed: _isCancelling ? null : _cancelSeat,
      // الشكل النهائي: خلفية أخضر غابي #06443D + نص أحمر طوبي bold أكبر شوية،
      // من غير إطار ولا أي خلفية تانية ورا النص.
      // ملحوظة: brickRedColor على الأخضر الغامق تباينه ضعيف (~1.9:1)؛ لو مش مقروء
      // غيّر اللون لـ coralRedColor (~4.7:1) أو whiteColor (~9:1).
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.brickRedColor,
        backgroundColor: AppColors.forestGreenColor,
        disabledBackgroundColor: AppColors.forestGreenColor, // أثناء التحميل
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 24),
        minimumSize: const Size.fromHeight(48), // مساحة ضغط مريحة كحد أدنى
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusM),
        ),
      ),
      child: _isCancelling
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.brickRedColor,
              ),
            )
          : Text(
              'Cancel seat',
              style: AppStyles.label.copyWith(
                color: AppColors.brickRedColor,
                fontWeight: FontWeight.w700,
                fontSize:
                    16.5, // الـ label العادي 13؛ ده أكبر عشان يبان كزرار رئيسي
                letterSpacing: 0.65,
              ),
            ),
    );
  }
}

/// شريط التقييم في التفاصيل؛ Stateful عشان يتحدث بعد الرجوع من N04.
class _RateTripSection extends StatefulWidget {
  final RideGroupModel group;

  const _RateTripSection({required this.group});

  @override
  State<_RateTripSection> createState() => _RateTripSectionState();
}

class _RateTripSectionState extends State<_RateTripSection> {
  Future<void> _openRateTrip() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RateTripScreen(group: widget.group)),
    );
    if (mounted) setState(() {}); // لو قيّم، الشريط يبقى "You rated this trip"
  }

  @override
  Widget build(BuildContext context) {
    return RateTripPrompt(
      submittedRating: TripStateStore.instance.tripRatingOf(widget.group.id),
      onRate: _openRateTrip,
    );
  }
}
