import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jp_learning_tool/core/db/app_database.dart';
import 'package:jp_learning_tool/repositories/study_repository.dart';

AppDatabase _createInMemoryDb() => AppDatabase(NativeDatabase.memory());

Future<void> _seedUserAndLesson(AppDatabase db) async {
  await db.into(db.users).insert(
        UsersCompanion.insert(
          id: 'user-1',
          email: 'learner@example.com',
          displayName: 'Learner',
        ),
      );
  await db.into(db.lessons).insert(
        LessonsCompanion.insert(
          id: 'n5-lesson-1',
          level: 'N5',
          lessonNumber: 1,
          title: 'Lesson 1',
        ),
      );
  await db.into(db.vocabItems).insert(
        VocabItemsCompanion.insert(
          id: 'vocab-1',
          lessonId: 'n5-lesson-1',
          word: 'わたし',
          reading: 'わたし',
          meaning: 'tôi',
        ),
      );
  await db.into(db.kanjiItems).insert(
        KanjiItemsCompanion.insert(
          id: 'kanji-1',
          lessonId: 'n5-lesson-1',
          character: '日',
          meaning: 'nhật / ngày',
        ),
      );
}

void main() {
  group('StudyRepository sync tracking & soft-delete (REQ-05, REQ-06, OKR-1)', () {
    late AppDatabase db;
    late StudyRepository repo;
    var mutationNotifications = 0;

    setUp(() async {
      db = _createInMemoryDb();
      await _seedUserAndLesson(db);
      mutationNotifications = 0;
      repo = StudyRepository(
        db,
        onDataMutated: () => mutationNotifications++,
      );
    });

    tearDown(() async {
      await db.close();
    });

    test('mutations write UTC updatedAt, isDirty=true, deletedAt=null in <= 50ms', () async {
      final beforeUtc = DateTime.now().toUtc().subtract(const Duration(seconds: 2));
      final sw = Stopwatch()..start();

      await repo.upsertLessonProgress(
        userId: 'user-1',
        lessonId: 'n5-lesson-1',
        status: 'in_progress',
      );
      await repo.setItemMastery(
        userId: 'user-1',
        lessonId: 'n5-lesson-1',
        itemType: 'vocab',
        itemId: 'vocab-1',
        isDone: true,
      );
      await repo.setItemFavorite(
        userId: 'user-1',
        itemType: 'kanji',
        itemId: 'kanji-1',
        isFavorite: true,
      );
      await repo.recordSrsReview(
        userId: 'user-1',
        itemType: 'vocab',
        itemId: 'vocab-1',
        quality: 4,
      );

      sw.stop();
      final afterUtc = DateTime.now().toUtc().add(const Duration(seconds: 2));
      expect(sw.elapsedMilliseconds, lessThanOrEqualTo(50));
      expect(mutationNotifications, greaterThanOrEqualTo(4));

      final progress = await (db.select(db.lessonProgress)
            ..where((p) => p.userId.equals('user-1')))
          .getSingle();
      expect(progress.isDirty, isTrue);
      expect(progress.deletedAt, isNull);
      expect(progress.updatedAt.toUtc().isAfter(beforeUtc), isTrue);
      expect(progress.updatedAt.toUtc().isBefore(afterUtc), isTrue);

      final masteryRows = await (db.select(db.itemMastery)
            ..where((m) => m.userId.equals('user-1')))
          .get();
      expect(masteryRows, hasLength(2));
      for (final row in masteryRows) {
        expect(row.isDirty, isTrue);
        expect(row.deletedAt, isNull);
        expect(row.updatedAt.toUtc().isAfter(beforeUtc), isTrue);
        expect(row.updatedAt.toUtc().isBefore(afterUtc), isTrue);
      }

      final srs = await (db.select(db.srsCards)
            ..where((c) => c.userId.equals('user-1')))
          .getSingle();
      expect(srs.isDirty, isTrue);
      expect(srs.deletedAt, isNull);
      expect(srs.updatedAt.toUtc().isAfter(beforeUtc), isTrue);
      expect(srs.updatedAt.toUtc().isBefore(afterUtc), isTrue);
    });

    test('restoreSrsCard(previous: null) soft-deletes and excludes from active queries', () async {
      await repo.recordSrsReview(
        userId: 'user-1',
        itemType: 'vocab',
        itemId: 'vocab-1',
        quality: 4,
      );
      await repo.recordSrsReview(
        userId: 'user-1',
        itemType: 'kanji',
        itemId: 'kanji-1',
        quality: 4,
      );

      // Force both cards due in the past so due queries would return them if active.
      final past = DateTime.now().toUtc().subtract(const Duration(days: 1));
      await (db.update(db.srsCards)..where((c) => c.userId.equals('user-1')))
          .write(SrsCardsCompanion(nextReviewAt: Value(past)));

      expect(await repo.getDueSrsCount('user-1'), 2);
      expect(await repo.getDueKanjiCount('user-1'), 1);
      expect(await repo.getDueVocabItems('user-1'), hasLength(1));
      expect(await repo.getDueKanjiItems('user-1'), hasLength(1));

      // Undo creation of vocab-1 and kanji-1 cards.
      await repo.restoreSrsCard(
        userId: 'user-1',
        itemType: 'vocab',
        itemId: 'vocab-1',
        previous: null,
      );
      await repo.restoreSrsCard(
        userId: 'user-1',
        itemType: 'kanji',
        itemId: 'kanji-1',
        previous: null,
      );

      // Rows remain in DB with deletedAt != null and isDirty == true.
      final rawCards = await (db.select(db.srsCards)
            ..where((c) => c.userId.equals('user-1')))
          .get();
      expect(rawCards, hasLength(2));
      for (final card in rawCards) {
        expect(card.deletedAt, isNotNull);
        expect(card.isDirty, isTrue);
      }

      // Excluded from all active queries and due counts.
      expect(
        await repo.getSrsCard(
          userId: 'user-1',
          itemType: 'vocab',
          itemId: 'vocab-1',
        ),
        isNull,
      );
      expect(await repo.getDueSrsCount('user-1'), 0);
      expect(await repo.getDueKanjiCount('user-1'), 0);
      expect(await repo.getDueVocabItems('user-1'), isEmpty);
      expect(await repo.getDueKanjiItems('user-1'), isEmpty);
    });

    test('re-reviewing a soft-deleted SRS card reactivates row cleanly without unique conflict', () async {
      await repo.recordSrsReview(
        userId: 'user-1',
        itemType: 'vocab',
        itemId: 'vocab-1',
        quality: 5,
      );
      await repo.restoreSrsCard(
        userId: 'user-1',
        itemType: 'vocab',
        itemId: 'vocab-1',
        previous: null,
      );

      // Re-review after undo: should start fresh (repetitions = 1, interval = 1) and clear deletedAt.
      await repo.recordSrsReview(
        userId: 'user-1',
        itemType: 'vocab',
        itemId: 'vocab-1',
        quality: 4,
      );

      final active = await repo.getSrsCard(
        userId: 'user-1',
        itemType: 'vocab',
        itemId: 'vocab-1',
      );
      expect(active, isNotNull);
      expect(active!.deletedAt, isNull);
      expect(active.isDirty, isTrue);
      expect(active.repetitions, 1);
      expect(active.intervalDays, 1);
    });

    test('restoreSrsCard(previous: snapshot) restores previous SM-2 state with isDirty=true', () async {
      await repo.recordSrsReview(
        userId: 'user-1',
        itemType: 'vocab',
        itemId: 'vocab-1',
        quality: 4,
      );
      final firstSnapshot = await repo.getSrsCard(
        userId: 'user-1',
        itemType: 'vocab',
        itemId: 'vocab-1',
      );
      expect(firstSnapshot, isNotNull);

      await repo.recordSrsReview(
        userId: 'user-1',
        itemType: 'vocab',
        itemId: 'vocab-1',
        quality: 5,
      );
      final afterSecond = await repo.getSrsCard(
        userId: 'user-1',
        itemType: 'vocab',
        itemId: 'vocab-1',
      );
      expect(afterSecond!.repetitions, 2);

      await repo.restoreSrsCard(
        userId: 'user-1',
        itemType: 'vocab',
        itemId: 'vocab-1',
        previous: firstSnapshot,
      );
      final restored = await repo.getSrsCard(
        userId: 'user-1',
        itemType: 'vocab',
        itemId: 'vocab-1',
      );
      expect(restored, isNotNull);
      expect(restored!.repetitions, firstSnapshot!.repetitions);
      expect(restored.intervalDays, firstSnapshot.intervalDays);
      expect(restored.isDirty, isTrue);
      expect(restored.deletedAt, isNull);
    });
  });
}
