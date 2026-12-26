import 'package:fe_sekty/data/models/driver_ride_group_model.dart';
import 'package:fe_sekty/data/services/driver_ride_group_repository.dart';
import 'package:fe_sekty/data/services/ride_mode_repository.dart';
import 'package:fe_sekty/ui/reusable_widget/app_bottom_nav_bar.dart';
import 'package:fe_sekty/ui/screens/home/drivier/ride_groups/group_details/driver_group_details_screen.dart';
import 'package:fe_sekty/ui/screens/home/drivier/ride_groups/widgets/driver_ride_group_card.dart';
import 'package:fe_sekty/ui/screens/home/drivier/ride_groups/widgets/return_trip_sheet.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/widgets/groups_message_view.dart';
import 'package:fe_sekty/utils/helpers/app_tab_navigator.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// N06c · Ride groups (Driver): تاب Group في وضع Create a ride.
/// رحلات السواق والطلاب اللي حجزوا في كل رحلة.
///
/// نقطة الربط مع الـ backend: [repository] (الافتراضي mock لحد ما الـ API يجهز).
class DriverRideGroupsScreen extends StatefulWidget {
  final DriverRideGroupRepository repository;

  const DriverRideGroupsScreen({
    super.key,
    this.repository = DriverRideGroupRepository.instance,
  });

  @override
  State<DriverRideGroupsScreen> createState() => _DriverRideGroupsScreenState();
}

class _DriverRideGroupsScreenState extends State<DriverRideGroupsScreen> {
  // الطلب الحالي؛ الـ FutureBuilder بيعرض loading / error / data حسب حالته
  late Future<List<DriverRideGroupModel>> _groupsFuture;

  @override
  void initState() {
    super.initState();
    _groupsFuture = widget.repository.getMyDriverGroups(); // تحميل أول ما الشاشة تفتح
  }

  // إعادة التحميل (زرار Try again أو السحب لتحت)
  Future<void> _reload() async {
    final Future<List<DriverRideGroupModel>> request =
        widget.repository.getMyDriverGroups();
    // بلوك {} مش => عشان setState ميرجّعش Future
    setState(() {
      _groupsFuture = request;
    });
    try {
      await request; // مؤشر السحب يفضل ظاهر لحد ما الطلب يخلص
    } catch (_) {
      // الخطأ بيتعرض في الشاشة نفسها من الـ FutureBuilder
    }
  }

  // فتح تفاصيل الرحلة وتمرير الموديل اللي اتضغط عليه؛ وبعد الرجوع بنعيد التحميل
  // عشان شارة الحالة تتحدث (لو الرحلة بدأت أو خلصت)
  Future<void> _openDetails(DriverRideGroupModel group) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DriverGroupDetailsScreen(
          group: group,
          repository: widget.repository,
        ),
      ),
    );
    if (mounted) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final double horizontalPadding = AppSizes.screenPadding(screenWidth);

    return Scaffold(
      backgroundColor: AppColors.beigeBackGroundColor,
      // الشاشة دي للسواق، فـ Ride باهت ومقفول
      bottomNavigationBar: AppBottomNavBar(
        currentTab: AppTab.group,
        disabledTabs: AppTabNavigator.disabledTabs(RideMode.create),
        onTabSelected: (tab) => AppTabNavigator.open(
          context,
          tab,
          from: AppTab.group,
          mode: RideMode.create,
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: Center(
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
                        'Students who booked your rides.',
                        style: AppStyles.cardSubtitle.copyWith(
                          fontSize: AppSizes.scaled(screenWidth, 12.5),
                        ),
                      ),
                    ],
                  ),
                ),

                // 2. المحتوى حسب حالة الطلب
                Expanded(
                  child: FutureBuilder<List<DriverRideGroupModel>>(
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

                      final List<DriverRideGroupModel> groups =
                          snapshot.data ?? [];

                      // ج. مفيش حجوزات ← رسالة توضيحية (وتقدر تسحب للتحديث)
                      if (groups.isEmpty) {
                        return RefreshIndicator(
                          color: AppColors.darkGreenColor,
                          onRefresh: _reload,
                          child: const GroupsMessageView(
                            icon: Icons.groups_outlined,
                            title: 'No bookings yet',
                            message:
                                'When students book your rides, '
                                'they will show up here.',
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
                          itemBuilder: (context, index) => DriverRideGroupCard(
                            group: groups[index],
                            onTap: () => _openDetails(groups[index]),
                            // ⇄ رحلة رجوع (مش للرحلات الملغية)
                            onSwap:
                                groups[index].status ==
                                    DriverRideGroupStatus.cancelled
                                ? null
                                : () => showReturnTripSheet(
                                    context,
                                    group: groups[index],
                                  ),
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
