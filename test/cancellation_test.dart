import 'package:fe_sekty/data/models/app_notification_model.dart';
import 'package:fe_sekty/data/models/driver_ride_group_model.dart';
import 'package:fe_sekty/data/models/ride_group_model.dart';
import 'package:fe_sekty/data/models/trip_status.dart';
import 'package:fe_sekty/data/services/driver_ride_group_repository.dart';
import 'package:fe_sekty/data/services/notification_repository.dart';
import 'package:fe_sekty/data/services/ride_group_repository.dart';
import 'package:fe_sekty/data/services/trip_state_store.dart';
import 'package:fe_sekty/ui/screens/home/drivier/ride_groups/group_details/driver_group_details_screen.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/group_details/group_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const RideGroupRepository _riderRepo = MockRideGroupRepository();
const DriverRideGroupRepository _driverRepo = MockDriverRideGroupRepository();

// رحلة الراكب / السواق من الداتا التجريبية بالـ id
RideGroupModel _riderGroup(String id) => RideGroupModel.fromJson(
  RideGroupMockData.json.firstWhere((json) => json['id'] == id),
);

DriverRideGroupModel _driverGroup(String id) => DriverRideGroupModel.fromJson(
  DriverRideGroupMockData.json.firstWhere((json) => json['id'] == id),
);

Future<List<AppNotification>> _feed() =>
    NotificationRepository.instance.getNotifications();

void _setPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

// بيفتح الشاشة فوق شاشة فاضية، وبيسجل اللي رجعته لما اتقفلت
Future<List<Object?>> _openOverHome(WidgetTester tester, Widget screen) async {
  final List<Object?> results = [];
  _setPhone(tester);
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async => results.add(
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => screen),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
  return results;
}

