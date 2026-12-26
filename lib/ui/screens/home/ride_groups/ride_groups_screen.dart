import 'package:fe_sekty/data/models/ride_group_model.dart';
import 'package:fe_sekty/data/services/ride_group_repository.dart';
import 'package:fe_sekty/data/services/trip_state_store.dart';
import 'package:fe_sekty/ui/screens/home/ratings/rate_trip/rate_trip_screen.dart';
import 'package:fe_sekty/ui/reusable_widget/app_bottom_nav_bar.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/group_details/group_details_screen.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/widgets/groups_message_view.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/widgets/ride_group_card.dart';
import 'package:fe_sekty/data/services/ride_mode_repository.dart';
import 'package:fe_sekty/utils/helpers/app_tab_navigator.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// N09 · Ride groups (تاب Group): رحلات المجموعات القادمة اللي المستخدم منضم لها.
///
/// نقطة الربط مع الـ backend: [repository] (الافتراضي mock لحد ما الـ API يجهز).
class RideGroupsScreen extends StatefulWidget {
  final RideGroupRepository repository;

  const RideGroupsScreen({
    super.key,
    this.repository = RideGroupRepository.instance,
  });

  @override
  State<RideGroupsScreen> createState() => _RideGroupsScreenState();
}

class _RideGroupsScreenState extends State<RideGroupsScreen> {
  // الطلب الحالي؛ الـ FutureBuilder بيعرض loading / error / data حسب حالته
  late Future<List<RideGroupModel>> _groupsFuture;

  @override
  void initState() {
    super.initState();
    _groupsFuture = widget.repository.getMyRideGroups(); // تحميل أول ما الشاشة تفتح
  }

  // إعادة التحميل (زرار Try again أو السحب لتحت)
  Future<void> _reload() async {
    final Future<List<RideGroupModel>> request =
        widget.repository.getMyRideGroups();
    // بلوك {} مش => عشان setState ميرجّعش Future (Flutter بيرفض ده)
    setState(() {
      _groupsFuture = request;
    });
    try {
      await request; // مؤشر السحب يفضل ظاهر لحد ما الطلب يخلص
    } catch (_) {
      // الخطأ بيتعرض في الشاشة نفسها من الـ FutureBuilder
    }
  }

  // فتح تفاصيل الرحلة وتمرير الموديل اللي اتضغط عليه؛ وبعد الرجوع بنعيد رسم
  // الكروت (ممكن يكون قيّم الرحلة من التفاصيل)
  Future<void> _openDetails(RideGroupModel group) async {
    final bool? seatCancelled = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => GroupDetailsScreen(group: group)),
    );
    if (!mounted) return;
    // لغى مقعده ← نجيب القائمة من جديد (الرحلة تختفي)، وإلا تحديث بسيط
    seatCancelled == true ? await _reload() : setState(() {});
  }

  // فتح N04 · Rate your trip لرحلة خلصت، وبعد الرجوع الشريط بيتحول لـ "You rated"
  Future<void> _openRateTrip(RideGroupModel group) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RateTripScreen(group: group)),
    );
    if (mounted) setState(() {});
  }

  // التنقل بين التابات في الشريط السفلي (حسب الوضع المختار في Home)؛
  // replace عشان الـ stack ميكبرش مع كل تنقل بين التابات
  void _onTabSelected(AppTab tab) {
    AppTabNavigator.open(context, tab, from: AppTab.group);
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    // هامش أفقي متجاوب زي باقي الشاشات (16–28)
    final double horizontalPadding = AppSizes.screenPadding(screenWidth);

    return Scaffold(
      backgroundColor: AppColors.beigeBackGroundColor,
      bottomNavigationBar: AppBottomNavBar(
        currentTab: AppTab.group,
        disabledTabs: AppTabNavigator.disabledTabs(
          RideModeRepository.instance.cachedMode,
        ),
        onTabSelected: _onTabSelected,
      ),
      body: SafeArea(
        bottom: false, // الشريط السفلي بيتعامل مع الحافة التحتانية بنفسه
        child: Center(
          // المحتوى مبيتمدش أعرض من maxContentWidth على التابلت والشاشات الكبيرة
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSizes.maxContentWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. العنوان والوصف (ثابتين فوق، والقائمة بس هي اللي بتتسكرول)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    AppSizes.spaceXL,
                    horizontalPadding,
                    AppSizes.spaceS,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ride groups',
                        style: AppStyles.headline.copyWith(
                          fontSize: AppSizes.scaled(screenWidth, 26),
                        ),
                      ),
                      const SizedBox(height: AppSizes.spaceXS),
                      Text(
                        "See who's riding with you on each trip.",
                        style: AppStyles.cardSubtitle.copyWith(
                          fontSize: AppSizes.scaled(screenWidth, 12.5),
                        ),
                      ),
                    ],
                  ),
                ),

                // 2. المحتوى حسب حالة الطلب
                Expanded(
                  child: FutureBuilder<List<RideGroupModel>>(
                    future: _groupsFuture,
                    builder: (context, snapshot) {
                      // أ. لسه بيحمّل
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.darkGreenColor,
                          ),
                        );
                      }

                      // ب. حصل خطأ ← رسالة وزرار Try again
                      if (snapshot.hasError) {
                        return GroupsMessageView(
                          icon: Icons.wifi_off_rounded,
                          title: "Couldn't load your ride groups",
                          message: 'Check your connection and try again.',
                          actionLabel: 'Try again',
                          onAction: _reload,
                        );
                      }

                      final List<RideGroupModel> groups = snapshot.data ?? [];

                      // ج. مفيش رحلات ← رسالة توضيحية (وتقدر تسحب لتحت للتحديث)
                      if (groups.isEmpty) {
                        return RefreshIndicator(
                          color: AppColors.darkGreenColor,
                          onRefresh: _reload,
                          child: const GroupsMessageView(
                            icon: Icons.groups_outlined,
                            title: 'No ride groups yet',
                            message:
                                'Join a ride and the people riding with you '
                                'will show up here.',
                          ),
                        );
                      }

                      // د. فيه رحلات ← قائمة كروت، والسحب لتحت بيحدّثها
                      return RefreshIndicator(
                        color: AppColors.darkGreenColor,
                        onRefresh: _reload,
                        child: ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(
                            horizontalPadding,
                            AppSizes.spaceS,
                            horizontalPadding,
                            AppSizes.spaceXL,
                          ),
                          itemCount: groups.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSizes.spaceM),
                          itemBuilder: (context, index) => RideGroupCard(
                            group: groups[index],
                            onTap: () => _openDetails(groups[index]),
                            onRateTrip: () => _openRateTrip(groups[index]),
                            submittedRating: TripStateStore.instance
                                .tripRatingOf(groups[index].id),
                          ),
                        ),
                      );
                    },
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
