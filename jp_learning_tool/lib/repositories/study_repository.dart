import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/db/app_database.dart';

/// Per-lesson completion breakdown across all four sections.
class LessonSectionStatus {
  final Set<String> masteredVocabIds;
  final Set<String> masteredGrammarIds;
  final Set<String> masteredKanjiIds;
  final Set<String> favoriteVocabIds;
  final Set<String> favoriteKanjiIds;
  final int vocabTotalCount;
  final int grammarTotalCount;
  final int kanjiTotalCount;
  final int kaiwaTotalCount;
  final bool kaiwaDone;
  final bool hasReading;
  final bool readingDone;
  final int? quizScore;
  final String language;
  final String lessonStatus;

  const LessonSectionStatus({
    required this.masteredVocabIds,
    required this.masteredGrammarIds,
    required this.masteredKanjiIds,
    this.favoriteVocabIds = const {},
    this.favoriteKanjiIds = const {},
    required this.vocabTotalCount,
    required this.grammarTotalCount,
    required this.kanjiTotalCount,
    required this.kaiwaTotalCount,
    required this.kaiwaDone,
    this.hasReading = false,
    this.readingDone = false,
    this.quizScore,
    this.language = 'ja',
    required this.lessonStatus,
  });

  int get vocabDoneCount => masteredVocabIds.length;
  int get grammarDoneCount => masteredGrammarIds.length;
  int get kanjiDoneCount => masteredKanjiIds.length;

  bool get isVocabDone => vocabTotalCount == 0 || vocabDoneCount >= vocabTotalCount;
  bool get isGrammarDone =>
      grammarTotalCount == 0 || grammarDoneCount >= grammarTotalCount;
  bool get isKanjiDone => kanjiTotalCount == 0 || kanjiDoneCount >= kanjiTotalCount;
  bool get isKaiwaDone => kaiwaTotalCount == 0 || kaiwaDone;
  bool get isReadingDone => !hasReading || readingDone;

  bool get allSectionsDone => language == 'en'
      ? isVocabDone && isGrammarDone && isKaiwaDone && isReadingDone
      : isVocabDone && isGrammarDone && isKanjiDone && isKaiwaDone;

  int get completedSectionsCount => language == 'en'
      ? (isVocabDone ? 1 : 0) +
          (isGrammarDone ? 1 : 0) +
          (isKaiwaDone ? 1 : 0) +
          (isReadingDone ? 1 : 0)
      : (isVocabDone ? 1 : 0) +
          (isGrammarDone ? 1 : 0) +
          (isKanjiDone ? 1 : 0) +
          (isKaiwaDone ? 1 : 0);

  LessonSectionStatus copyWith({
    Set<String>? masteredVocabIds,
    Set<String>? masteredGrammarIds,
    Set<String>? masteredKanjiIds,
    Set<String>? favoriteVocabIds,
    Set<String>? favoriteKanjiIds,
    int? vocabTotalCount,
    int? grammarTotalCount,
    int? kanjiTotalCount,
    int? kaiwaTotalCount,
    bool? kaiwaDone,
    bool? hasReading,
    bool? readingDone,
    int? quizScore,
    String? language,
    String? lessonStatus,
  }) {
    return LessonSectionStatus(
      masteredVocabIds: masteredVocabIds ?? this.masteredVocabIds,
      masteredGrammarIds: masteredGrammarIds ?? this.masteredGrammarIds,
      masteredKanjiIds: masteredKanjiIds ?? this.masteredKanjiIds,
      favoriteVocabIds: favoriteVocabIds ?? this.favoriteVocabIds,
      favoriteKanjiIds: favoriteKanjiIds ?? this.favoriteKanjiIds,
      vocabTotalCount: vocabTotalCount ?? this.vocabTotalCount,
      grammarTotalCount: grammarTotalCount ?? this.grammarTotalCount,
      kanjiTotalCount: kanjiTotalCount ?? this.kanjiTotalCount,
      kaiwaTotalCount: kaiwaTotalCount ?? this.kaiwaTotalCount,
      kaiwaDone: kaiwaDone ?? this.kaiwaDone,
      hasReading: hasReading ?? this.hasReading,
      readingDone: readingDone ?? this.readingDone,
      quizScore: quizScore ?? this.quizScore,
      language: language ?? this.language,
      lessonStatus: lessonStatus ?? this.lessonStatus,
    );
  }
}

