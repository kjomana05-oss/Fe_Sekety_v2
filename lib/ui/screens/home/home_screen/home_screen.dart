import 'package:fe_sekty/api/api_client.dart';
import 'package:fe_sekty/data/models/location_model.dart';
import 'package:fe_sekty/data/services/car_setup_repository.dart';
import 'package:fe_sekty/data/services/location_service.dart';
import 'package:fe_sekty/data/services/notification_repository.dart';
import 'package:fe_sekty/data/services/ride_mode_repository.dart';
import 'package:fe_sekty/ui/reusable_widget/app_bottom_nav_bar.dart';
import 'package:fe_sekty/ui/screens/home/home_screen/widgets/home_header.dart';
import 'package:fe_sekty/ui/screens/home/home_screen/widgets/map_preview_card.dart';
import 'package:fe_sekty/ui/screens/home/home_screen/widgets/role_action_card.dart';
import 'package:fe_sekty/utils/helpers/app_tab_navigator.dart';
import 'package:fe_sekty/utils/resources/app_assets.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_routes.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';

/// N01 · Home: ترحّب بالمستخدم، وتعرض موقعه، وتتيح له الانضمام إلى رحلة أو
/// إنشاء رحلة.
///
/// نقاط الربط مع الـ backend:
/// * [locationService]: مصدر بيانات "My location" وزر Update.
/// * [onJoinRide] / [onCreateRide] / [onNotificationsTap]: تستبدل التنقل
///   الافتراضي عندما تصبح الـ flows الحقيقية جاهزة.
///   (Join a ride مفيهوش تنقل افتراضي: [onJoinRide] بيتنادي بعد الاختيار بس)
/// * [hasUnreadNotifications]: تثبّت النقطة الحمراء على الجرس (للاختبارات)؛
///   لو null (الافتراضي) النقطة بتتبع عدد الإشعارات اللي متقريتش في [notificationRepository].
class HomeScreen extends StatefulWidget {
  final LocationService locationService;
  final VoidCallback? onJoinRide;
  final VoidCallback? onCreateRide;
  final VoidCallback? onNotificationsTap;
  final bool? hasUnreadNotifications;

  const HomeScreen({
    super.key,
    this.locationService = const MockLocationService(),
    this.onJoinRide,
    this.onCreateRide,
    this.onNotificationsTap,
    this.hasUnreadNotifications,
    this.notificationRepository = NotificationRepository.instance,
    // mock أو الـ API حسب USE_MOCK_API (من PR #4)
    this.carSetupRepository = defaultCarSetupRepository,
    this.rideModeRepository = RideModeRepository.instance,
  });

  /// يحدد ما إذا كان "Create a ride" سيفتح إعداد السيارة (لمرة واحدة) أولًا.
  final CarSetupRepository carSetupRepository;

  // بيحفظ ويرجّع الكارت المختار (Join / Create) عشان يفضل أخضر بعد الرجوع
  // لـ Home أو إعادة فتح التطبيق
  final RideModeRepository rideModeRepository;

  // مصدر عدد الإشعارات اللي متقريتش (النقطة على الجرس)
  final NotificationRepository notificationRepository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  LocationModel? _location; // null حتى يصل أول موقع
  bool _isUpdatingLocation = false; // يُظهر مؤشر التحميل في زر Update

  // الكارت الأخضر حاليًا. بيبدأ من القيمة المتخزنة في الذاكرة (main قراها من
  // الجهاز قبل أول frame)، فمفيش وميض؛ ولو مفيش اختيار محفوظ بيبقى join
  late RideMode _selectedMode = widget.rideModeRepository.cachedMode;

  @override
  void initState() {
    super.initState();
    _updateLocation(); // جلب الموقع فور فتح الشاشة
    _restoreSelectedMode();
  }

  // احتياطي: لو الشاشة اتفتحت قبل ما القيمة المحفوظة تتقري (زي الاختبارات)،
  // نقراها ونحدّث الكارت مرة واحدة لو طلعت مختلفة
  Future<void> _restoreSelectedMode() async {
    final RideMode saved = await widget.rideModeRepository.loadMode();
    if (mounted && saved != _selectedMode) {
      setState(() => _selectedMode = saved);
    }
  }

  // الضغط على أي كارت: يتلوّن أخضر فورًا ويتحفظ على الجهاز، وبعدين نكمّل
  // التنقل العادي. الحفظ مش بيأخر التنقل (القيمة بتتسجل في الذاكرة على طول)
  void _selectMode(RideMode mode) {
    if (_selectedMode != mode) setState(() => _selectedMode = mode);
    widget.rideModeRepository.saveMode(mode);
  }

  // "Join a ride": بيلوّن الكارت أخضر ويحفظ join بس، ومن غير أي تنقل
  // (المستخدم بيفضل في Home)
  void _onJoinRideTap() {
    _selectMode(RideMode.join);
    // الـ callback بيتنادي بس لو اتبعت صراحةً (اختبارات أو override)؛
    // غير كده مفيش حاجة تانية تحصل بعد الحفظ
    widget.onJoinRide?.call();
  }

