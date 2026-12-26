import 'package:fe_sekty/data/models/booked_rider_model.dart';
import 'package:fe_sekty/data/models/driver_ride_group_model.dart';
import 'package:fe_sekty/data/models/rating_model.dart';
import 'package:fe_sekty/data/services/rating_repository.dart';
import 'package:fe_sekty/data/services/trip_state_store.dart';
import 'package:fe_sekty/ui/screens/home/ratings/rate_riders/widgets/rider_rating_card.dart';
import 'package:fe_sekty/ui/screens/home/ratings/rate_riders/widgets/trip_completed_banner.dart';
import 'package:fe_sekty/ui/screens/home/ratings/widgets/rating_primary_button.dart';
import 'package:fe_sekty/ui/screens/home/ratings/widgets/rating_screen_header.dart';
import 'package:fe_sekty/utils/helpers/date_time_formatter.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// N04b · Rate your riders: السواق بيقيّم كل طالب بعد ما الرحلة تخلص.
///
/// - التقييم ممكن يبقى جزئي: "Submit N ratings" بيبعت اللي اختارله نجوم بس.
/// - "Later" (أو الرجوع) بيقفل الشاشة والمسودات بتفضل محفوظة في الذاكرة.
/// - اللي اتقيّم خلاص كارته بيتقفل، فمينفعش يتقيّم مرتين.
/// بترجع `true` مع Navigator.pop لما كل الطلاب يتقيّموا.
class RateRidersScreen extends StatefulWidget {
  final DriverRideGroupModel group;
  final RatingRepository repository;

  const RateRidersScreen({
    super.key,
    required this.group,
    this.repository = RatingRepository.instance,
  });

  @override
  State<RateRidersScreen> createState() => _RateRidersScreenState();
}

class _RateRidersScreenState extends State<RateRidersScreen> {
  final TripStateStore _store = TripStateStore.instance;

  // controller لكل طالب، بيبدأ بالتعليق المحفوظ في المسودة
  late final Map<String, TextEditingController> _commentControllers = {
    for (final rider in widget.group.riders)
      rider.id: TextEditingController(text: _draftOf(rider).comment),
  };

  bool _isSubmitting = false;

  String get _groupId => widget.group.id;
  List<BookedRiderModel> get _riders => widget.group.riders;

  RatingModel _draftOf(BookedRiderModel rider) => _store.draftFor(_groupId, rider.id);
  bool _isSubmitted(BookedRiderModel rider) => _store.isRiderRated(_groupId, rider.id);

  // اللي جاهزين يتبعتوا: لسه متقيّموش واختارلهم نجوم
  Map<String, RatingModel> get _pendingRatings => {
    for (final rider in _riders)
      if (!_isSubmitted(rider) && _draftOf(rider).hasStars) rider.id: _draftOf(rider),
  };

  int get _submittedCount => _riders.where(_isSubmitted).length;
  bool get _allSubmitted => _riders.isNotEmpty && _submittedCount == _riders.length;