/// Manages per-user lesson progress and SM-2 spaced repetition state.
class StudyRepository {
  final AppDatabase _db;
  final Uuid _uuid = const Uuid();
  VoidCallback? onDataMutated;

  StudyRepository(this._db, {this.onDataMutated});

  Future<Map<String, LessonProgressData>> getProgressMap(String userId) async {
    final rows = await (_db.select(_db.lessonProgress)
          ..where((p) => p.userId.equals(userId) & p.deletedAt.isNull()))
        .get();
    return {for (final row in rows) row.lessonId: row};
  }

  Future<void> upsertLessonProgress({
    required String userId,
    required String lessonId,
    required String status,
    int? quizScore,
    bool? kaiwaDone,
    bool? readingDone,
  }) async {
    final existing = await (_db.select(_db.lessonProgress)
          ..where((p) => p.userId.equals(userId) & p.lessonId.equals(lessonId)))
        .getSingleOrNull();

    final now = DateTime.now().toUtc();
    if (existing == null) {
      await _db.into(_db.lessonProgress).insert(
            LessonProgressCompanion.insert(
              id: _uuid.v4(),
              userId: userId,
              lessonId: lessonId,
              status: Value(status),
              quizScore: Value(quizScore),
              kaiwaDone: Value(kaiwaDone ?? false),
              readingDone: Value(readingDone ?? false),
              updatedAt: Value(now),
              isDirty: const Value(true),
              deletedAt: const Value(null),
            ),
          );
    } else {
      await (_db.update(_db.lessonProgress)
            ..where((p) => p.id.equals(existing.id)))
          .write(
        LessonProgressCompanion(
          status: Value(status),
          quizScore: Value(quizScore ?? existing.quizScore),
          kaiwaDone: Value(kaiwaDone ?? existing.kaiwaDone),
          readingDone: Value(readingDone ?? existing.readingDone),
          updatedAt: Value(now),
          isDirty: const Value(true),
          deletedAt: const Value(null),
        ),
      );
    }
    onDataMutated?.call();
  }

  /// Returns completion counts and item mastery IDs for each section of [lessonId].
  Future<LessonSectionStatus> getLessonSectionStatus({
    required String userId,
    required String lessonId,
  }) async {
    final vocabIds = (await (_db.select(_db.vocabItems)
              ..where((v) => v.lessonId.equals(lessonId)))
            .get())
        .map((v) => v.id)
        .toSet();
    final grammarIds = (await (_db.select(_db.grammarPoints)
              ..where((g) => g.lessonId.equals(lessonId)))
            .get())
        .map((g) => g.id)
        .toSet();
    final kanjiIds = (await (_db.select(_db.kanjiItems)
              ..where((k) => k.lessonId.equals(lessonId)))
            .get())
        .map((k) => k.id)
        .toSet();
    final kaiwaCount = (await (_db.select(_db.kaiwaLines)
              ..where((k) => k.lessonId.equals(lessonId)))
            .get())
        .length;

    final masteryRows = await (_db.select(_db.itemMastery)
          ..where((m) =>
              m.userId.equals(userId) &
              m.deletedAt.isNull() &
              (m.isDone.equals(true) | m.isFavorite.equals(true))))
        .get();

    final masteredVocabIds = <String>{};
    final masteredGrammarIds = <String>{};
    final masteredKanjiIds = <String>{};
    final favoriteVocabIds = <String>{};
    final favoriteKanjiIds = <String>{};

    for (final row in masteryRows) {
      switch (row.itemType) {
        case 'vocab':
          if (vocabIds.contains(row.itemId)) {
            if (row.isDone) masteredVocabIds.add(row.itemId);
            if (row.isFavorite) favoriteVocabIds.add(row.itemId);
          }
        case 'grammar':
          if (row.isDone && grammarIds.contains(row.itemId)) {
            masteredGrammarIds.add(row.itemId);
          }
        case 'kanji':
          if (kanjiIds.contains(row.itemId)) {
            if (row.isDone) masteredKanjiIds.add(row.itemId);
            if (row.isFavorite) favoriteKanjiIds.add(row.itemId);
          }
      }
    }

    final lesson = await (_db.select(_db.lessons)
          ..where((l) => l.id.equals(lessonId)))
        .getSingleOrNull();
    final readingPassage = await (_db.select(_db.readingPassages)
          ..where((r) => r.lessonId.equals(lessonId)))
        .getSingleOrNull();

    final progress = await (_db.select(_db.lessonProgress)
          ..where((p) =>
              p.userId.equals(userId) &
              p.lessonId.equals(lessonId) &
              p.deletedAt.isNull()))
        .getSingleOrNull();

    return LessonSectionStatus(
      masteredVocabIds: masteredVocabIds,
      masteredGrammarIds: masteredGrammarIds,
      masteredKanjiIds: masteredKanjiIds,
      favoriteVocabIds: favoriteVocabIds,
      favoriteKanjiIds: favoriteKanjiIds,
      vocabTotalCount: vocabIds.length,
      grammarTotalCount: grammarIds.length,
      kanjiTotalCount: kanjiIds.length,
      kaiwaTotalCount: kaiwaCount,
      kaiwaDone: progress?.kaiwaDone ?? false,
      hasReading: readingPassage != null,
      readingDone: progress?.readingDone ?? false,
      quizScore: progress?.quizScore,
      language: lesson?.language ?? 'ja',
      lessonStatus: progress?.status ?? 'not_started',
    );
  }

