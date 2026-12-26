import 'package:fe_sekty/data/models/app_notification_model.dart';
import 'package:fe_sekty/data/services/notification_repository.dart';
import 'package:fe_sekty/data/services/ride_mode_repository.dart';
import 'package:fe_sekty/data/services/trip_state_store.dart';
import 'package:fe_sekty/ui/screens/home/drivier/ride_groups/group_details/driver_group_details_screen.dart';
import 'package:fe_sekty/ui/screens/home/home_screen/home_screen.dart';
import 'package:fe_sekty/ui/screens/home/notifications/notification_screen.dart';
import 'package:fe_sekty/ui/screens/home/ratings/rate_riders/rate_riders_screen.dart';
import 'package:fe_sekty/ui/screens/home/ratings/rate_trip/rate_trip_screen.dart';
import 'package:fe_sekty/utils/helpers/date_time_formatter.dart';
import 'package:fe_sekty/utils/helpers/notification_navigator.dart';
import 'package:fe_sekty/utils/resources/app_routes.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// navigator للاختبارات: بيسجل الإشعارات اللي اتفتحت بدل ما يتنقل
class _RecordingNavigator extends NotificationNavigator {
  final List<String> opened = [];

  @override
  Future<void> open(BuildContext context, AppNotification notification) async {
    opened.add(notification.id);
  }
}

void _setPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

// شاشة فاضية بزرار بيفتح N07، وكمان routes قوائم الرحلات
Widget _app(Widget screen) => MaterialApp(
  routes: {
    AppRoutes.rideGroupsRouteName: (_) => const Text('N09 rider groups'),
    AppRoutes.driverRideGroupsRouteName: (_) => const Text('N06c driver groups'),
  },
  home: Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => screen),
          ),
          child: const Text('Open'),
        ),
      ),
    ),
  ),
);

