import 'package:fe_sekty/data/services/ride_mode_repository.dart';
import 'package:fe_sekty/ui/screens/home/home_screen/home_screen.dart';
import 'package:fe_sekty/ui/screens/home/home_screen/widgets/role_action_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// repository في الذاكرة للاختبارات: بنتحكم في القيمة المحفوظة ونتابع الحفظ
class _FakeRideModeRepository implements RideModeRepository {
  RideMode? saved; // آخر قيمة اتحفظت (null = مفيش اختيار)

  _FakeRideModeRepository([this.saved]);

  @override
  RideMode get cachedMode => saved ?? RideMode.join;

  @override
  Future<RideMode> loadMode() async => cachedMode;

  @override
  Future<void> saveMode(RideMode mode) async => saved = mode;
}

// بيعدّ الشاشات اللي اتعملها push (عشان نتأكد إن Join مبينقلش لحتة)
class _PushCounter extends NavigatorObserver {
  int pushes = 0;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushes++;
  }
}

// فتح Home بمقاس موبايل. onJoin اختياري: من غيره بنختبر السلوك الحقيقي
// (من غير تنقل)؛ وonCreate بيتبدل بـ callback عشان ميفتحش flow العربية
Future<void> _pumpHome(
  WidgetTester tester,
  RideModeRepository repository, {
  VoidCallback? onJoin,
  VoidCallback? onCreate,
  NavigatorObserver? observer,
}) async {
  tester.view.physicalSize = const Size(1080, 2424);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      navigatorObservers: [?observer],
      home: HomeScreen(
        rideModeRepository: repository,
        onJoinRide: onJoin,
        onCreateRide: onCreate ?? () {},
      ),
    ),
  );
}

// هل الكارت اللي عنوانه [title] هو الأخضر؟
bool _isHighlighted(WidgetTester tester, String title) => tester
    .widget<RoleActionCard>(
      find.ancestor(of: find.text(title), matching: find.byType(RoleActionCard)),
    )
    .highlighted;

void main() {
  testWidgets('first open with no saved choice highlights Join a ride', (
    tester,
  ) async {
    await _pumpHome(tester, _FakeRideModeRepository());
    await tester.pump(); // أول frame بس: لازم يكون صح من غير انتظار
    expect(_isHighlighted(tester, 'Join a ride'), isTrue);
    expect(_isHighlighted(tester, 'Create a ride'), isFalse);
    await tester.pumpAndSettle();
  });

  testWidgets('saved create choice is highlighted from the first frame', (
    tester,
  ) async {
    await _pumpHome(tester, _FakeRideModeRepository(RideMode.create));
    expect(_isHighlighted(tester, 'Create a ride'), isTrue);
    expect(_isHighlighted(tester, 'Join a ride'), isFalse);
    await tester.pumpAndSettle();
  });

  testWidgets('tapping Create a ride highlights it, saves it and navigates', (
    tester,
  ) async {
    final repository = _FakeRideModeRepository();
    int createTaps = 0;
    await _pumpHome(tester, repository, onCreate: () => createTaps++);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create a ride'));
    await tester.pump();

    expect(_isHighlighted(tester, 'Create a ride'), isTrue);
    expect(_isHighlighted(tester, 'Join a ride'), isFalse);
    expect(repository.saved, RideMode.create);
    expect(createTaps, 1); // الـ flow القديم لسه بيشتغل
  });

  testWidgets('tapping Join a ride saves join and stays on Home', (
    tester,
  ) async {
    final repository = _FakeRideModeRepository(RideMode.create);
    final observer = _PushCounter();
    // من غير onJoin: ده السلوك الحقيقي في التطبيق
    await _pumpHome(tester, repository, observer: observer);
    await tester.pumpAndSettle();
    final int pushesBefore = observer.pushes; // الـ push الأولاني بتاع Home نفسها

    await tester.tap(find.text('Join a ride'));
    await tester.pumpAndSettle();

    expect(_isHighlighted(tester, 'Join a ride'), isTrue);
    expect(_isHighlighted(tester, 'Create a ride'), isFalse);
    expect(repository.saved, RideMode.join);
    // مفيش أي شاشة جديدة، وHome لسه ظاهرة
    expect(observer.pushes, pushesBefore);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('How are you riding today?'), findsOneWidget);
  });

  testWidgets('onJoinRide override is still called after selecting join', (
    tester,
  ) async {
    final repository = _FakeRideModeRepository(RideMode.create);
    int joinTaps = 0;
    await _pumpHome(tester, repository, onJoin: () => joinTaps++);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Join a ride'));
    await tester.pump();

    expect(repository.saved, RideMode.join);
    expect(joinTaps, 1);
  });

  group('SharedPrefsRideModeRepository', () {
    const repository = SharedPrefsRideModeRepository();

    test('defaults to join when nothing is saved', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await repository.loadMode(), RideMode.join);
    });

    test('saved choice is read back (survives a restart)', () async {
      SharedPreferences.setMockInitialValues({});
      await repository.saveMode(RideMode.create);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('home_ride_mode'), 'create');
      expect(await repository.loadMode(), RideMode.create);
      expect(repository.cachedMode, RideMode.create);
    });

    test('unknown stored value falls back to join', () async {
      SharedPreferences.setMockInitialValues({'home_ride_mode': 'banana'});
      expect(await repository.loadMode(), RideMode.join);
    });
  });
}