  /// Toggles manual completion for a vocab, grammar, or kanji item and syncs lesson status.
  Future<LessonSectionStatus> setItemMastery({
    required String userId,
    required String lessonId,
    required String itemType,
    required String itemId,
    required bool isDone,
  }) async {
    final existing = await (_db.select(_db.itemMastery)
          ..where((m) =>
              m.userId.equals(userId) &
              m.itemType.equals(itemType) &
              m.itemId.equals(itemId)))
        .getSingleOrNull();

    final now = DateTime.now().toUtc();
    if (existing == null) {
      await _db.into(_db.itemMastery).insert(
            ItemMasteryCompanion.insert(
              id: _uuid.v4(),
              userId: userId,
              itemType: itemType,
              itemId: itemId,
              isDone: Value(isDone),
              updatedAt: Value(now),
              isDirty: const Value(true),
              deletedAt: const Value(null),
            ),
          );
    } else {
      await (_db.update(_db.itemMastery)
            ..where((m) => m.id.equals(existing.id)))
          .write(
        ItemMasteryCompanion(
          isDone: Value(isDone),
          updatedAt: Value(now),
          isDirty: const Value(true),
          deletedAt: const Value(null),
        ),
      );
    }
    return _syncLessonCompletion(userId: userId, lessonId: lessonId);
  }

  /// Toggles favourite state for a vocab or kanji item so users can review it later.
  Future<void> setItemFavorite({
    required String userId,
    required String itemType,
    required String itemId,
    required bool isFavorite,
  }) async {
    final existing = await (_db.select(_db.itemMastery)
          ..where((m) =>
              m.userId.equals(userId) &
              m.itemType.equals(itemType) &
              m.itemId.equals(itemId)))
        .getSingleOrNull();

    final now = DateTime.now().toUtc();
    if (existing == null) {
      await _db.into(_db.itemMastery).insert(
            ItemMasteryCompanion.insert(
              id: _uuid.v4(),
              userId: userId,
              itemType: itemType,
              itemId: itemId,
              isFavorite: Value(isFavorite),
              updatedAt: Value(now),
              isDirty: const Value(true),
              deletedAt: const Value(null),
            ),
          );
    } else {
      await (_db.update(_db.itemMastery)
            ..where((m) => m.id.equals(existing.id)))
          .write(
        ItemMasteryCompanion(
          isFavorite: Value(isFavorite),
          updatedAt: Value(now),
          isDirty: const Value(true),
          deletedAt: const Value(null),
        ),
      );
    }
    onDataMutated?.call();
  }

  /// Returns all favourited vocabulary items for [userId].
  Future<List<VocabItem>> getFavoriteVocabItems(String userId) async {
    final query = _db.select(_db.vocabItems).join([
      innerJoin(
        _db.itemMastery,
        _db.itemMastery.itemId.equalsExp(_db.vocabItems.id),
      ),
    ])
      ..where(_db.itemMastery.userId.equals(userId) &
          _db.itemMastery.itemType.equals('vocab') &
          _db.itemMastery.isFavorite.equals(true) &
          _db.itemMastery.deletedAt.isNull())
      ..orderBy([OrderingTerm.desc(_db.itemMastery.updatedAt)]);
    final rows = await query.get();
    return rows.map((row) => row.readTable(_db.vocabItems)).toList();
  }