Future<void> _openScreen(WidgetTester tester, Widget screen) async {
  _setPhone(tester);
  await tester.pumpWidget(_app(screen));
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

ValueListenable<int> get _unread =>
    NotificationRepository.instance.unreadCount;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({}); // حفظ الوضع (Join/Create) في الذاكرة
    MockNotificationRepository.reset(); // الداتا التجريبية من الأول
    TripStateStore.instance.reset();
  });

  group('AppNotification', () {
    test('JSON round trip and unknown values', () {
      final json = NotificationMockData.json(DateTime(2026, 12, 6, 9)).first;
      final AppNotification n = AppNotification.fromJson(json);
      expect(AppNotification.fromJson(n.toJson()).toJson(), n.toJson());
      expect(n.type, NotificationType.rateRiders);
      expect(n.audience, NotificationAudience.driver);

      final odd = AppNotification.fromJson({...json, 'type': 'new_thing', 'audience': null});
      expect(odd.type, NotificationType.tripCancelled);
      expect(odd.audience, NotificationAudience.rider);
    });

    test('mock data covers every notification type', () {
      final types = NotificationMockData.json(DateTime.now())
          .map((j) => NotificationType.fromJson(j['type'] as String))
          .toSet();
      // returnTripOffer بيتعمل بس لما السواق يبعت رحلة رجوع (مش في الداتا الأولية)
      expect(
        types,
        NotificationType.values.toSet()..remove(NotificationType.returnTripOffer),
      );
    });

    test('relative time labels match the design', () {
      final DateTime now = DateTime(2026, 12, 6, 9, 0); // الأحد
      expect(DateTimeFormatter.relativeTime(DateTime(2026, 12, 6, 8, 35), now: now), '8:35 AM');
      expect(DateTimeFormatter.relativeTime(DateTime(2026, 12, 5, 18), now: now), 'Yesterday');
      expect(DateTimeFormatter.relativeTime(DateTime(2026, 12, 3, 8), now: now), 'Thu');
      expect(DateTimeFormatter.relativeTime(DateTime(2026, 11, 20), now: now), '20 Nov');
    });
  });

  group('N07 · NotificationScreen', () {
    testWidgets('shows TODAY / EARLIER, unread dots and role tags', (tester) async {
      await _openScreen(tester, NotificationScreen(navigator: _RecordingNavigator()));

      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('TODAY'), findsOneWidget);
      expect(find.text('EARLIER'), findsOneWidget);
      expect(find.text('Rate your riders'), findsOneWidget);
      expect(find.text('Karim is on the way'), findsOneWidget);
      expect(find.text('Pickup in 15 minutes'), findsOneWidget);
      // الانضمام فوري: مفيش طلب/قبول/رفض في الإشعارات
      expect(find.textContaining('requested a seat'), findsNothing);
      expect(find.textContaining('Seat request'), findsNothing);
      expect(find.text('Driver'), findsWidgets);
      expect(find.text('Rider'), findsWidgets);
      // 3 مش مقريين في الداتا التجريبية
      expect(find.byKey(const ValueKey('unread_dot')), findsNWidgets(3));
      expect(_unread.value, 3);
    });

    testWidgets('tapping a notification marks it read and opens it', (tester) async {
      final navigator = _RecordingNavigator();
      await _openScreen(tester, NotificationScreen(navigator: navigator));

      await tester.tap(find.text('Pickup in 15 minutes'));
      await tester.pumpAndSettle();

      expect(navigator.opened, ['n_pickup']);
      expect(find.byKey(const ValueKey('unread_dot')), findsNWidgets(2));
      expect(_unread.value, 2); // الجرس في Home بيتحدث معاه
    });

    testWidgets('"Mark all as read" clears every dot', (tester) async {
      await _openScreen(tester, NotificationScreen(navigator: _RecordingNavigator()));

      await tester.tap(find.text('Mark all as read'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('unread_dot')), findsNothing);
      expect(_unread.value, 0);
      // مفيش حاجة تانية تتعلم ← الزرار يتقفل
      final TextButton button = tester.widget(
        find.ancestor(of: find.text('Mark all as read'), matching: find.byType(TextButton)),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('empty list shows "No notifications yet"', (tester) async {
      MockNotificationRepository.reset(items: []);
      await _openScreen(tester, const NotificationScreen());

      expect(find.text('No notifications yet'), findsOneWidget);
      expect(_unread.value, 0);
    });
  });

  group('Navigation by type', () {
    testWidgets('Rate your riders → N04b and switches to Create', (tester) async {
      await _openScreen(tester, const NotificationScreen());

      await tester.tap(find.text('Rate your riders'));
      await tester.pumpAndSettle();

      expect(find.byType(RateRidersScreen), findsOneWidget);
      expect(RideModeRepository.instance.cachedMode, RideMode.create);
    });

    testWidgets('Rate your trip → N04 and switches to Join', (tester) async {
      await _openScreen(tester, const NotificationScreen());

      await tester.scrollUntilVisible(find.text('Rate your trip'), 200);
      await tester.tap(find.text('Rate your trip'));
      await tester.pumpAndSettle();

      expect(find.byType(RateTripScreen), findsOneWidget);
      expect(find.text('Karim S.'), findsOneWidget);
      expect(RideModeRepository.instance.cachedMode, RideMode.join);
    });

    testWidgets('New rider joined → N06d and switches to Create', (tester) async {
      await _openScreen(tester, const NotificationScreen());

      await tester.tap(find.text('New rider joined your ride'));
      await tester.pumpAndSettle();

      expect(find.byType(DriverGroupDetailsScreen), findsOneWidget);
      expect(find.text('Karim T.'), findsOneWidget);
      expect(RideModeRepository.instance.cachedMode, RideMode.create);
    });

    testWidgets('Trip cancelled (rider) → rider Ride groups (N09)', (tester) async {
      await _openScreen(tester, const NotificationScreen());

      await tester.scrollUntilVisible(find.text('Trip cancelled'), 200);
      await tester.tap(find.text('Trip cancelled'));
      await tester.pumpAndSettle();

      expect(find.text('N09 rider groups'), findsOneWidget);
    });
  });

  testWidgets('Home bell dot follows the unread count', (tester) async {
    _setPhone(tester);
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Notifications, unread'), findsOneWidget);

    await NotificationRepository.instance.markAllAsRead();
    await tester.pump();
    expect(find.bySemanticsLabel('Notifications, unread'), findsNothing);
    expect(find.bySemanticsLabel('Notifications'), findsOneWidget);
  });
}
