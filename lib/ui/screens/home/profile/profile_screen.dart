import 'package:fe_sekty/data/models/user_profile_model.dart';
import 'package:fe_sekty/data/services/car_media_picker.dart';
import 'package:fe_sekty/data/services/profile_repository.dart';
import 'package:fe_sekty/data/services/ride_mode_repository.dart';
import 'package:fe_sekty/data/services/session_store.dart';
import 'package:fe_sekty/ui/reusable_widget/app_bottom_nav_bar.dart';
import 'package:fe_sekty/ui/reusable_widget/app_input_field.dart';
import 'package:fe_sekty/ui/reusable_widget/form_field_label.dart';
import 'package:fe_sekty/ui/screens/home/drivier/your_car/widgets/media_source_sheet.dart';
import 'package:fe_sekty/ui/screens/home/profile/widgets/profile_avatar.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/widgets/groups_message_view.dart';
import 'package:fe_sekty/utils/helpers/app_tab_navigator.dart';
import 'package:fe_sekty/utils/helpers/validators.dart';
import 'package:fe_sekty/utils/resources/app_colors.dart';
import 'package:fe_sekty/utils/resources/app_routes.dart';
import 'package:fe_sekty/utils/resources/app_sizes.dart';
import 'package:fe_sekty/utils/resources/app_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // FilteringTextInputFormatter

/// تاب Profile: بيانات المستخدم اللي عامل تسجيل دخول (من [SessionStore]):
/// الصورة (قابلة للتغيير، والحروف الأولى من اسمه لو مفيش صورة)، والاسم وإيميل
/// الجامعة للقراءة بس (عشان الثقة بين الطلاب)، ورقم التليفون قابل للتعديل.
/// تاب مستقل، فمفيش زرار رجوع.
class ProfileScreen extends StatefulWidget {
  final ProfileRepository repository; // لحفظ التليفون ورفع الصورة
  final CarMediaPicker picker; // نفس الـ picker المؤقت بتاع Your car