  /// Returns all favourited Kanji items for [userId].
  Future<List<KanjiItem>> getFavoriteKanjiItems(String userId) async {
    final query = _db.select(_db.kanjiItems).join([
      innerJoin(
        _db.itemMastery,
        _db.itemMastery.itemId.equalsExp(_db.kanjiItems.id),
      ),
    ])
      ..where(_db.itemMastery.userId.equals(userId) &
          _db.itemMastery.itemType.equals('kanji') &
          _db.itemMastery.isFavorite.equals(true) &
          _db.itemMastery.deletedAt.isNull())
      ..orderBy([OrderingTerm.desc(_db.itemMastery.updatedAt)]);
    final rows = await query.get();
    return rows.map((row) => row.readTable(_db.kanjiItems)).toList();
  }

  /// Toggles Kaiwa section completion for [lessonId] and syncs lesson status.
  Future<LessonSectionStatus> setKaiwaDone({
    required String userId,
    required String lessonId,
    required bool isDone,
  }) async {
    final existing = await (_db.select(_db.lessonProgress)
          ..where((p) =>
              p.userId.equals(userId) &
              p.lessonId.equals(lessonId) &
              p.deletedAt.isNull()))
        .getSingleOrNull();

    await upsertLessonProgress(
      userId: userId,
      lessonId: lessonId,
      status: existing?.status ?? 'in_progress',
      kaiwaDone: isDone,
    );

    return _syncLessonCompletion(userId: userId, lessonId: lessonId);
  }

  /// Saves Reading quiz score (0-100), marks readingDone = true, and syncs lesson status.
  Future<LessonSectionStatus> submitReadingQuiz({
    required String userId,
    required String lessonId,
    required int scorePercent,
  }) async {
    final existing = await (_db.select(_db.lessonProgress)
          ..where((p) =>
              p.userId.equals(userId) &
              p.lessonId.equals(lessonId) &
              p.deletedAt.isNull()))
        .getSingleOrNull();

    await upsertLessonProgress(
      userId: userId,
      lessonId: lessonId,
      status: existing?.status ?? 'in_progress',
      quizScore: scorePercent.clamp(0, 100),
      readingDone: true,
    );

    return _syncLessonCompletion(userId: userId, lessonId: lessonId);
  }

  Future<LessonSectionStatus> _syncLessonCompletion({
    required String userId,
    required String lessonId,
  }) async {
    final sectionStatus = await getLessonSectionStatus(
      userId: userId,
      lessonId: lessonId,
    );
    final nextStatus =
        sectionStatus.allSectionsDone ? 'completed' : 'in_progress';
    await upsertLessonProgress(
      userId: userId,
      lessonId: lessonId,
      status: nextStatus,
    );
    return sectionStatus.copyWith(lessonStatus: nextStatus);
  }

