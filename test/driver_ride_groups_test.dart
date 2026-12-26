import 'package:fe_sekty/data/models/booked_rider_model.dart';
import 'package:fe_sekty/data/models/driver_ride_group_model.dart';
import 'package:fe_sekty/data/services/driver_ride_group_repository.dart';
import 'package:fe_sekty/data/services/ride_mode_repository.dart';
import 'package:fe_sekty/data/services/trip_state_store.dart';
import 'package:fe_sekty/ui/screens/home/drivier/ride_groups/driver_ride_groups_screen.dart';
import 'package:fe_sekty/ui/screens/home/drivier/ride_groups/group_details/driver_group_details_screen.dart';
import 'package:fe_sekty/ui/screens/home/drivier/ride_groups/group_details/widgets/booked_rider_tile.dart';
import 'package:fe_sekty/ui/screens/home/home_screen/home_screen.dart';
import 'package:fe_sekty/ui/screens/home/ratings/rate_riders/rate_riders_screen.dart';
import 'package:fe_sekty/utils/helpers/app_tab_navigator.dart';
import 'package:fe_sekty/utils/resources/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// الرحلات التجريبية نفسها (بنفس شكل رد الـ API)
List<DriverRideGroupModel> _mockGroups() =>
    DriverRideGroupMockData.json.map(DriverRideGroupModel.fromJson).toList();

// repository للاختبارات: بنتحكم في الرد ونعدّ الطلبات
class _FakeDriverRepository implements DriverRideGroupRepository {
  List<DriverRideGroupModel> groups;
  bool fail; // true = الطلب يفشل
  int loadCalls = 0;
  final List<String> startedTrips = [];
  final List<String> endedTrips = [];

  _FakeDriverRepository({List<DriverRideGroupModel>? groups, this.fail = false})
    : groups = groups ?? _mockGroups();

  @override
  Future<List<DriverRideGroupModel>> getMyDriverGroups() async {
    loadCalls++;
    await Future.delayed(const Duration(milliseconds: 50));
    if (fail) throw Exception('offline');
    return groups;
  }

  @override
  Future<void> startTrip(String groupId) async {
    await Future.delayed(const Duration(milliseconds: 50));
    startedTrips.add(groupId);
  }

  @override
  Future<void> endTrip(String groupId) async {
    await Future.delayed(const Duration(milliseconds: 50));
    endedTrips.add(groupId);
  }

  final List<String> cancelledTrips = [];

  @override
  Future<void> cancelTrip(String groupId) async {
    await Future.delayed(const Duration(milliseconds: 50));
    cancelledTrips.add(groupId);
  }
}

// repository وضع Home في الذاكرة
class _FakeModeRepository implements RideModeRepository {
  RideMode mode;
  _FakeModeRepository(this.mode);

  @override
  RideMode get cachedMode => mode;

  @override
  Future<RideMode> loadMode() async => mode;

  @override
  Future<void> saveMode(RideMode newMode) async => mode = newMode;
}

