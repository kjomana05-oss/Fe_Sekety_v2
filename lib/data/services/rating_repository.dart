import 'package:fe_sekty/data/models/rating_model.dart';
import 'package:fe_sekty/data/services/trip_state_store.dart';

/// يرميه [RatingRepository] برسالة جاهزة للعرض (مثلًا لو التقييم اتبعت قبل كده).
class RatingException implements Exception {
  final String message;

  const RatingException(this.message);

  @override
  String toString() => message;
}

/// إرسال التقييمات بعد ما الرحلة تخلص.
/// الشاشات بتعتمد على الـ interface دي بس، فاستبدال الـ mock بالـ API الحقيقي
/// بيتم من مكان واحد ([instance]).
abstract interface class RatingRepository {
  // نقطة الربط الوحيدة: غيّر الـ instance هنا لما الـ API يجهز
  static const RatingRepository instance = MockRatingRepository();

  /// N04: الراكب بيقيّم السواق (مرة واحدة بس لكل رحلة).
  Future<void> rateTrip({
    required String groupId,
    required String driverId,
    required RatingModel rating,
  });

  /// N04b: السواق بيقيّم طالب أو أكتر (riderId ← تقييم). ممكن على مراحل.
  Future<void> rateRiders({
    required String groupId,
    required Map<String, RatingModel> ratings,
  });
}

/// بينتظر لحظة وبعدين بيحفظ في [TripStateStore]، وبيرفض أي تقييم مكرر
/// زي ما الـ backend الحقيقي المفروض يعمل.
class MockRatingRepository implements RatingRepository {
  const MockRatingRepository();

  static const Duration _delay = Duration(milliseconds: 800); // محاكاة زمن الشبكة

  @override
  Future<void> rateTrip({
    required String groupId,
    required String driverId,
    required RatingModel rating,
  }) async {
    // TODO: connect to updated backend
    // (مثلًا POST /rides/{groupId}/rating و body: rating.toJson() + driver_id)
    final TripStateStore store = TripStateStore.instance;
    if (store.hasRatedTrip(groupId)) {
      throw const RatingException('You already rated this trip.');
    }
    await Future.delayed(_delay);
    store.markTripRated(groupId, rating);
  }

  @override
  Future<void> rateRiders({
    required String groupId,
    required Map<String, RatingModel> ratings,
  }) async {
    // TODO: connect to updated backend
    // (مثلًا POST /rides/{groupId}/rider-ratings و body: [{rider_id, stars, comment}])
    final TripStateStore store = TripStateStore.instance;
    if (ratings.keys.any((id) => store.isRiderRated(groupId, id))) {
      throw const RatingException('Some of these riders are already rated.');
    }
    await Future.delayed(_delay);
    store.markRidersRated(groupId, ratings.keys);
  }
}