void main() {
  setUp(() {
    TripStateStore.instance.reset();
    MockNotificationRepository.reset();
  });

  group('TripStatus.cancelled', () {
    test('parses from JSON and only upcoming can be cancelled', () {
      expect(TripStatus.fromJson('cancelled'), TripStatus.cancelled);
      expect(TripStatus.upcoming.canCancel, isTrue);
      expect(TripStatus.inProgress.canCancel, isFalse);
      expect(TripStatus.completed.canCancel, isFalse);
      expect(TripStatus.cancelled.canCancel, isFalse);
      expect(
        DriverRideGroupStatus.today.withTripStatus(TripStatus.cancelled),
        DriverRideGroupStatus.cancelled,
      );
      expect(DriverRideGroupStatus.cancelled.tripStatus, TripStatus.cancelled);
      expect(
        RideGroupStatus.upcoming.withTripStatus(TripStatus.cancelled),
        RideGroupStatus.cancelled,
      );
    });
  });

  group('Mock repositories', () {
    test('cancelSeat removes me from the group and notifies the driver', () async {
      final int unreadBefore = NotificationRepository.instance.unreadCount.value;

      await _riderRepo.cancelSeat('group_1');

      // الرحلة اختفت من رحلاتي، والراكب اتشال في الـ store
      final groups = await _riderRepo.getMyRideGroups();
      expect(groups.map((g) => g.id), isNot(contains('group_1')));
      expect(TripStateStore.instance.removedRiderIdsOf('group_1'), {'rider_me'});

      // إشعار جديد للسواق فوق القائمة، والجرس زاد واحد
      final AppNotification newest = (await _feed()).first;
      expect(newest.type, NotificationType.riderCancelledSeat);
      expect(newest.audience, NotificationAudience.driver);
      expect(newest.body, 'Mariam E. cancelled a seat on your Sun ride.');
      expect(newest.groupId, 'driver_group_1');
      expect(NotificationRepository.instance.unreadCount.value, unreadBefore + 1);

      // مرة تانية ← مرفوضة (مبقتش في الرحلة)
      expect(
        () => _riderRepo.cancelSeat('group_1'),
        throwsA(isA<TripCancellationException>()),
      );
    });

    test('cancelSeat is refused once the trip has started', () async {
      TripStateStore.instance.setStatus('group_1', TripStatus.inProgress);
      await expectLater(
        _riderRepo.cancelSeat('group_1'),
        throwsA(isA<TripCancellationException>()),
      );
      expect(TripStateStore.instance.removedRiderIdsOf('group_1'), isEmpty);
    });

    test('cancelTrip marks both trips cancelled and notifies riders', () async {
      await _driverRepo.cancelTrip('driver_group_1');

      expect(
        TripStateStore.instance.statusOf('driver_group_1'),
        TripStatus.cancelled,
      );
      // الرحلة المربوطة عند الراكب كمان بقت Cancelled
      final riderGroups = await _riderRepo.getMyRideGroups();
      expect(
        riderGroups.firstWhere((g) => g.id == 'group_1').status,
        RideGroupStatus.cancelled,
      );
      final driverGroups = await _driverRepo.getMyDriverGroups();
      expect(driverGroups.first.status, DriverRideGroupStatus.cancelled);

      final AppNotification newest = (await _feed()).first;
      expect(newest.type, NotificationType.tripCancelled);
      expect(newest.audience, NotificationAudience.rider);
      expect(newest.title, 'Trip cancelled');
      expect(newest.groupId, 'group_1');
    });

    test('cancelTrip is refused once the trip has started', () async {
      await _driverRepo.startTrip('driver_group_1');
      await expectLater(
        _driverRepo.cancelTrip('driver_group_1'),
        throwsA(isA<TripCancellationException>()),
      );
      expect(
        TripStateStore.instance.statusOf('driver_group_1'),
        TripStatus.inProgress,
      );
    });
  });

  group('N10 · Cancel seat', () {
    testWidgets('confirming cancels the seat and closes with true', (tester) async {
      final results = await _openOverHome(
        tester,
        GroupDetailsScreen(group: _riderGroup('group_1')),
      );

      await tester.scrollUntilVisible(find.text('Cancel seat'), 200);
      await tester.tap(find.text('Cancel seat'));
      await tester.pumpAndSettle();
      expect(find.text('Cancel your seat on this ride?'), findsOneWidget);

      // "Keep seat" ← مفيش حاجة اتغيرت
      await tester.tap(find.text('Keep seat'));
      await tester.pumpAndSettle();
      expect(TripStateStore.instance.removedRiderIdsOf('group_1'), isEmpty);

      await tester.tap(find.text('Cancel seat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel seat').last); // زرار الـ dialog
      await tester.pumpAndSettle();

      expect(results, [true]); // الشاشة اتقفلت والقائمة هتتحدث
      expect(find.byType(GroupDetailsScreen), findsNothing);
      expect(
        find.text('Your seat was cancelled. The driver has been notified.'),
        findsOneWidget,
      );
      expect(TripStateStore.instance.removedRiderIdsOf('group_1'), {'rider_me'});
    });

    testWidgets('no Cancel seat once the trip is not upcoming', (tester) async {
      await _openOverHome(
        tester,
        GroupDetailsScreen(group: _riderGroup('group_past_1')), // خلصت
      );
      expect(find.text('Cancel seat'), findsNothing);
    });
  });

  group('N06d · Cancel trip', () {
    testWidgets('confirming cancels the trip for all riders', (tester) async {
      await _openOverHome(
        tester,
        DriverGroupDetailsScreen(group: _driverGroup('driver_group_2')),
      );

      await tester.tap(find.text('Cancel trip'));
      await tester.pumpAndSettle();
      expect(find.text('Cancel this trip for all riders?'), findsOneWidget);

      await tester.tap(find.text('Cancel trip').last); // زرار الـ dialog
      await tester.pumpAndSettle();

      expect(
        TripStateStore.instance.statusOf('driver_group_2'),
        TripStatus.cancelled,
      );
      // الزرار بقى "Trip cancelled" مقفول، و"Cancel trip" و"Start trip" اختفوا
      final ElevatedButton button = tester.widget(
        find.ancestor(
          of: find.text('Trip cancelled'),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(button.onPressed, isNull);
      expect(find.text('Cancel trip'), findsNothing);
      expect(find.text('Start trip'), findsNothing);
      // الـ mock فيه Future.delayed ← لازم وقت حقيقي (الوقت في testWidgets متحكم فيه)
      final feed = await tester.runAsync(_feed);
      expect(feed!.first.type, NotificationType.tripCancelled);
    });

    testWidgets('Cancel trip disappears after Start trip', (tester) async {
      await _openOverHome(
        tester,
        DriverGroupDetailsScreen(group: _driverGroup('driver_group_2')),
      );
      expect(find.text('Cancel trip'), findsOneWidget);

      await tester.tap(find.text('Start trip'));
      await tester.pumpAndSettle();

      expect(find.text('End trip'), findsOneWidget);
      expect(find.text('Cancel trip'), findsNothing);
    });
  });
}