  /// Promotes any lesson whose sections are all completed (e.g. after a
  /// multi-device sync) to `'completed'` if its [LessonProgress.status] is not
  /// yet `'completed'`. Returns the number of reconciled lessons.
  Future<int> reconcileCompletedLessons(
    String userId, {
    bool notify = true,
  }) async {
    final lessons = await _db.select(_db.lessons).get();
    if (lessons.isEmpty) return 0;

    final progressRows = await (_db.select(_db.lessonProgress)
          ..where((p) => p.userId.equals(userId) & p.deletedAt.isNull()))
        .get();
    final progressByLesson = {for (final p in progressRows) p.lessonId: p};

    final masteryRows = await (_db.select(_db.itemMastery)
          ..where((m) =>
              m.userId.equals(userId) &
              m.deletedAt.isNull() &
              m.isDone.equals(true)))
        .get();
    final masteredVocab = <String>{};
    final masteredGrammar = <String>{};
    final masteredKanji = <String>{};
    for (final row in masteryRows) {
      switch (row.itemType) {
        case 'vocab':
          masteredVocab.add(row.itemId);
        case 'grammar':
          masteredGrammar.add(row.itemId);
        case 'kanji':
          masteredKanji.add(row.itemId);
      }
    }

    final vocabRows = await _db.select(_db.vocabItems).get();
    final grammarRows = await _db.select(_db.grammarPoints).get();
    final kanjiRows = await _db.select(_db.kanjiItems).get();
    final kaiwaRows = await _db.select(_db.kaiwaLines).get();
    final readingRows = await _db.select(_db.readingPassages).get();

    final vocabTotal = <String, int>{};
    final vocabDone = <String, int>{};
    for (final v in vocabRows) {
      vocabTotal[v.lessonId] = (vocabTotal[v.lessonId] ?? 0) + 1;
      if (masteredVocab.contains(v.id)) {
        vocabDone[v.lessonId] = (vocabDone[v.lessonId] ?? 0) + 1;
      }
    }

    final grammarTotal = <String, int>{};
    final grammarDone = <String, int>{};
    for (final g in grammarRows) {
      grammarTotal[g.lessonId] = (grammarTotal[g.lessonId] ?? 0) + 1;
      if (masteredGrammar.contains(g.id)) {
        grammarDone[g.lessonId] = (grammarDone[g.lessonId] ?? 0) + 1;
      }
    }

    final kanjiTotal = <String, int>{};
    final kanjiDone = <String, int>{};
    for (final k in kanjiRows) {
      kanjiTotal[k.lessonId] = (kanjiTotal[k.lessonId] ?? 0) + 1;
      if (masteredKanji.contains(k.id)) {
        kanjiDone[k.lessonId] = (kanjiDone[k.lessonId] ?? 0) + 1;
      }
    }

    final kaiwaTotal = <String, int>{};
    for (final k in kaiwaRows) {
      kaiwaTotal[k.lessonId] = (kaiwaTotal[k.lessonId] ?? 0) + 1;
    }

    final readingLessonIds = {for (final r in readingRows) r.lessonId};

    var reconciledCount = 0;
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      for (final lesson in lessons) {
        final existing = progressByLesson[lesson.id];
        if (existing?.status == 'completed') continue;

        final vTotal = vocabTotal[lesson.id] ?? 0;
        final gTotal = grammarTotal[lesson.id] ?? 0;
        final kTotal = kanjiTotal[lesson.id] ?? 0;
        final kwTotal = kaiwaTotal[lesson.id] ?? 0;
        final hasReading = readingLessonIds.contains(lesson.id);
        final isEn = lesson.language == 'en';

        final hasAnyContent = isEn
            ? (vTotal + gTotal + kwTotal > 0 || hasReading)
            : (vTotal + gTotal + kTotal + kwTotal > 0);
        if (!hasAnyContent) continue;

        final isVocabDone = vTotal == 0 || (vocabDone[lesson.id] ?? 0) >= vTotal;
        final isGrammarDone =
            gTotal == 0 || (grammarDone[lesson.id] ?? 0) >= gTotal;
        final isKanjiDone = kTotal == 0 || (kanjiDone[lesson.id] ?? 0) >= kTotal;
        final isKaiwaDone = kwTotal == 0 || (existing?.kaiwaDone ?? false);
        final isReadingDone = !hasReading || (existing?.readingDone ?? false);

        final allDone = isEn
            ? (isVocabDone && isGrammarDone && isKaiwaDone && isReadingDone)
            : (isVocabDone && isGrammarDone && isKanjiDone && isKaiwaDone);
        if (!allDone) continue;

        if (existing == null) {
          await _db.into(_db.lessonProgress).insert(
                LessonProgressCompanion.insert(
                  id: _uuid.v4(),
                  userId: userId,
                  lessonId: lesson.id,
                  status: const Value('completed'),
                  updatedAt: Value(now),
                  isDirty: const Value(true),
                  deletedAt: const Value(null),
                ),
              );
        } else {
          await (_db.update(_db.lessonProgress)
                ..where((p) => p.id.equals(existing.id)))
              .write(
            LessonProgressCompanion(
              status: const Value('completed'),
              updatedAt: Value(now),
              isDirty: const Value(true),
              deletedAt: const Value(null),
            ),
          );
        }
        reconciledCount++;
      }
    });

    if (reconciledCount > 0 && notify) {
      onDataMutated?.call();
    }
    return reconciledCount;
  }

  /// Returns the current [SrsCard] snapshot for an item, or `null` if none.
  Future<SrsCard?> getSrsCard({
    required String userId,
    required String itemType,
    required String itemId,
  }) {
    return (_db.select(_db.srsCards)
          ..where((c) =>
              c.userId.equals(userId) &
              c.itemType.equals(itemType) &
              c.itemId.equals(itemId) &
              c.deletedAt.isNull()))
        .getSingleOrNull();
  }

  /// Restores a previously snapshotted [SrsCard], or soft-deletes the row if [previous] is `null`.
  Future<void> restoreSrsCard({
    required String userId,
    required String itemType,
    required String itemId,
    required SrsCard? previous,
  }) async {
    final now = DateTime.now().toUtc();
    if (previous == null) {
      await (_db.update(_db.srsCards)
            ..where((c) =>
                c.userId.equals(userId) &
                c.itemType.equals(itemType) &
                c.itemId.equals(itemId)))
          .write(
        SrsCardsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          isDirty: const Value(true),
        ),
      );
      onDataMutated?.call();
      return;
    }

    final existing = await (_db.select(_db.srsCards)
          ..where((c) =>
              c.userId.equals(userId) &
              c.itemType.equals(itemType) &
              c.itemId.equals(itemId)))
        .getSingleOrNull();

    if (existing == null) {
      await _db.into(_db.srsCards).insert(
            SrsCardsCompanion.insert(
              id: previous.id,
              userId: previous.userId,
              itemType: previous.itemType,
              itemId: previous.itemId,
              easeFactor: Value(previous.easeFactor),
              intervalDays: Value(previous.intervalDays),
              repetitions: Value(previous.repetitions),
              nextReviewAt: previous.nextReviewAt.toUtc(),
              updatedAt: Value(now),
              isDirty: const Value(true),
              deletedAt: const Value(null),
            ),
          );
    } else {
      await (_db.update(_db.srsCards)..where((c) => c.id.equals(existing.id)))
          .write(
        SrsCardsCompanion(
          easeFactor: Value(previous.easeFactor),
          intervalDays: Value(previous.intervalDays),
          repetitions: Value(previous.repetitions),
          nextReviewAt: Value(previous.nextReviewAt.toUtc()),
          updatedAt: Value(now),
          isDirty: const Value(true),
          deletedAt: const Value(null),
        ),
      );
    }
    onDataMutated?.call();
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

    final now = DateTime.now().toUtc();
    final isActiveExisting = existing != null && existing.deletedAt == null;
    var ease = isActiveExisting ? existing.easeFactor : 2.5;
    var reps = isActiveExisting ? existing.repetitions : 0;
    var interval = isActiveExisting ? existing.intervalDays : 0;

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
              isDirty: const Value(true),
              deletedAt: const Value(null),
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
          isDirty: const Value(true),
          deletedAt: const Value(null),
        ),
      );
    }
    onDataMutated?.call();
  }

  Future<int> getDueSrsCount(String userId) async {
    final now = DateTime.now().toUtc();
    final rows = await (_db.select(_db.srsCards)
          ..where((c) =>
              c.userId.equals(userId) &
              c.deletedAt.isNull() &
              c.nextReviewAt.isSmallerOrEqualValue(now)))
        .get();
    return rows.length;
  }

  /// Returns all due vocabulary items for [userId] ordered by earliest due date.
  Future<List<VocabItem>> getDueVocabItems(String userId) async {
    final now = DateTime.now().toUtc();
    final query = _db.select(_db.vocabItems).join([
      innerJoin(
        _db.srsCards,
        _db.srsCards.itemId.equalsExp(_db.vocabItems.id),
      ),
    ])
      ..where(_db.srsCards.userId.equals(userId) &
          _db.srsCards.itemType.equals('vocab') &
          _db.srsCards.deletedAt.isNull() &
          _db.srsCards.nextReviewAt.isSmallerOrEqualValue(now))
      ..orderBy([OrderingTerm.asc(_db.srsCards.nextReviewAt)]);

    final rows = await query.get();
    return rows.map((row) => row.readTable(_db.vocabItems)).toList();
  }

  /// Returns all due Kanji items for [userId] ordered by earliest due date.
  Future<List<KanjiItem>> getDueKanjiItems(String userId) async {
    final now = DateTime.now().toUtc();
    final query = _db.select(_db.kanjiItems).join([
      innerJoin(
        _db.srsCards,
        _db.srsCards.itemId.equalsExp(_db.kanjiItems.id),
      ),
    ])
      ..where(_db.srsCards.userId.equals(userId) &
          _db.srsCards.itemType.equals('kanji') &
          _db.srsCards.deletedAt.isNull() &
          _db.srsCards.nextReviewAt.isSmallerOrEqualValue(now))
      ..orderBy([OrderingTerm.asc(_db.srsCards.nextReviewAt)]);

    final rows = await query.get();
    return rows.map((row) => row.readTable(_db.kanjiItems)).toList();
  }

  /// Returns the count of due Kanji SRS cards for [userId].
  Future<int> getDueKanjiCount(String userId) async {
    final now = DateTime.now().toUtc();
    final rows = await (_db.select(_db.srsCards)
          ..where((c) =>
              c.userId.equals(userId) &
              c.itemType.equals('kanji') &
              c.deletedAt.isNull() &
              c.nextReviewAt.isSmallerOrEqualValue(now)))
        .get();
    return rows.length;
  }
}
