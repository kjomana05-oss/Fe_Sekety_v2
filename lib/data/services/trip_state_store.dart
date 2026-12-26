import 'package:fe_sekty/data/models/rating_model.dart';
import 'package:fe_sekty/data/models/trip_status.dart';
import 'package:flutter/foundation.dart';

/// حالة الرحلات اللي بتتغير أثناء استخدام التطبيق (مكانها الذاكرة بس):
/// مرحلة الرحلة، مين ركب، مين لغى مقعده، مين اتقيّم، ومسودات التقييم.
/// كل الشاشات والـ mock repositories بيقروا ويكتبوا هنا، فالحالة بتفضل
/// موجودة لما المستخدم يرجع ويفتح الشاشة تاني، وبتتمسح لما التطبيق يتقفل.
// TODO: connect to updated backend
// (الـ backend هيبقى هو المرجع لكل ده، والـ store ده يتشال أو يبقى cache بس)
class TripStateStore {
  TripStateStore._();

  // نسخة واحدة مشتركة في التطبيق كله
  static final TripStateStore instance = TripStateStore._();

  final Map<String, TripStatus> _statuses = {}; // groupId ← مرحلة الرحلة
  final Map<String, Set<String>> _onBoardIds = {}; // groupId ← الطلاب اللي ركبوا
  final Map<String, Set<String>> _ratedRiderIds = {}; // groupId ← الطلاب اللي السواق قيّمهم
  final Map<String, Map<String, RatingModel>> _riderDrafts = {}; // مسودات N04b
  final Map<String, RatingModel> _tripRatings = {}; // groupId ← تقييم الراكب للسواق
  final Map<String, Set<String>> _removedRiderIds = {}; // groupId ← اللي لغوا مقعدهم

  // ---------------------------------------------------------------- مرحلة الرحلة

  /// المرحلة المحفوظة، أو null لو الرحلة متلمستش (يبقى نستخدم اللي جاي من الداتا).
  TripStatus? statusOf(String groupId) => _statuses[groupId];

  void setStatus(String groupId, TripStatus status) =>
      _statuses[groupId] = status;

  // ---------------------------------------------------------------- إلغاء المقعد

  /// شيل راكب من الرحلة (لغى مقعده).
  void removeRider(String groupId, String riderId) =>
      _removedRiderIds.putIfAbsent(groupId, () => {}).add(riderId);

  /// الركاب اللي لغوا مقعدهم في الرحلة دي (الـ repositories بتشيلهم من الداتا).
  Set<String> removedRiderIdsOf(String groupId) =>
      Set.unmodifiable(_removedRiderIds[groupId] ?? const <String>{});

  // ---------------------------------------------------------------- الركوب

  /// الطلاب اللي ركبوا؛ أول مرة بتتملى من [initial] (اللي جاي من الداتا).
  Set<String> onBoardIdsOf(String groupId, {Iterable<String> initial = const []}) =>
      _onBoardIds.putIfAbsent(groupId, () => {...initial});

  // ---------------------------------------------------------------- تقييم السواق للطلاب

  /// الطلاب اللي اتبعت تقييمهم خلاص (مينفعش يتقيّموا تاني).
  Set<String> ratedRiderIdsOf(String groupId) =>
      Set.unmodifiable(_ratedRiderIds[groupId] ?? const <String>{});

  bool isRiderRated(String groupId, String riderId) =>
      _ratedRiderIds[groupId]?.contains(riderId) ?? false;

  void markRidersRated(String groupId, Iterable<String> riderIds) {
    _ratedRiderIds.putIfAbsent(groupId, () => {}).addAll(riderIds);
    // التقييم اتبعت ← المسودة بتاعته ملهاش لازمة
    final drafts = _riderDrafts[groupId];
    if (drafts != null) riderIds.forEach(drafts.remove);
  }

  /// مسودة تقييم طالب (بتفضل موجودة بعد "Later" أو الرجوع).
  RatingModel draftFor(String groupId, String riderId) =>
      _riderDrafts[groupId]?[riderId] ?? const RatingModel();

  void saveDraft(String groupId, String riderId, RatingModel draft) =>
      _riderDrafts.putIfAbsent(groupId, () => {})[riderId] = draft;

  // ---------------------------------------------------------------- تقييم الراكب للرحلة

  /// hasRatedByMe: الراكب الحالي قيّم الرحلة دي قبل كده؟
  bool hasRatedTrip(String groupId) => _tripRatings.containsKey(groupId);

  RatingModel? tripRatingOf(String groupId) => _tripRatings[groupId];

  void markTripRated(String groupId, RatingModel rating) =>
      _tripRatings[groupId] = rating;

  /// مسح كل حاجة (للاختبارات بس).
  @visibleForTesting
  void reset() {
    _statuses.clear();
    _onBoardIds.clear();
    _ratedRiderIds.clear();
    _riderDrafts.clear();
    _tripRatings.clear();
    _removedRiderIds.clear();
  }
}