  @override
  void dispose() {
    for (final controller in _commentControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  // كل تغيير بيتحفظ في المسودة على طول، عشان "Later" والرجوع ميضيعوش حاجة
  void _setStars(BookedRiderModel rider, int stars) {
    setState(() {
      _store.saveDraft(_groupId, rider.id, _draftOf(rider).copyWith(stars: stars));
    });
  }

  void _setComment(BookedRiderModel rider, String comment) {
    _store.saveDraft(_groupId, rider.id, _draftOf(rider).copyWith(comment: comment));
  }

  Future<void> _submit() async {
    final Map<String, RatingModel> pending = _pendingRatings;
    if (pending.isEmpty) return;
    setState(() => _isSubmitting = true);
    try {
      await widget.repository.rateRiders(groupId: _groupId, ratings: pending);
      if (!mounted) return;
      final int count = pending.length;
      _showMessage('Thanks! $count ${count == 1 ? 'rating' : 'ratings'} submitted.');
      if (_allSubmitted) {
        Navigator.pop(context, true); // كله اتقيّم ← نقفل الشاشة
        return;
      }
      setState(() => _isSubmitting = false); // فاضل طلاب ← نفضل هنا
    } on RatingException catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      _showMessage(e.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      _showMessage("Couldn't submit your ratings. Please try again.", isError: true);
    }
  }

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

  // نص زرار الإرسال: "Submit 1 rating" / "Submit 2 ratings" / "Submit ratings" (مقفول)
  String _submitLabel(int pending) {
    if (pending == 0) return 'Submit ratings';
    return 'Submit $pending ${pending == 1 ? 'rating' : 'ratings'}';
  }

  @override
  Widget build(BuildContext context) {
    final DriverRideGroupModel group = widget.group;
    final int pendingCount = _pendingRatings.length;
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
                // 1. الهيدر (الرجوع زي "Later": المسودات بتفضل محفوظة)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    AppSizes.spaceL,
                    horizontalPadding,
                    AppSizes.spaceS,
                  ),
                  child: RatingScreenHeader(
                    title: 'Rate your riders',
                    onBack: () => Navigator.maybePop(context),
                  ),
                ),

                // 2. الشريط الأخضر + كارت لكل طالب
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      AppSizes.spaceM,
                      horizontalPadding,
                      AppSizes.spaceL,
                    ),
                    children: [
                      TripCompletedBanner(
                        subtitle:
                            '${DateTimeFormatter.weekdayShort(group.departureTime)}'
                            ' · ${group.pickupPoint} → ${group.destination}'
                            ' · ${DateTimeFormatter.timeOf(group.departureTime)}',
                        // اللي اتبعتوا + اللي اختارلهم نجوم (زي التصميم: "1 of 3 rated")
                        ratedCount: _submittedCount + pendingCount,
                        totalCount: _riders.length,
                      ),
                      const SizedBox(height: AppSizes.spaceM),
                      if (_riders.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(AppSizes.spaceL),
                          child: Text(
                            'No riders to rate on this trip.',
                            textAlign: TextAlign.center,
                            style: AppStyles.caption,
                          ),
                        ),
                      for (final rider in _riders) ...[
                        RiderRatingCard(
                          key: ValueKey('rating_${rider.id}'),
                          rider: rider,
                          draft: _draftOf(rider),
                          isSubmitted: _isSubmitted(rider),
                          enabled: !_isSubmitting,
                          commentController: _commentControllers[rider.id]!,
                          onStarsChanged: (stars) => _setStars(rider, stars),
                          onCommentChanged: (text) => _setComment(rider, text),
                        ),
                        const SizedBox(height: AppSizes.spaceM),
                      ],
                    ],
                  ),
                ),

                // 3. تحت: "Later" + زرار الإرسال (أو "Done" لو كله اتقيّم)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    AppSizes.spaceS,
                    horizontalPadding,
                    AppSizes.spaceL,
                  ),
                  child: _allSubmitted
                      ? RatingPrimaryButton(
                          label: 'Done',
                          onPressed: () => Navigator.pop(context, true),
                        )
                      : Row(
                          children: [
                            TextButton(
                              // المسودات محفوظة في الـ store، فالقفل مش بيضيعها
                              onPressed: _isSubmitting ? null : () => Navigator.pop(context, false),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.blackColor,
                                minimumSize: const Size(72, 52),
                              ),
                              child: Text(
                                'Later',
                                style: AppStyles.label.copyWith(fontSize: 14),
                              ),
                            ),
                            const SizedBox(width: AppSizes.spaceS),
                            Expanded(
                              child: RatingPrimaryButton(
                                label: _submitLabel(pendingCount),
                                isLoading: _isSubmitting,
                                // مقفول لحد ما يختار نجوم لطالب واحد على الأقل
                                onPressed: pendingCount == 0 ? null : _submit,
                              ),
                            ),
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
