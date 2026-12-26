import 'package:fe_sekty/data/models/driver_ride_group_model.dart';
import 'package:fe_sekty/data/models/rating_model.dart';
import 'package:fe_sekty/data/models/ride_group_model.dart';
import 'package:fe_sekty/data/models/trip_status.dart';
import 'package:fe_sekty/data/services/driver_ride_group_repository.dart';
import 'package:fe_sekty/data/services/rating_repository.dart';
import 'package:fe_sekty/data/services/ride_group_repository.dart';
import 'package:fe_sekty/data/services/trip_state_store.dart';
import 'package:fe_sekty/ui/screens/home/ratings/rate_riders/rate_riders_screen.dart';
import 'package:fe_sekty/ui/screens/home/ratings/rate_trip/rate_trip_screen.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/ride_groups_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// رحلة السواق الأولى (Omar K. / Salma H. / Youssef M.)
DriverRideGroupModel _driverGroup() => DriverRideGroupModel.fromJson(
  DriverRideGroupMockData.json.first,
);

// رحلة الراكب اللي خلصت (Karim S. · Thu 3 Dec)
RideGroupModel _completedRiderGroup() => RideGroupModel.fromJson(
  RideGroupMockData.json.firstWhere((json) => json['id'] == 'group_past_1'),
);

void _setPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

// الزرار الأخضر اللي تحت (ElevatedButton) اللي عليه النص ده
ElevatedButton _button(WidgetTester tester, String label) =>
    tester.widget<ElevatedButton>(
      find.ancestor(of: find.text(label), matching: find.byType(ElevatedButton)),
    );

// الشاشة جوه صفحة فيها زرار يفتحها، عشان نجرب الرجوع ("Later") والفتح تاني
Widget _launcher(WidgetBuilder screen) => MaterialApp(
  home: Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () =>
              Navigator.push(context, MaterialPageRoute(builder: screen)),
          child: const Text('Open'),
        ),
      ),
    ),
  ),
);

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

// اختيار عدد نجوم في كارت طالب معيّن
Future<void> _rate(
  WidgetTester tester,
  String riderId,
  int stars, {
  bool scroll = false, // true للكروت اللي تحت في القائمة
}) async {
  final Finder card = find.byKey(ValueKey('rating_$riderId'));
  final Finder star = find.descendant(
    of: card,
    matching: find.bySemanticsLabel(RegExp('^$stars stars?\$')),
  );
  if (scroll) {
    await tester.dragUntilVisible(star, find.byType(ListView), const Offset(0, -150));
    await tester.pumpAndSettle();
  }
  await tester.tap(star);
  await tester.pumpAndSettle();
}

