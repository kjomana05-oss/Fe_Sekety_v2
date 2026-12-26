import 'package:fe_sekty/data/models/app_notification_model.dart';
import 'package:fe_sekty/data/models/driver_ride_group_model.dart';
import 'package:fe_sekty/data/models/return_trip_model.dart';
import 'package:fe_sekty/data/models/ride_group_model.dart';
import 'package:fe_sekty/data/services/driver_ride_group_repository.dart';
import 'package:fe_sekty/data/services/notification_repository.dart';
import 'package:fe_sekty/data/services/return_trip_repository.dart';
import 'package:fe_sekty/data/services/ride_group_repository.dart';
import 'package:fe_sekty/data/services/trip_state_store.dart';
import 'package:fe_sekty/ui/screens/home/drivier/ride_groups/widgets/driver_ride_group_card.dart';
import 'package:fe_sekty/ui/screens/home/drivier/ride_groups/widgets/return_trip_sheet.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/return_trip/return_trip_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// ساعة وهمية عشان نتحكم في الـ 5 دقايق
DateTime _now = DateTime(2026, 12, 6, 12);

const _repo = MockReturnTripRepository();

// رحلة السواق الأولى (8:00 AM) ونسختها عند الراكب (فيها المستخدم الحالي)
DriverRideGroupModel get _outbound =>
    DriverRideGroupModel.fromJson(DriverRideGroupMockData.json.first);
RideGroupModel get _riderGroup =>
    RideGroupModel.fromJson(RideGroupMockData.json.first);

DateTime get _returnAt => DateTime(2026, 12, 6, 16); // 4:00 PM

Future<ReturnTrip> _send() =>
    _repo.create(outbound: _outbound, departureTime: _returnAt);

