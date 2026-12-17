import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../core/db/app_database.dart';

/// Manages per-user lesson progress and SM-2 spaced repetition state.
class StudyRepository {
  final AppDatabase _db;
  final Uuid _uuid = const Uuid();

  StudyRepository(this._db);

  Future<Map<String, LessonProgressData>> getProgressMap(String userId) async {
    final rows = await (_db.select(_db.lessonProgress)
          ..where((p) => p.userId.equals(userId)))
        .get();
    return {for (final row in rows) row.lessonId: row};
  }

  Future<void> upsertLessonProgress({
    required String userId,
    required String lessonId,
    required String status,
    int? quizScore,
  }) async {
    final existing = await (_db.select(_db.lessonProgress)
          ..where((p) => p.userId.equals(userId) & p.lessonId.equals(lessonId)))
        .getSingleOrNull();

    final now = DateTime.now();
    if (existing == null) {
      await _db.into(_db.lessonProgress).insert(
            LessonProgressCompanion.insert(
              id: _uuid.v4(),
              userId: userId,
              lessonId: lessonId,
              status: Value(status),
              quizScore: Value(quizScore),
              updatedAt: Value(now),
            ),
          );
    } else {
      await (_db.update(_db.lessonProgress)
            ..where((p) => p.id.equals(existing.id)))
          .write(
        LessonProgressCompanion(
          status: Value(status),
          quizScore: Value(quizScore ?? existing.quizScore),
          updatedAt: Value(now),
        ),
      );
    }
  }

  /// Records a review using a simplified SM-2 algorithm (quality 0..5).
  Future<void> recordSrsReview({
    required String userId,
    required String itemType,
    required String itemId,
    required int quality,
  }) async {
    final existing = await (_db.select(_db.srsCards)
          ..where((c) =>
              c.userId.equals(userId) &
              c.itemType.equals(itemType) &
              c.itemId.equals(itemId)))
        .getSingleOrNull();

    final now = DateTime.now();
    var ease = existing?.easeFactor ?? 2.5;
    var reps = existing?.repetitions ?? 0;
    var interval = existing?.intervalDays ?? 0;

    if (quality < 3) {
      reps = 0;
      interval = 1;
    } else {
      if (reps == 0) {
        interval = 1;
      } else if (reps == 1) {
        interval = 6;
      } else {
        interval = (interval * ease).round();
      }
      reps += 1;
    }

    ease = (ease + (0.1 - (5 - quality) * (0.08 + (5 - quality) * 0.02)))
        .clamp(1.3, 3.0);
    final nextReview = now.add(Duration(days: interval));

    if (existing == null) {
      await _db.into(_db.srsCards).insert(
            SrsCardsCompanion.insert(
              id: _uuid.v4(),
              userId: userId,
              itemType: itemType,
              itemId: itemId,
              easeFactor: Value(ease),
              intervalDays: Value(interval),
              repetitions: Value(reps),
              nextReviewAt: nextReview,
              updatedAt: Value(now),
            ),
          );
    } else {
      await (_db.update(_db.srsCards)..where((c) => c.id.equals(existing.id)))
          .write(
        SrsCardsCompanion(
          easeFactor: Value(ease),
          intervalDays: Value(interval),
          repetitions: Value(reps),
          nextReviewAt: Value(nextReview),
          updatedAt: Value(now),
        ),
      );
    }
  }

  Future<int> getDueSrsCount(String userId) async {
    final now = DateTime.now();
    final rows = await (_db.select(_db.srsCards)
          ..where((c) =>
              c.userId.equals(userId) &
              c.nextReviewAt.isSmallerOrEqualValue(now)))
        .get();
    return rows.length;
  }

  /// Returns all due Kanji items for [userId] ordered by earliest due date.
  Future<List<KanjiItem>> getDueKanjiItems(String userId) async {
    final now = DateTime.now();
    final query = _db.select(_db.kanjiItems).join([
      innerJoin(
        _db.srsCards,
        _db.srsCards.itemId.equalsExp(_db.kanjiItems.id),
      ),
    ])
      ..where(_db.srsCards.userId.equals(userId) &
          _db.srsCards.itemType.equals('kanji') &
          _db.srsCards.nextReviewAt.isSmallerOrEqualValue(now))
      ..orderBy([OrderingTerm.asc(_db.srsCards.nextReviewAt)]);

    final rows = await query.get();
    return rows.map((row) => row.readTable(_db.kanjiItems)).toList();
  }

  /// Returns the count of due Kanji SRS cards for [userId].
  Future<int> getDueKanjiCount(String userId) async {
    final now = DateTime.now();
    final rows = await (_db.select(_db.srsCards)
          ..where((c) =>
              c.userId.equals(userId) &
              c.itemType.equals('kanji') &
              c.nextReviewAt.isSmallerOrEqualValue(now)))
        .get();
    return rows.length;
  }
}