// مقاس موبايل عادي، أو صغير بخط كبير لاختبار الـ overflow
void _setPhone(WidgetTester tester, {Size size = const Size(390, 844)}) {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Widget _app(Widget home, {double textScale = 1.0, Map<String, WidgetBuilder>? routes}) =>
    MaterialApp(
      routes: routes ?? const {},
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: home,
    );

void main() {
  // كل اختبار يبدأ بحالة رحلات فاضية (الـ store في الذاكرة ومشترك)
  setUp(TripStateStore.instance.reset);

  group('DriverRideGroupModel', () {
    test('JSON round trip keeps every field', () {
      final DriverRideGroupModel group = _mockGroups().first;
      final DriverRideGroupModel copy = DriverRideGroupModel.fromJson(
        group.toJson(),
      );
      expect(copy.toJson(), group.toJson());
      expect(copy.riders.map((r) => r.initials), ['OK', 'SH', 'YM']);
    });

    test('summaries match the design', () {
      final List<DriverRideGroupModel> groups = _mockGroups();
      expect(groups[0].bookingSummary, '3 riders booked · 3/3 seats');
      expect(groups[1].bookingSummary, '2 riders booked · 2/3 seats');
      expect(
        groups[0].detailsSubtitle,
        'Makram Ebeid → Cairo Univ. · 3 riders',
      );
      expect(groups[0].isToday, isTrue);
      expect(groups[1].isToday, isFalse);
    });

    test('phone numbers are grouped for display only', () {
      final rider = _mockGroups().first.riders.first;
      expect(rider.phoneNumber, '01012345678');
      expect(rider.formattedPhone, '010 1234 5678');
      // أي شكل تاني بيتعرض زي ما هو
      final other = BookedRiderModel.fromJson({
        ...rider.toJson(),
        'phone_number': '+20 100 111 2233',
      });
      expect(other.formattedPhone, '+20 100 111 2233');
    });

    test('unknown status falls back to upcoming; 1 rider is singular', () {
      final Map<String, dynamic> json = {
        ..._mockGroups()[1].toJson(),
        'status': 'something_new',
      };
      json['riders'] = [(json['riders'] as List).first];
      final DriverRideGroupModel group = DriverRideGroupModel.fromJson(json);
      expect(group.status, DriverRideGroupStatus.upcoming);
      expect(group.bookingSummary, '1 rider booked · 1/3 seats');
    });
  });

  group('N06c · DriverRideGroupsScreen', () {
    testWidgets('shows loading, then the trip cards from the design', (
      tester,
    ) async {
      _setPhone(tester);
      await tester.pumpWidget(
        _app(DriverRideGroupsScreen(repository: _FakeDriverRepository())),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.pumpAndSettle();

      expect(find.text('Ride groups'), findsOneWidget);
      expect(find.text('Students who booked your rides.'), findsOneWidget);
      expect(find.text('Sun 6 Dec · 8:00 AM'), findsOneWidget);
      expect(find.text('Nasr City → Cairo Univ.'), findsNWidgets(3));
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Upcoming'), findsNWidgets(2));
      expect(find.text('3 riders booked · 3/3 seats'), findsNWidgets(2));
      expect(find.text('2 riders booked · 2/3 seats'), findsOneWidget);
      expect(find.text('Pickup at Makram Ebeid'), findsOneWidget);
      // رحلة النهارده "Open group"، والباقي "Details"
      expect(find.text('Open group'), findsOneWidget);
      expect(find.text('Details'), findsNWidgets(2));
      for (final initials in ['OK', 'SH', 'YM', 'NA', 'LF']) {
        expect(find.text(initials), findsOneWidget);
      }
    });

    testWidgets('empty state', (tester) async {
      _setPhone(tester);
      await tester.pumpWidget(
        _app(DriverRideGroupsScreen(repository: _FakeDriverRepository(groups: []))),
      );
      await tester.pumpAndSettle();
      expect(find.text('No bookings yet'), findsOneWidget);
    });

    testWidgets('error state retries', (tester) async {
      _setPhone(tester);
      final repository = _FakeDriverRepository(fail: true);
      await tester.pumpWidget(_app(DriverRideGroupsScreen(repository: repository)));
      await tester.pumpAndSettle();
      expect(find.text("Couldn't load your ride groups"), findsOneWidget);

      repository.fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(repository.loadCalls, 2);
      expect(find.text('Open group'), findsOneWidget);
    });

    testWidgets('Open group opens Group details with that trip', (tester) async {
      _setPhone(tester);
      await tester.pumpWidget(
        _app(DriverRideGroupsScreen(repository: _FakeDriverRepository())),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open group'));
      await tester.pumpAndSettle();

      expect(find.byType(DriverGroupDetailsScreen), findsOneWidget);
      expect(
        find.text('Makram Ebeid → Cairo Univ. · 3 riders'),
        findsOneWidget,
      );
    });

    // الكارت نفسه مبيفتحش التفاصيل؛ "Details" / "Open group" بس
    testWidgets('tapping the card body does not open details', (tester) async {
      _setPhone(tester);
      await tester.pumpWidget(
        _app(DriverRideGroupsScreen(repository: _FakeDriverRepository())),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tue 8 Dec · 9:30 AM'));
      await tester.pumpAndSettle();

      expect(
        find.text('Abbas El Akkad → Cairo Univ. · 2 riders'),
        findsNothing,
      );
      expect(find.text('Ride groups'), findsOneWidget); // لسه في القائمة
    });

    testWidgets('Ride tab is blocked for drivers with a message', (tester) async {
      _setPhone(tester);
      await tester.pumpWidget(
        _app(DriverRideGroupsScreen(repository: _FakeDriverRepository())),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ride'));
      await tester.pump();

      expect(find.text(AppTabNavigator.rideTabBlockedMessage), findsOneWidget);
      expect(find.byType(DriverRideGroupsScreen), findsOneWidget); // مفيش تنقل
    });
  });

  group('N06d · DriverGroupDetailsScreen', () {
    Future<_FakeDriverRepository> pumpDetails(WidgetTester tester) async {
      _setPhone(tester);
      final repository = _FakeDriverRepository();
      await tester.pumpWidget(
        _app(
          DriverGroupDetailsScreen(
            group: _mockGroups().first,
            repository: repository,
          ),
        ),
      );
      await tester.pumpAndSettle();
      return repository;
    }

    testWidgets('shows the header, riders and caption from the design', (
      tester,
    ) async {
      await pumpDetails(tester);
      expect(find.text('Sun 6 Dec · 8:00 AM'), findsOneWidget);
      expect(
        find.text('Makram Ebeid → Cairo Univ. · 3 riders'),
        findsOneWidget,
      );
      expect(find.text('Riders'), findsOneWidget);
      expect(find.text('Tap to mark on board'), findsOneWidget);
      expect(find.text('Omar K.'), findsOneWidget);
      expect(find.text('Salma H.'), findsOneWidget);
      expect(find.text('Youssef M.'), findsOneWidget);
      expect(find.text('Pickup 8:00 AM'), findsNWidgets(2));
      expect(find.text('Pickup 8:02 AM'), findsOneWidget);
      // الرقم كنص بدل زرار الاتصال
      expect(find.text('010 1234 5678'), findsOneWidget);
      expect(find.text('011 2345 6789'), findsOneWidget);
      expect(find.text('012 3456 7890'), findsOneWidget);
      expect(find.byIcon(Icons.call_outlined), findsNothing);
      // التليفون نص بس (مفيش زرار اتصال في صفوف الطلاب؛ ⇄ في الهيدر مسموح)
      expect(
        find.descendant(
          of: find.byType(BookedRiderTile),
          matching: find.byType(IconButton),
        ),
        findsNothing,
      );
      expect(
        find.text('Riders get a notification as soon as you start the trip.'),
        findsOneWidget,
      );
      expect(find.text('Start trip'), findsOneWidget);
    });

    testWidgets('on board marking is locked until the trip starts', (
      tester,
    ) async {
      await pumpDetails(tester);
      await tester.tap(find.text('Omar K.'));
      await tester.pumpAndSettle();
      expect(find.text('On board · 8:00 AM'), findsNothing);
      expect(find.text('OK'), findsOneWidget);
    });

    testWidgets('tapping a rider toggles on board during the trip', (
      tester,
    ) async {
      await pumpDetails(tester);
      await tester.tap(find.text('Start trip'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Omar K.'));
      await tester.pumpAndSettle();
      expect(find.text('On board · 8:00 AM'), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(find.text('OK'), findsNothing); // الأفاتار بقى علامة صح

      await tester.tap(find.text('Omar K.'));
      await tester.pumpAndSettle();
      expect(find.text('On board · 8:00 AM'), findsNothing);
      expect(find.text('OK'), findsOneWidget);
    });

    testWidgets('tapping the phone number copies it', (tester) async {
      // بنلقط اللي اتبعت للـ clipboard بدل الـ clipboard الحقيقي
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await pumpDetails(tester);

      await tester.tap(find.text('010 1234 5678'));
      await tester.pump();

      expect(copied, '01012345678'); // الرقم الأصلي من غير مسافات
      expect(find.text('Phone number copied'), findsOneWidget);
      expect(find.text('On board · 8:00 AM'), findsNothing); // مش بيعلّم الركوب
    });

    testWidgets('Start trip calls the repository and confirms', (tester) async {
      final repository = await pumpDetails(tester);

      await tester.tap(find.text('Start trip'));
      await tester.pump();
      expect(find.text('Starting trip…'), findsOneWidget);
      await tester.pumpAndSettle();

      expect(repository.startedTrips, ['driver_group_1']);
      expect(
        find.text('Trip started. Your riders have been notified.'),
        findsOneWidget,
      );
      // Start trip ← End trip
      expect(find.text('End trip'), findsOneWidget);
      expect(find.text('Start trip'), findsNothing);
    });

    testWidgets('End trip asks first; Cancel keeps the trip running', (
      tester,
    ) async {
      final repository = await pumpDetails(tester);
      await tester.tap(find.text('Start trip'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('End trip'));
      await tester.pumpAndSettle();
      expect(find.text('End this trip?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(repository.endedTrips, isEmpty);
      expect(find.text('End trip'), findsOneWidget);
    });

    testWidgets('confirming End trip completes it and opens Rate your riders', (
      tester,
    ) async {
      final repository = await pumpDetails(tester);
      await tester.tap(find.text('Start trip'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('End trip'));
      await tester.pumpAndSettle();
      // زرار التأكيد جوه الـ dialog (مش زرار الشاشة اللي ورا)
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('End trip'),
        ),
      );
      await tester.pumpAndSettle();

      expect(repository.endedTrips, ['driver_group_1']);
      expect(find.byType(RateRidersScreen), findsOneWidget);

      // "Later" ← نرجع للتفاصيل والزرار بقى "Rate your riders"
      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();
      expect(find.text('Rate your riders'), findsOneWidget);
      expect(find.text('Trip completed.'), findsOneWidget);
    });
  });

  group('Bottom nav follows the Home mode', () {
    // Home بـ routes بسيطة نعرف منها الشاشة اللي اتفتحت
    Future<void> pumpHome(WidgetTester tester, RideMode mode) async {
      _setPhone(tester);
      await tester.pumpWidget(
        _app(
          HomeScreen(
            rideModeRepository: _FakeModeRepository(mode),
            onCreateRide: () {},
          ),
          routes: {
            AppRoutes.rideGroupsRouteName: (_) =>
                const Scaffold(body: Text('rider groups')),
            AppRoutes.driverRideGroupsRouteName: (_) =>
                const Scaffold(body: Text('driver groups')),
            AppRoutes.ridesNearYouRouteName: (_) =>
                const Scaffold(body: Text('rides near you')),
          },
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('join mode: Group opens rider groups, Ride opens rides', (
      tester,
    ) async {
      await pumpHome(tester, RideMode.join);
      await tester.tap(find.text('Group'));
      await tester.pumpAndSettle();
      expect(find.text('rider groups'), findsOneWidget);

      Navigator.of(tester.element(find.text('rider groups'))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ride'));
      await tester.pumpAndSettle();
      expect(find.text('rides near you'), findsOneWidget);
    });

    testWidgets('create mode: Group opens driver groups', (tester) async {
      await pumpHome(tester, RideMode.create);
      await tester.tap(find.text('Group'));
      await tester.pumpAndSettle();
      expect(find.text('driver groups'), findsOneWidget);
    });

    testWidgets('create mode: Ride shows the message and stays on Home', (
      tester,
    ) async {
      await pumpHome(tester, RideMode.create);
      await tester.tap(find.text('Ride'));
      await tester.pump();
      expect(find.text(AppTabNavigator.rideTabBlockedMessage), findsOneWidget);
      expect(find.text('rides near you'), findsNothing);
      expect(find.text('How are you riding today?'), findsOneWidget);
    });

    testWidgets('choosing Create a ride on Home blocks Ride right away', (
      tester,
    ) async {
      await pumpHome(tester, RideMode.join);
      await tester.tap(find.text('Create a ride'));
      await tester.pump();
      await tester.tap(find.text('Ride'));
      await tester.pump();
      expect(find.text(AppTabNavigator.rideTabBlockedMessage), findsOneWidget);
    });
  });

  group('Responsive (no overflow)', () {
    testWidgets('N06c on a small phone with large text', (tester) async {
      _setPhone(tester, size: const Size(320, 568));
      await tester.pumpWidget(
        _app(
          DriverRideGroupsScreen(repository: _FakeDriverRepository()),
          textScale: 1.3,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('N06d on a small phone with large text', (tester) async {
      _setPhone(tester, size: const Size(320, 568));
      await tester.pumpWidget(
        _app(
          DriverGroupDetailsScreen(
            group: _mockGroups().first,
            repository: _FakeDriverRepository(),
          ),
          textScale: 1.3,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
