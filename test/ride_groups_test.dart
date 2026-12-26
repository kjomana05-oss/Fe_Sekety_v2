import 'package:fe_sekty/data/models/ride_group_model.dart';
import 'package:fe_sekty/data/services/ride_group_repository.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/group_details/group_details_screen.dart';
import 'package:fe_sekty/ui/screens/home/ride_groups/ride_groups_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// repository وهمي للاختبار: بيرجّع البيانات أو بيرمي خطأ حسب المطلوب
class _FakeRepository implements RideGroupRepository {
  List<RideGroupModel> groups;
  bool fail;
  int calls = 0; // عدد مرات الطلب (للتأكد إن Try again بيعيد التحميل)

  _FakeRepository({this.groups = const [], this.fail = false});

  @override
  Future<List<RideGroupModel>> getMyRideGroups() async {
    calls++;
    if (fail) throw Exception('network down');
    return groups;
  }

  final List<String> cancelledSeats = []; // الرحلات اللي اتلغى فيها المقعد

  @override
  Future<void> cancelSeat(String groupId) async {
    cancelledSeats.add(groupId);
    groups = groups.where((g) => g.id != groupId).toList(); // الرحلة تختفي
  }
}

// نفس البيانات التجريبية بعد تحويلها من JSON
final List<RideGroupModel> _sampleGroups =
    RideGroupMockData.json.map(RideGroupModel.fromJson).toList();

// تشغيل الشاشة بمقاس شاشة وحجم خط محددين
Future<void> _pumpScreen(
  WidgetTester tester,
  Widget screen, {
  Size size = const Size(390, 844),
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery.withClampedTextScaling(
        minScaleFactor: textScale,
        maxScaleFactor: textScale,
        child: screen,
      ),
    ),
  );
}

void main() {
  group('Models', () {
    test('fromJson → toJson → fromJson keeps every field', () {
      final RideGroupModel original = _sampleGroups.first;
      final RideGroupModel copy = RideGroupModel.fromJson(original.toJson());

      expect(copy.id, original.id);
      expect(copy.pickupTime, original.pickupTime);
      expect(copy.status, RideGroupStatus.upcoming);
      expect(copy.driver.phoneNumber, '+20 100 482 7731');
      expect(copy.driver.carDescription, 'Kia Cerato · White · ABC 482');
      expect(copy.riders.length, 3);
      expect(copy.riders.first.isCurrentUser, isTrue);
      expect(copy.pickupLocation.latitude, 30.0596);
      expect(copy.walkMinutes, 3);
      expect(copy.membersSummary, 'Karim S. + 3 riders');
    });

    test('initials and unknown status are handled safely', () {
      expect(_sampleGroups.first.driver.initials, 'KS');
      expect(RideGroupStatus.fromJson('something_new'), RideGroupStatus.upcoming);
      expect(RideGroupStatus.fromJson(null), RideGroupStatus.upcoming);
    });
  });

  group('RideGroupsScreen states', () {
    testWidgets('shows loading, then the group cards', (tester) async {
      await _pumpScreen(
        tester,
        RideGroupsScreen(repository: _FakeRepository(groups: _sampleGroups)),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.text('Sun 6 Dec · 8:00 AM'), findsOneWidget);
      expect(find.text('Karim S. + 3 riders'), findsOneWidget);
      // رحلتين من Makram Ebeid: الجاية + اللي خلصت (آخر القائمة)
      expect(find.text('Pickup at Makram Ebeid'), findsWidgets);
      expect(find.text('Upcoming'), findsWidgets);
    });

    testWidgets('shows the empty state', (tester) async {
      await _pumpScreen(tester, RideGroupsScreen(repository: _FakeRepository()));
      await tester.pumpAndSettle();
      expect(find.text('No ride groups yet'), findsOneWidget);
    });

    testWidgets('shows the error state and retries', (tester) async {
      final repository = _FakeRepository(fail: true);
      await _pumpScreen(tester, RideGroupsScreen(repository: repository));
      await tester.pumpAndSettle();
      expect(find.text("Couldn't load your ride groups"), findsOneWidget);

      // الشبكة رجعت ← Try again يعرض البيانات
      repository
        ..fail = false
        ..groups = _sampleGroups;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(repository.calls, 2);
      expect(find.text('Karim S. + 3 riders'), findsOneWidget);
    });

    testWidgets('Details opens Group details with the tapped group', (
      tester,
    ) async {
      await _pumpScreen(
        tester,
        RideGroupsScreen(repository: _FakeRepository(groups: _sampleGroups)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Details').first);
      await tester.pumpAndSettle();
      expect(find.byType(GroupDetailsScreen), findsOneWidget);
      expect(find.text('YOUR DRIVER'), findsOneWidget);
      expect(find.text('Karim S.'), findsOneWidget);
    });

    testWidgets('tapping the card body does not navigate', (tester) async {
      await _pumpScreen(
        tester,
        RideGroupsScreen(repository: _FakeRepository(groups: _sampleGroups)),
      );
      await tester.pumpAndSettle();

      // الميعاد والملخص والمكان: مفيش أي حاجة منهم بتفتح التفاصيل
      await tester.tap(find.text('Sun 6 Dec · 8:00 AM'));
      await tester.tap(find.text('Karim S. + 3 riders'));
      await tester.tap(find.text('Pickup at Makram Ebeid').first);
      await tester.pumpAndSettle();
      expect(find.byType(GroupDetailsScreen), findsNothing);

      // مساحة الضغط حوالين "Details" مريحة (≥ 48 طول)
      final Size detailsTarget = tester.getSize(
        find.ancestor(of: find.text('Details').first, matching: find.byType(InkWell)).first,
      );
      expect(detailsTarget.height, greaterThanOrEqualTo(48));
    });
  });

  group('GroupDetailsScreen', () {
    testWidgets('shows driver, pickup and riders; phone is text only', (
      tester,
    ) async {
      await _pumpScreen(tester, GroupDetailsScreen(group: _sampleGroups.first));

      expect(find.text('Makram Ebeid St., Building 12'), findsOneWidget);
      expect(find.text('3 min walk'), findsOneWidget);
      expect(find.text('+20 100 482 7731'), findsOneWidget);
      expect(find.text('Pickup time'), findsOneWidget);
      expect(find.text('Your pickup'), findsOneWidget);
      // "You" بيظهر مرتين: اسم الراكب والشارة
      expect(find.text('You'), findsNWidgets(2));
      expect(find.text('Rider'), findsNWidgets(2));
      // مفيش زرار اتصال
      expect(find.byIcon(Icons.call), findsNothing);
      expect(
        find.ancestor(
          of: find.byIcon(Icons.phone_outlined),
          matching: find.byType(IconButton),
        ),
        findsNothing,
      );
    });
  });

  // شاشات صغيرة جدًا وخط كبير: أي overflow بيفشّل الاختبار تلقائيًا
  group('Responsive (no overflow)', () {
    const Size smallPhone = Size(320, 568);

    testWidgets('Ride groups on a small phone with large text', (tester) async {
      await _pumpScreen(
        tester,
        RideGroupsScreen(repository: _FakeRepository(groups: _sampleGroups)),
        size: smallPhone,
        textScale: 1.3,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('Group details on a small phone with large text', (
      tester,
    ) async {
      await _pumpScreen(
        tester,
        GroupDetailsScreen(group: _sampleGroups.first),
        size: smallPhone,
        textScale: 1.3,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('Group details on a large phone', (tester) async {
      await _pumpScreen(
        tester,
        GroupDetailsScreen(group: _sampleGroups.first),
        size: const Size(480, 1000),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