  // "Create a ride": اختيار create ثم flow إنشاء الرحلة القديم (إعداد العربية
  // أول مرة ثم Create Ride). Home فاضلة تحت في الـ stack بنفس الاختيار، ولو
  // اتبنت من جديد بتاخده من الـ repository
  void _onCreateRideTap() {
    _selectMode(RideMode.create);
    final VoidCallback? onCreateRide = widget.onCreateRide;
    if (onCreateRide != null) {
      onCreateRide();
    } else {
      _onCreateRide();
    }
  }

  Future<void> _updateLocation() async {
    if (_isUpdatingLocation) return; // منع الطلبات المتكررة أثناء التحديث
    setState(() => _isUpdatingLocation = true);
    try {
      final LocationModel location = await widget.locationService
          .getCurrentLocation();
      if (!mounted) return;
      setState(() => _location = location);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Couldn't update your location.")),
      );
    } finally {
      if (mounted) setState(() => _isUpdatingLocation = false);
    }
  }

  void _openRoute(String routeName) => Navigator.pushNamed(context, routeName); // push فوق Home حتى يعود Back إليها

  // فتح N07؛ الضغط على إشعار ممكن يغيّر الوضع (Join / Create)، فبعد الرجوع
  // بنحدّث الكارت الأخضر والتابات من القيمة المحفوظة
  Future<void> _openNotifications() async {
    await Navigator.pushNamed(context, AppRoutes.notificationScreenRouteName);
    if (!mounted) return;
    final RideMode mode = widget.rideModeRepository.cachedMode;
    if (mode != _selectedMode) setState(() => _selectedMode = mode);
  }

  /// السائق لأول مرة يُعدّ سيارته قبل إنشاء رحلة؛ بعد ذلك ينتقل
  /// "Create a ride" مباشرة إلى شاشة Create Ride.
  Future<void> _onCreateRide() async {
    final bool setupDone;
    try {
      setupDone = await widget.carSetupRepository.isCarSetupCompleted();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(error is ApiException
            ? error.message
            : "Couldn't check your car details. Try again."),
      ));
      return;
    }
    if (!mounted) return;
    _openRoute(
      setupDone ? AppRoutes.createRideRouteName : AppRoutes.yourCarRouteName,
    );
  }

  // التابات حسب الكارت المختار: Join ← شاشات الراكب، و Create ← Ride مقفول
  // و Group بيفتح شاشة السواق (القواعد كلها في AppTabNavigator)
  void _onTabSelected(AppTab tab) {
    AppTabNavigator.open(
      context,
      tab,
      from: AppTab.home,
      mode: _selectedMode,
      replace: false, // push فوق Home حتى يعود Back إليها
    );
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final double horizontalPadding = AppSizes.screenPadding(screenWidth); // هامش أفقي يتناسب مع عرض الشاشة

    return Scaffold(
      backgroundColor: AppColors.beigeBackGroundColor,
      bottomNavigationBar: AppBottomNavBar(
        currentTab: AppTab.home,
        // Ride بيبهت أول ما يتختار Create a ride
        disabledTabs: AppTabNavigator.disabledTabs(_selectedMode),
        onTabSelected: _onTabSelected,
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            AppSizes.spaceL,
            horizontalPadding,
            AppSizes.spaceXL,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSizes.maxContentWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // النقطة على الجرس بتسمع لعدد اللي متقريتش وتتحدث لوحدها
                  ValueListenableBuilder<int>(
                    valueListenable:
                        widget.notificationRepository.unreadCount,
                    builder: (context, unread, _) => HomeHeader(
                      hasUnreadNotifications:
                          widget.hasUnreadNotifications ?? unread > 0,
                      onNotificationsTap:
                          widget.onNotificationsTap ?? _openNotifications,
                    ),
                  ),
                  const SizedBox(height: AppSizes.spaceXL),
                  const Text('Welcome back', style: AppStyles.greeting),
                  const SizedBox(height: AppSizes.spaceXS),
                  Text(
                    'How are you riding today?',
                    style: AppStyles.headline.copyWith(
                      fontSize: AppSizes.scaled(screenWidth, 26),
                    ),
                  ),
                  const SizedBox(height: AppSizes.spaceL + 4),
                  MapPreviewCard(
                    location: _location,
                    isUpdating: _isUpdatingLocation,
                    onUpdate: _updateLocation,
                  ),
                  const SizedBox(height: AppSizes.spaceL),
                  // IntrinsicHeight يُبقي البطاقتين بنفس الارتفاع حتى لو
                  // التفّ النص الفرعي لإحداهما على أسطر أكثر.
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: RoleActionCard(
                            iconAsset: AppAssets.student_icon,
                            title: 'Join a ride',
                            subtitle: "I'm a student. Find a seat near me",
                            // أخضر لو ده الاختيار الحالي
                            highlighted: _selectedMode == RideMode.join,
                            onTap: _onJoinRideTap,
                          ),
                        ),
                        const SizedBox(width: AppSizes.spaceM),
                        Expanded(
                          child: RoleActionCard(
                            iconAsset: AppAssets.driver_icon,
                            title: 'Create a ride',
                            subtitle: "I'm a driver. Offer my seats",
                            // أخضر لو ده الاختيار الحالي
                            highlighted: _selectedMode == RideMode.create,
                            onTap: _onCreateRideTap,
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
      ),
    );
  }
}