  const ProfileScreen({
    super.key,
    this.repository = ProfileRepository.instance,
    this.picker = const MockCarMediaPicker(),
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final SessionStore _session = SessionStore.instance;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final FocusNode _phoneFocus = FocusNode();

  bool _isUploadingPhoto = false;
  bool _isSavingPhone = false;

  @override
  void initState() {
    super.initState();
    _fillFromSession();
    // لو بيانات الجلسة اتغيرت (من شاشة تانية مثلًا) الخانات تتحدث
    _session.currentUser.addListener(_onSessionChanged);
    // الزرار (Save ↔ القلم) بيتغير مع كل حرف
    _phoneController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _session.currentUser.removeListener(_onSessionChanged);
    _emailController.dispose();
    _phoneController.dispose();
    _phoneFocus.dispose();
    super.dispose();
  }

  // الخانات من المستخدم الحالي
  // TODO: connect to updated backend (البيانات هتيجي من GET /me وتتحفظ في الجلسة)
  void _fillFromSession() {
    final UserProfile? user = _session.user;
    _emailController.text = user?.email ?? '';
    _phoneController.text = user?.formattedPhone ?? '';
  }

  void _onSessionChanged() {
    if (!mounted) return;
    // منكتبش فوق رقم المستخدم لسه بيعدّله
    if (!_isPhoneChanged) _phoneController.text = _session.user?.formattedPhone ?? '';
    _emailController.text = _session.user?.email ?? '';
    setState(() {});
  }

  // الرقم اتغير عن المحفوظ في الجلسة؟ (بعد التوحيد عشان المسافات متفرقش)
  bool get _isPhoneChanged {
    final UserProfile? user = _session.user;
    return user != null &&
        Validators.normalizeEgyptianPhone(_phoneController.text) != user.phone;
  }

  // حفظ رقم التليفون بعد التحقق؛ الـ repository بيحدّث الجلسة المشتركة
  Future<void> _savePhone() async {
    if (!_isPhoneChanged || _isSavingPhone) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSavingPhone = true);
    try {
      final UserProfile updated = await widget.repository.updatePhone(
        Validators.normalizeEgyptianPhone(_phoneController.text),
      );
      if (!mounted) return;
      _phoneController.text = updated.formattedPhone; // بالشكل الموحد
      _phoneFocus.unfocus();
      _showMessage('Phone number updated.');
    } catch (_) {
      if (mounted) {
        _showMessage("Couldn't update your phone number. Try again.", isError: true);
      }
    } finally {
      if (mounted) setState(() => _isSavingPhone = false);
    }
  }

  // تغيير الصورة: الكاميرا أو المعرض ← رفع ← الجلسة تتحدث والدايرة معاها
  Future<void> _changePhoto() async {
    final MediaSource? source = await showMediaSourceSheet(
      context,
      title: 'Profile photo',
    );
    if (source == null || !mounted) return;
    setState(() => _isUploadingPhoto = true);
    try {
      final PickedMediaFile? file = await widget.picker.pick(
        source,
        label: 'profile_photo',
      );
      if (file == null) return; // المستخدم لغى الاختيار
      await widget.repository.updatePhoto(file);
      if (mounted) _showMessage('Profile photo updated.');
    } catch (_) {
      if (mounted) {
        _showMessage("Couldn't update your photo. Try again.", isError: true);
      }
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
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
    return Scaffold(
      backgroundColor: AppColors.beigeBackGroundColor,
      bottomNavigationBar: AppBottomNavBar(
        currentTab: AppTab.profile,
        disabledTabs: AppTabNavigator.disabledTabs(
          RideModeRepository.instance.cachedMode,
        ),
        onTabSelected: (tab) =>
            AppTabNavigator.open(context, tab, from: AppTab.profile),
      ),
      body: SafeArea(
        bottom: false,
        child: _session.user == null ? _signedOut() : _profile(_session.user!),
      ),
    );
  }

  // مفيش تسجيل دخول (مثلًا التطبيق اتفتح على Home من غير Sign in)
  Widget _signedOut() => GroupsMessageView(
    icon: Icons.person_outline_rounded,
    title: "You're not signed in",
    message: 'Sign in with your university email to see your profile.',
    actionLabel: 'Sign in',
    onAction: () => Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.signInRouteName,
      (route) => false,
    ),
  );

  Widget _profile(UserProfile user) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final double horizontalPadding = AppSizes.screenPadding(screenWidth);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        AppSizes.spaceXL * 2, // مفيش زرار رجوع، فالصورة بتنزل شوية
        horizontalPadding,
        AppSizes.spaceXL,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. الصورة (قابلة للتغيير، والحروف الأولى من الاسم لو مفيش صورة)
                Center(
                  child: ProfileAvatar(
                    initials: user.initials,
                    photoUrl: user.photoUrl,
                    isUploading: _isUploadingPhoto,
                    onEdit: _changePhoto,
                  ),
                ),
                const SizedBox(height: AppSizes.spaceL),

                // 2. الاسم: للقراءة بس (مفيش قلم) عشان الثقة والتحقق
                Text(
                  user.fullName,
                  textAlign: TextAlign.center,
                  style: AppStyles.cardTitle.copyWith(
                    fontSize: AppSizes.scaled(screenWidth, 20),
                  ),
                ),
                const SizedBox(height: AppSizes.spaceXL),

                // 3. إيميل الجامعة: العنوان فوق الخانة، والخانة للقراءة بس وعليها قفل
                const FormFieldLabel('University email'),
                AppInputField(
                  key: const ValueKey('profile_email_field'),
                  controller: _emailController,
                  hintText: '',
                  readOnly: true,
                  textCapitalization: TextCapitalization.none,
                  suffixIcon: Tooltip(
                    message:
                        'Your university email verifies you and can’t be changed.',
                    triggerMode: TooltipTriggerMode.tap,
                    child: Icon(
                      Icons.lock_outline_rounded,
                      size: 18,
                      semanticLabel: 'Read only',
                      color: AppColors.grayColor.withValues(alpha: 0.6),
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.spaceL),

                // 4. رقم التليفون: قابل للتعديل، وSave بيظهر جوه الخانة لما يتغير
                const FormFieldLabel('Phone number'),
                AppInputField(
                  key: const ValueKey('profile_phone_field'),
                  controller: _phoneController,
                  focusNode: _phoneFocus,
                  hintText: '010 1234 5678',
                  keyboardType: TextInputType.phone,
                  textCapitalization: TextCapitalization.none,
                  // أرقام ومسافات و+ بس، وطول معقول لـ "+20 100 000 0000"
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
                    LengthLimitingTextInputFormatter(16),
                  ],
                  validator: Validators.profilePhone,
                  onFieldSubmitted: (_) => _savePhone(),
                  suffixIcon: _phoneSuffix(),
                ),
                const SizedBox(height: AppSizes.spaceS),
                Text(
                  'Shown to the people on your trips so they can reach you.',
                  style: AppStyles.caption,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // آخر خانة التليفون: Save لما الرقم يتغير، وإلا قلم يوضح إنها قابلة للتعديل
  Widget _phoneSuffix() {
    if (_isSavingPhone) {
      return const Padding(
        padding: EdgeInsets.all(AppSizes.spaceM + 2),
        child: SizedBox.square(
          dimension: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.darkGreenColor,
          ),
        ),
      );
    }
    if (_isPhoneChanged) {
      return Padding(
        padding: const EdgeInsets.only(right: AppSizes.spaceXS),
        child: TextButton(
          onPressed: _savePhone,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.darkGreenColor,
            minimumSize: const Size(56, 44), // مساحة ضغط مريحة
          ),
          child: Text(
            'Save',
            style: AppStyles.label.copyWith(color: AppColors.darkGreenColor),
          ),
        ),
      );
    }
    return IconButton(
      tooltip: 'Edit phone number',
      onPressed: () => _phoneFocus.requestFocus(),
      icon: const Icon(
        Icons.edit_outlined,
        size: 18,
        color: AppColors.darkGreenColor,
      ),
    );
  }
}