void _phoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  setUp(() {
    _now = DateTime(2026, 12, 6, 12);
    ReturnTripClock.now = () => _now;
    MockReturnTripRepository.reset();
    MockNotificationRepository.reset(items: const []);
    TripStateStore.instance.reset();
  });

  tearDown(() => ReturnTripClock.now = DateTime.now);

  group('ReturnTrip model', () {
    test('waiting inside 5 minutes, then expired with no reply', () {
      final trip = ReturnTrip(
        id: 'r',
        outboundGroupId: 'g',
        origin: 'Cairo Univ.',
        destination: 'Nasr City',
        departureTime: _returnAt,
        sentAt: _now,
        totalSeats: 1,
        invitees: const [
          ReturnInvitee(id: 'a', name: 'A'),
          ReturnInvitee(id: 'b', name: 'B'),
        ],
      ).withResponse('a', ReturnResponse.going);

      final inside = _now.add(const Duration(minutes: 4, seconds: 59));
      final after = _now.add(returnResponseWindow);
      expect(trip.statusOf('b', inside), ReturnRiderStatus.waiting);
      expect(trip.statusOf('b', after), ReturnRiderStatus.expired);
      expect(trip.statusOf('a', after), ReturnRiderStatus.going);
      expect(trip.remainingAt(inside), const Duration(seconds: 1));
      // المقعد الوحيد اتحجز ← مفيش Join متأخر
      expect(trip.seatsLeft, 0);
      expect(trip.canJoinLate('b', after), isFalse);
    });
  });

  group('MockReturnTripRepository', () {
    test('sending swaps the route, invites riders and notifies once', () async {
      final ReturnTrip trip = await _send();

      expect(trip.routeText, 'Cairo Univ. → Nasr City');
      expect(trip.riderGroupId, 'group_1');
      expect(trip.invitees.map((r) => r.id), contains('rider_me'));
      expect(trip.deadline, _now.add(const Duration(minutes: 5)));

      final notifications = await const MockNotificationRepository()
          .getNotifications();
      expect(notifications, hasLength(1));
      expect(notifications.single.type, NotificationType.returnTripOffer);
      expect(notifications.single.groupId, 'group_1');

      // رحلة الذهاب نفسها متغيرتش
      expect(TripStateStore.instance.statusOf(_outbound.id), isNull);
    });

    test('rejects a time before the outbound trip and duplicates', () async {
      await expectLater(
        _repo.create(
          outbound: _outbound,
          departureTime: DateTime(2026, 12, 6, 7),
        ),
        throwsA(isA<ReturnTripException>()),
      );
      await _send();
      await expectLater(_send(), throwsA(isA<ReturnTripException>()));
    });

    test('rider replies inside the window, not after it', () async {
      final ReturnTrip trip = await _send();
      final ReturnTrip updated = await _repo.respond(
        returnTripId: trip.id,
        riderId: 'student_1',
        going: true,
      );
      expect(updated.statusOf('student_1', _now), ReturnRiderStatus.going);

      _now = _now.add(const Duration(minutes: 5, seconds: 1));
      await expectLater(
        _repo.respond(returnTripId: trip.id, riderId: 'rider_me', going: true),
        throwsA(isA<ReturnTripException>()),
      );
    });

    test('no reply ← expired, then Join return notifies the driver', () async {
      final ReturnTrip trip = await _send();
      _now = _now.add(const Duration(minutes: 6));
      expect(trip.statusOf('rider_me', _now), ReturnRiderStatus.expired);

      final ReturnTrip joined = await _repo.joinReturn(
        returnTripId: trip.id,
        riderId: 'rider_me',
      );
      expect(joined.statusOf('rider_me', _now), ReturnRiderStatus.going);

      final notifications = await const MockNotificationRepository()
          .getNotifications();
      expect(
        notifications.where(
          (n) =>
              n.type == NotificationType.riderJoined &&
              n.groupId == _outbound.id,
        ),
        hasLength(1),
      );
    });
  });

  group('Scoped by ride', () {
    test("one ride's return never leaks into another ride", () async {
      final DriverRideGroupModel tue = DriverRideGroupModel.fromJson(
        DriverRideGroupMockData.json[1],
      );
      final ReturnTrip sun = await _send();
      final ReturnTrip tueReturn = await _repo.create(
        outbound: tue,
        departureTime: tue.departureTime.add(const Duration(hours: 6)),
      );

      // كل رحلة ليها ركابها بس
      expect(sun.isInvited('student_4'), isFalse); // راكب رحلة الثلاثاء
      expect(tueReturn.isInvited('student_1'), isFalse); // راكب رحلة الأحد
      expect(tueReturn.isInvited('rider_me'), isFalse);

      // راكب من رحلة تانية ميقدرش يرد على رجوع مش بتاعه
      await expectLater(
        _repo.respond(returnTripId: sun.id, riderId: 'student_4', going: true),
        throwsA(isA<ReturnTripException>()),
      );

      // الرد على رحلة واحدة مبيغيّرش العدد في التانية
      await _repo.respond(
        returnTripId: tueReturn.id,
        riderId: 'student_4',
        going: true,
      );
      expect((await _repo.getForOutbound(_outbound.id))!.goingCount, 0);
      expect((await _repo.getForOutbound(tue.id))!.goingCount, 1);

      // رحلة الراكب group_1 بتشوف رجوع الأحد بس
      expect((await _repo.getForRiderGroup('group_1'))!.id, sun.id);
    });
  });

  group('Driver ⇄', () {
    testWidgets('swap opens the sheet; nothing is sent until confirmed', (
      tester,
    ) async {
      _phoneSize(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => DriverRideGroupCard(
                group: _outbound,
                onTap: () {},
                onSwap: () => showReturnTripSheet(context, group: _outbound),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey('return_swap_button')));
      await tester.pumpAndSettle();
      expect(find.text('Plan a return trip'), findsOneWidget);
      expect(find.text('Cairo Univ.'), findsOneWidget); // From
      expect(find.text('Sun 6 Dec · 4:00 PM'), findsOneWidget);

      // لسه مفيش رحلة رجوع ولا إشعار
      expect(
        await tester.runAsync(() => _repo.getForOutbound(_outbound.id)),
        isNull,
      );

      await tester.tap(find.text('Send to riders'));
      await tester.pumpAndSettle();
      expect(find.text('Return trip sent'), findsOneWidget);
      expect(find.text('Replies close in 5:00'), findsOneWidget);
      expect(find.text('Waiting'), findsNWidgets(4)); // 3 طلاب + المستخدم
    });

    testWidgets('only Open group opens details; the card body does nothing', (
      tester,
    ) async {
      _phoneSize(tester);
      int opened = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DriverRideGroupCard(
              group: _outbound,
              onTap: () => opened++,
              onSwap: () {},
            ),
          ),
        ),
      );
      await tester.tap(find.text('3 riders booked · 3/3 seats'));
      await tester.tap(find.text('Sun 6 Dec · 8:00 AM'));
      expect(opened, 0);
      await tester.tap(find.text('Open group'));
      expect(opened, 1);
    });

    testWidgets('the wheel changes the return time inside the sheet', (
      tester,
    ) async {
      _phoneSize(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ReturnTripSheet(group: _outbound)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sun 6 Dec · 4:00 PM'), findsOneWidget);

      // عجلة الساعة لفوق صفين ← 6:00 PM
      await tester.drag(
        find.byKey(const ValueKey('return_hour_wheel')),
        const Offset(0, -80),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sun 6 Dec · 6:00 PM'), findsOneWidget);

      // AM ← ميعاد قبل رحلة الذهاب ← رسالة خطأ ومفيش رحلة رجوع
      await tester.drag(
        find.byKey(const ValueKey('return_period_wheel')),
        const Offset(0, 40),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sun 6 Dec · 6:00 AM'), findsOneWidget);
      await tester.tap(find.text('Send to riders'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Pick a time after the outbound trip'),
        findsOneWidget,
      );
      expect(
        await tester.runAsync(() => _repo.getForOutbound(_outbound.id)),
        isNull,
      );
    });
  });

  group('Rider reply screen', () {
    testWidgets('Going back saves the seat', (tester) async {
      _phoneSize(tester);
      await tester.runAsync(_send);
      await tester.pumpWidget(
        MaterialApp(home: ReturnTripScreen(group: _riderGroup)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cairo Univ. → Nasr City'), findsOneWidget);
      expect(find.text('5:00 left to reply'), findsOneWidget);
      expect(find.text('Not returning'), findsOneWidget);

      await tester.tap(find.text('Going back'));
      await tester.pumpAndSettle();
      expect(find.text("You're going back"), findsOneWidget);
      expect(find.text('Going back'), findsNothing); // الأزرار اختفت
    });

    testWidgets('timer runs out ← Time\'s up, then Join return', (
      tester,
    ) async {
      _phoneSize(tester);
      await tester.runAsync(_send);
      await tester.pumpWidget(
        MaterialApp(home: ReturnTripScreen(group: _riderGroup)),
      );
      await tester.pumpAndSettle();

      _now = _now.add(const Duration(minutes: 4, seconds: 30));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('0:30 left to reply'), findsOneWidget);

      _now = _now.add(const Duration(seconds: 31));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text("Time's up"), findsOneWidget);
      expect(find.text('Going back'), findsNothing);

      await tester.tap(find.text('Join return'));
      await tester.pumpAndSettle();
      expect(find.text("You're going back"), findsOneWidget);
    });
  });
}
