import 'package:fe_sekty/data/models/rating_model.dart';
import 'package:fe_sekty/data/models/ride_group_model.dart';
import 'package:fe_sekty/data/services/rating_repository.dart';
import 'package:fe_sekty/data/services/trip_state_store.dart';
import 'package:fe_sekty/ui/screens/home/ratings/widgets/rating_comment_field.dart';
import 'package:fe_sekty/ui/screens/home/ratings/widgets/rating_primary_button.dart';
import 'package:fe_sekty/ui/screens/home/ratings/widgets/rating_screen_header.dart';
import 'package:fe_sekty/ui/screens/home/ratings/widgets/star_rating_bar.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/widgets/initials_avatar.dart';
import 'package:fe_sekty/utils/helpers/date_time_formatter.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// N04 · Rate your trip: الراكب بيقيّم السواق بعد ما الرحلة تخلص.
/// بترجع `true` مع Navigator.pop لو التقييم اتبعت.
/// لو الراكب قيّم الرحلة دي قبل كده (hasRatedByMe) بتتعرض للقراءة بس.
class RateTripScreen extends StatefulWidget {
  final RideGroupModel group;
  final RatingRepository repository;

  const RateTripScreen({
    super.key,
    required this.group,
    this.repository = RatingRepository.instance,
  });

  @override
  State<RateTripScreen> createState() => _RateTripScreenState();
}

class _RateTripScreenState extends State<RateTripScreen> {
  final TripStateStore _store = TripStateStore.instance;
  late final TextEditingController _commentController;

  late int _stars; // النجوم المختارة
  bool _isSubmitting = false;

  // التقييم اللي اتبعت قبل كده (null = لسه)
  RatingModel? get _submitted => _store.tripRatingOf(widget.group.id);

  @override
  void initState() {
    super.initState();
    // لو اتقيّمت قبل كده بنعرض نفس التقييم
    _stars = _submitted?.stars ?? 0;
    _commentController = TextEditingController(text: _submitted?.comment ?? '');
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _isSubmitting = true);
    try {
      await widget.repository.rateTrip(
        groupId: widget.group.id,
        driverId: widget.group.driver.id,
        rating: RatingModel(stars: _stars, comment: _commentController.text),
      );
      if (!mounted) return;
      _showMessage('Thanks! Your rating was submitted.');
      Navigator.pop(context, true);
    } on RatingException catch (e) {
      // مثلًا اتبعت قبل كده: نحدّث الشاشة عشان تتقفل
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      _showMessage(e.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      _showMessage("Couldn't submit your rating. Please try again.", isError: true);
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

  @override
  Widget build(BuildContext context) {
    final RideGroupModel group = widget.group;
    final bool alreadyRated = _submitted != null;
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final double horizontalPadding = AppSizes.screenPadding(screenWidth);
    double size(double base) =>
        AppSizes.scaled(screenWidth, base, min: 0.88, max: 1.1);

    return Scaffold(
      backgroundColor: AppColors.beigeBackGroundColor,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. الهيدر
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    AppSizes.spaceL,
                    horizontalPadding,
                    AppSizes.spaceS,
                  ),
                  child: RatingScreenHeader(
                    title: 'Rate your trip',
                    onBack: () => Navigator.maybePop(context),
                  ),
                ),

                // 2. كارت السواق + النجوم + التعليق (بيتسكرول مع الكيبورد)
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      AppSizes.spaceM,
                      horizontalPadding,
                      AppSizes.spaceL,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(AppSizes.spaceM + 2),
                      decoration: BoxDecoration(
                        color: AppColors.whiteColor,
                        borderRadius: BorderRadius.circular(AppSizes.radiusM + 2),
                        border: Border.all(
                          color: AppColors.beigeTapsColor.withValues(alpha: 0.7),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // أ. السواق: الأفاتار + الاسم + "Thu · Makram Ebeid → Cairo Univ."
                          Row(
                            children: [
                              InitialsAvatar(
                                initials: group.driver.initials,
                                diameter: size(40),
                              ),
                              const SizedBox(width: AppSizes.spaceM),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      group.driver.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppStyles.cardTitle.copyWith(
                                        fontSize: size(15),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${DateTimeFormatter.weekdayShort(group.pickupTime)}'
                                      ' · ${group.pickupPoint} → ${group.destination}',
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
                          const SizedBox(height: AppSizes.spaceM + 2),

                          // ب. النجوم (مقفولة لو اتقيّمت قبل كده)
                          StarRatingBar(
                            value: _stars,
                            height: size(44),
                            onChanged: alreadyRated || _isSubmitting
                                ? null
                                : (stars) => setState(() => _stars = stars),
                          ),
                          const SizedBox(height: AppSizes.spaceS),

                          // ج. كلمة التقييم تحت النجوم، مثل "Great"
                          Text(
                            _stars == 0 ? 'Tap a star to rate' : RatingModel.labelFor(_stars),
                            textAlign: TextAlign.center,
                            style: AppStyles.label.copyWith(
                              color: _stars == 0
                                  ? AppColors.grayColor
                                  : AppColors.darkGreenColor,
                              fontSize: size(12.5),
                            ),
                          ),
                          const SizedBox(height: AppSizes.spaceM),

                          // د. التعليق الاختياري
                          RatingCommentField(
                            controller: _commentController,
                            hint: 'Smooth ride, on time.',
                            enabled: !alreadyRated && !_isSubmitting,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // 3. زرار الإرسال ثابت تحت
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    AppSizes.spaceS,
                    horizontalPadding,
                    AppSizes.spaceL,
                  ),
                  child: RatingPrimaryButton(
                    label: alreadyRated ? 'Rating submitted' : 'Submit rating',
                    isLoading: _isSubmitting,
                    // مقفول لو مفيش نجوم أو اتقيّمت قبل كده (منع التكرار)
                    onPressed: alreadyRated || _stars == 0 ? null : _submit,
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