void main() {
  setUp(TripStateStore.instance.reset);

  group('N04b · Rate your riders', () {
    testWidgets('submit is disabled at 0 ratings and counts drafts', (tester) async {
      _setPhone(tester);
      await tester.pumpWidget(
        MaterialApp(home: RateRidersScreen(group: _driverGroup())),
      );

      expect(find.text('Trip completed'), findsOneWidget);
      expect(find.text('0 of 3 rated'), findsOneWidget);
      expect(find.text('Not rated'), findsNWidgets(3));
      expect(find.text('Picked up at Makram Ebeid'), findsOneWidget);
      // مفيش تقييمات ← الزرار مقفول
      expect(_button(tester, 'Submit ratings').onPressed, isNull);

      await _rate(tester, 'student_1', 4);
      expect(find.text('Great'), findsOneWidget); // شارة المسودة
      expect(find.text('1 of 3 rated'), findsOneWidget);
      expect(_button(tester, 'Submit 1 rating').onPressed, isNotNull);

      // الضغط على نفس النجمة تاني بيلغي الاختيار ← يتقفل تاني
      await _rate(tester, 'student_1', 4);
      expect(_button(tester, 'Submit ratings').onPressed, isNull);
    });

    testWidgets('"Later" keeps draft stars and comments in memory', (tester) async {
      _setPhone(tester);
      await tester.pumpWidget(
        _launcher((_) => RateRidersScreen(group: _driverGroup())),
      );
      await _open(tester);

      await _rate(tester, 'student_2', 5);
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('rating_student_2')),
          matching: find.byType(TextField),
        ),
        'Always on time',
      );
      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();
      expect(find.byType(RateRidersScreen), findsNothing);

      // نفتح تاني: المسودة لسه موجودة
      await _open(tester);
      expect(find.text('Excellent'), findsOneWidget);
      expect(find.text('Always on time'), findsOneWidget);
      expect(find.text('1 of 3 rated'), findsOneWidget);
      expect(TripStateStore.instance.isRiderRated('driver_group_1', 'student_2'), isFalse);
    });

    testWidgets('submitted riders are locked and cannot be rated twice', (tester) async {
      _setPhone(tester);
      await tester.pumpWidget(
        _launcher((_) => RateRidersScreen(group: _driverGroup())),
      );
      await _open(tester);

      // تقييم جزئي: طالب واحد بس
      await _rate(tester, 'student_1', 4);
      await tester.tap(find.text('Submit 1 rating'));
      await tester.pump();
      expect(find.text('Submitting…'), findsOneWidget);
      await tester.pumpAndSettle();

      expect(find.text('Thanks! 1 rating submitted.'), findsOneWidget);
      expect(find.byType(RateRidersScreen), findsOneWidget); // فاضل طالبين
      expect(find.text('Rated'), findsOneWidget);
      expect(find.text('Rating submitted'), findsOneWidget);
      // كارت Omar مبقاش فيه نجوم ولا تعليق
      final Finder omarCard = find.byKey(const ValueKey('rating_student_1'));
      expect(find.descendant(of: omarCard, matching: find.byType(TextField)), findsNothing);
      expect(_button(tester, 'Submit ratings').onPressed, isNull);

      // بعد الرجوع والفتح تاني: لسه مقفول
      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();
      await _open(tester);
      expect(find.text('Rated'), findsOneWidget);
      expect(find.text('1 of 3 rated'), findsOneWidget);

      // والـ repository نفسه بيرفض التقييم المكرر
      await expectLater(
        const MockRatingRepository().rateRiders(
          groupId: 'driver_group_1',
          ratings: {'student_1': const RatingModel(stars: 2)},
        ),
        throwsA(isA<RatingException>()),
      );
    });

    testWidgets('rating everyone closes the screen', (tester) async {
      _setPhone(tester);
      await tester.pumpWidget(
        _launcher((_) => RateRidersScreen(group: _driverGroup())),
      );
      await _open(tester);

      await _rate(tester, 'student_1', 4);
      await _rate(tester, 'student_2', 5);
      await _rate(tester, 'student_3', 3, scroll: true);
      await tester.tap(find.text('Submit 3 ratings'));
      await tester.pumpAndSettle();

      expect(find.byType(RateRidersScreen), findsNothing);
      expect(
        TripStateStore.instance.ratedRiderIdsOf('driver_group_1'),
        {'student_1', 'student_2', 'student_3'},
      );
    });
  });

  group('N04 · Rate your trip', () {
    testWidgets('submit is disabled until a star is picked', (tester) async {
      _setPhone(tester);
      await tester.pumpWidget(
        MaterialApp(home: RateTripScreen(group: _completedRiderGroup())),
      );

      expect(find.text('Karim S.'), findsOneWidget);
      expect(find.text('Thu · Makram Ebeid → Cairo Univ.'), findsOneWidget);
      expect(_button(tester, 'Submit rating').onPressed, isNull);

      await tester.tap(find.bySemanticsLabel('4 stars'));
      await tester.pump();
      expect(find.text('Great'), findsOneWidget);
      expect(_button(tester, 'Submit rating').onPressed, isNotNull);
    });

    testWidgets('a trip can only be rated once', (tester) async {
      _setPhone(tester);
      await tester.pumpWidget(
        _launcher((_) => RateTripScreen(group: _completedRiderGroup())),
      );
      await _open(tester);

      await tester.tap(find.bySemanticsLabel('4 stars'));
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'Great driver');
      await tester.tap(find.text('Submit rating'));
      await tester.pumpAndSettle();

      expect(find.byType(RateTripScreen), findsNothing);
      expect(find.text('Thanks! Your rating was submitted.'), findsOneWidget);
      expect(TripStateStore.instance.hasRatedTrip('group_past_1'), isTrue);

      // الفتح تاني: للقراءة بس، والزرار مقفول
      await _open(tester);
      expect(_button(tester, 'Rating submitted').onPressed, isNull);
      expect(find.text('Great'), findsOneWidget);
      expect(find.text('Great driver'), findsOneWidget);

      await expectLater(
        const MockRatingRepository().rateTrip(
          groupId: 'group_past_1',
          driverId: 'driver_1',
          rating: const RatingModel(stars: 5),
        ),
        throwsA(isA<RatingException>()),
      );
    });
  });

  group('Rider entry point (N09)', () {
    testWidgets('completed trip shows "Rate your trip", then "You rated"', (
      tester,
    ) async {
      _setPhone(tester);
      await tester.pumpWidget(const MaterialApp(home: RideGroupsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Completed · Rate your trip'), findsOneWidget);
      await tester.tap(find.text('Rate'));
      await tester.pumpAndSettle();
      expect(find.byType(RateTripScreen), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('5 stars'));
      await tester.pump();
      await tester.tap(find.text('Submit rating'));
      await tester.pumpAndSettle();

      expect(find.text('Completed · Rate your trip'), findsNothing);
      expect(find.text('You rated this trip · Excellent'), findsOneWidget);
    });
  });

  group('Trip lifecycle (mock repositories)', () {
    test('Start/End trip move the driver and the linked rider trip', () async {
      const driverRepository = MockDriverRideGroupRepository();
      const riderRepository = MockRideGroupRepository();

      await driverRepository.startTrip('driver_group_1');
      expect(TripStateStore.instance.statusOf('driver_group_1'), TripStatus.inProgress);

      await driverRepository.endTrip('driver_group_1');
      final driverGroups = await driverRepository.getMyDriverGroups();
      expect(driverGroups.first.status, DriverRideGroupStatus.completed);

      // نفس الرحلة عند الراكب بقت completed ← "Rate your trip" بيظهر
      final riderGroups = await riderRepository.getMyRideGroups();
      final RideGroupModel linked = riderGroups.firstWhere((g) => g.id == 'group_1');
      expect(linked.isCompleted, isTrue);
    });

    test('status parsing accepts in_progress / ongoing', () {
      expect(TripStatus.fromJson('in_progress'), TripStatus.inProgress);
      expect(TripStatus.fromJson('ongoing'), TripStatus.inProgress);
      expect(TripStatus.fromJson('completed'), TripStatus.completed);
      expect(TripStatus.fromJson(null), TripStatus.upcoming);
      expect(DriverRideGroupStatus.fromJson('in_progress'), DriverRideGroupStatus.inProgress);
      expect(RideGroupStatus.fromJson('ongoing'), RideGroupStatus.inProgress);
    });
  });
}
