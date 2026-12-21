import 'dart:math';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jp_learning_tool/core/db/app_database.dart';
import 'package:jp_learning_tool/core/sync/sync_service.dart';
import 'package:jp_learning_tool/repositories/game_repository.dart';

class _GameTestSyncGateway implements SyncGateway {
  final Map<String, Map<String, dynamic>> userGameStats = {};
  DateTime _serverClock = DateTime.utc(2026, 12, 21, 12, 0, 0);

  DateTime _tick() {
    _serverClock = _serverClock.add(const Duration(seconds: 1));
    return _serverClock;
  }

  @override
  Future<void> upsertLessonProgress(List<Map<String, dynamic>> rows) async {}

  @override
  Future<void> upsertSrsCards(List<Map<String, dynamic>> rows) async {}

  @override
  Future<void> upsertItemMastery(List<Map<String, dynamic>> rows) async {}

  @override
  Future<void> upsertUserGameStats(List<Map<String, dynamic>> rows) async {
    for (final row in rows) {
      final key = row['user_id'] as String;
      final existing = userGameStats[key];
      final incomingClientAt =
          DateTime.parse(row['client_updated_at'] as String).toUtc();
      if (existing != null) {
        final existingClientAt =
            DateTime.parse(existing['client_updated_at'] as String).toUtc();
        if (incomingClientAt.isBefore(existingClientAt)) continue;
      }
      userGameStats[key] = {
        ...row,
        'updated_at': _tick().toIso8601String(),
      };
    }
  }

  @override
  Future<List<Map<String, dynamic>>> fetchLessonProgressDelta({
    required String userId,
    DateTime? since,
  }) async =>
      const [];

  @override
  Future<List<Map<String, dynamic>>> fetchSrsCardsDelta({
    required String userId,
    DateTime? since,
  }) async =>
      const [];

  @override
  Future<List<Map<String, dynamic>>> fetchItemMasteryDelta({
    required String userId,
    DateTime? since,
  }) async =>
      const [];

  @override
  Future<List<Map<String, dynamic>>> fetchUserGameStatsDelta({
    required String userId,
    DateTime? since,
  }) async {
    return userGameStats.values.where((row) {
      if (row['user_id'] != userId) return false;
      if (since == null) return true;
      return DateTime.parse(row['updated_at'] as String)
          .toUtc()
          .isAfter(since.toUtc());
    }).toList();
  }
}

Future<AppDatabase> _createTestDb() async {
  final db = AppDatabase(NativeDatabase.memory());
  await db.into(db.users).insert(
        UsersCompanion.insert(
          id: 'user-1',
          email: 'test@example.com',
          displayName: 'Test User',
        ),
      );
  return db;
}

Future<void> _seedCurriculum(AppDatabase db) async {
  // Japanese N5 lessons
  await db.into(db.lessons).insert(
        LessonsCompanion.insert(
          id: 'ja-n5-1',
          language: const Value('ja'),
          level: 'N5',
          lessonNumber: 1,
          title: 'N5 Lesson 1',
        ),
      );
  await db.into(db.lessons).insert(
        LessonsCompanion.insert(
          id: 'ja-n5-2',
          language: const Value('ja'),
          level: 'N5',
          lessonNumber: 2,
          title: 'N5 Lesson 2',
        ),
      );
  // English B1 lessons
  await db.into(db.lessons).insert(
        LessonsCompanion.insert(
          id: 'en-b1-1',
          language: const Value('en'),
          level: 'B1',
          lessonNumber: 1,
          title: 'B1 Lesson 1',
        ),
      );

  // 2 vocab items in ja-n5-1, 3 more in ja-n5-2
  await db.into(db.vocabItems).insert(
        VocabItemsCompanion.insert(
          id: 'v-ja-1',
          lessonId: 'ja-n5-1',
          word: 'ねこ',
          reading: 'ねこ',
          meaning: 'con mèo',
        ),
      );
  await db.into(db.vocabItems).insert(
        VocabItemsCompanion.insert(
          id: 'v-ja-2',
          lessonId: 'ja-n5-1',
          word: 'いぬ',
          reading: 'いぬ',
          meaning: 'con chó',
        ),
      );
  await db.into(db.vocabItems).insert(
        VocabItemsCompanion.insert(
          id: 'v-ja-3',
          lessonId: 'ja-n5-2',
          word: 'みず',
          reading: 'みず',
          meaning: 'nước',
        ),
      );
  await db.into(db.vocabItems).insert(
        VocabItemsCompanion.insert(
          id: 'v-ja-4',
          lessonId: 'ja-n5-2',
          word: 'ほん',
          reading: 'ほん',
          meaning: 'sách',
        ),
      );

  // Kanji in ja-n5-1
  await db.into(db.kanjiItems).insert(
        KanjiItemsCompanion.insert(
          id: 'k-ja-1',
          lessonId: 'ja-n5-1',
          character: '日',
          onyomi: const Value('ニチ'),
          kunyomi: const Value('ひ'),
          meaning: 'mặt trời',
        ),
      );

  // 2 English vocab items in en-b1-1
  await db.into(db.vocabItems).insert(
        VocabItemsCompanion.insert(
          id: 'v-en-1',
          lessonId: 'en-b1-1',
          word: 'resilient',
          reading: '/rɪˈzɪliənt/',
          meaning: 'kiên cường',
        ),
      );
  await db.into(db.vocabItems).insert(
        VocabItemsCompanion.insert(
          id: 'v-en-2',
          lessonId: 'en-b1-1',
          word: 'collaborate',
          reading: '/kəˈlæbəreɪt/',
          meaning: 'hợp tác',
        ),
      );
}

void main() {
  test('REQ-01: Daily Quest increments streak once per day and sets isDirty',
      () async {
    final db = await _createTestDb();
    addTearDown(db.close);

    var now = DateTime(2026, 12, 20, 10, 0);
    var mutatedCount = 0;
    final repo = GameRepository(
      db,
      nowProvider: () => now,
      onDataMutated: () => mutatedCount++,
    );

    // Day 1: first Daily Quest
    final day1 = await repo.recordGameResult(
      userId: 'user-1',
      earnedXp: 50,
      isDailyQuest: true,
    );
    expect(day1.currentStreak, 1);
    expect(day1.longestStreak, 1);
    expect(day1.xp, 50);
    expect(day1.dailyQuestDate, '2026-12-20');
    expect(day1.isDirty, isTrue);
    expect(mutatedCount, 1);

    // Same day: second Daily Quest adds XP without incrementing streak
    final sameDay = await repo.recordGameResult(
      userId: 'user-1',
      earnedXp: 30,
      isDailyQuest: true,
    );
    expect(sameDay.currentStreak, 1);
    expect(sameDay.xp, 80);

    // Day 2: consecutive day increments streak
    now = DateTime(2026, 12, 21, 9, 0);
    final day2 = await repo.recordGameResult(
      userId: 'user-1',
      earnedXp: 40,
      isDailyQuest: true,
    );
    expect(day2.currentStreak, 2);
    expect(day2.longestStreak, 2);
    expect(day2.xp, 120);
    expect(day2.dailyQuestDate, '2026-12-21');
  });

  test('REQ-02: Missed day resets currentStreak to 1 while preserving longest',
      () async {
    final db = await _createTestDb();
    addTearDown(db.close);

    var now = DateTime(2026, 12, 18, 10, 0);
    final repo = GameRepository(db, nowProvider: () => now);

    await repo.recordGameResult(userId: 'user-1', earnedXp: 20, isDailyQuest: true);
    now = DateTime(2026, 12, 19, 10, 0);
    await repo.recordGameResult(userId: 'user-1', earnedXp: 20, isDailyQuest: true);

    // Skip 2026-12-20, play on 2026-12-21
    now = DateTime(2026, 12, 21, 10, 0);
    final afterMiss = await repo.recordGameResult(
      userId: 'user-1',
      earnedXp: 25,
      isDailyQuest: true,
    );
    expect(afterMiss.currentStreak, 1);
    expect(afterMiss.longestStreak, 2);
    expect(afterMiss.xp, 65);
    expect(afterMiss.dailyQuestDate, '2026-12-21');
  });

  test('REQ-03: English course excludes Kanji and filters to en VocabItems',
      () async {
    final db = await _createTestDb();
    addTearDown(db.close);
    await _seedCurriculum(db);

    final repo = GameRepository(db, random: Random(42));
    final enDeck = await repo.buildDeck(
      userId: 'user-1',
      language: 'en',
      level: 'B1',
      itemType: GameItemType.kanji, // Should be ignored for 'en'
      limit: 10,
    );

    expect(enDeck.length, 2);
    expect(enDeck.every((item) => item.language == 'en'), isTrue);
    expect(enDeck.every((item) => item.type == GameItemType.vocab), isTrue);

    final emptyDeck = await repo.buildDeck(
      userId: 'user-1',
      language: 'fr',
      level: 'A1',
      limit: 10,
    );
    expect(emptyDeck, isEmpty);
  });

  test('REQ-04: Small lesson falls back to same level & caps < 4 choices',
      () async {
    final db = await _createTestDb();
    addTearDown(db.close);
    await _seedCurriculum(db);

    // Mark v-ja-3 (in ja-n5-2) as due SRS card; verify SrsCards is never mutated
    final dueTime = DateTime.utc(2026, 12, 20, 0, 0);
    await db.into(db.srsCards).insert(
          SrsCardsCompanion.insert(
            id: 'srs-1',
            userId: 'user-1',
            itemType: 'vocab',
            itemId: 'v-ja-3',
            nextReviewAt: dueTime,
            intervalDays: const Value(3),
          ),
        );

    final repo = GameRepository(
      db,
      nowProvider: () => DateTime(2026, 12, 21, 10, 0),
      random: Random(7),
    );

    // ja-n5-1 has only 2 vocab items, so Speed Blitz draws distractors from ja-n5-2
    final jaQuestions = await repo.buildSpeedBlitzQuestions(
      userId: 'user-1',
      language: 'ja',
      level: 'N5',
      lessonId: 'ja-n5-1',
      itemType: GameItemType.vocab,
      count: 4,
    );
    expect(jaQuestions.length, 4);
    for (final q in jaQuestions) {
      expect(q.options.length, 4);
      expect(q.options[q.correctIndex], q.target.meaning);
    }

    // en-b1-1 has only 2 distinct meanings in 'en' total -> capped at 2 options
    final enQuestions = await repo.buildSpeedBlitzQuestions(
      userId: 'user-1',
      language: 'en',
      level: 'B1',
      lessonId: 'en-b1-1',
      count: 4,
    );
    expect(enQuestions.length, 2);
    for (final q in enQuestions) {
      expect(q.options.length, 2);
      expect(q.options[q.correctIndex], q.target.meaning);
    }

    // Verify SrsCards was NOT mutated
    final srsAfter = await (db.select(db.srsCards)
          ..where((c) => c.id.equals('srs-1')))
        .getSingle();
    expect(srsAfter.intervalDays, 3);
    expect(srsAfter.repetitions, 0);
  });

  test('REQ-06: SyncService pushes dirty user_game_stats and merges LWW deltas',
      () async {
    final db = await _createTestDb();
    addTearDown(db.close);

    final gateway = _GameTestSyncGateway();
    final syncService = SyncService(db, gateway: gateway);
    addTearDown(syncService.dispose);

    final repo = GameRepository(
      db,
      nowProvider: () => DateTime(2026, 12, 21, 10, 0),
    );
    await repo.recordGameResult(
      userId: 'user-1',
      earnedXp: 60,
      isDailyQuest: true,
    );

    final pushResult = await syncService.syncAll('user-1');
    expect(pushResult.isSuccess, isTrue);
    expect(pushResult.pushedCount, 1);
    expect(gateway.userGameStats['user-1']?['xp'], 60);
    expect(gateway.userGameStats['user-1']?['current_streak'], 1);

    final localAfterPush = await repo.getStats('user-1');
    expect(localAfterPush?.isDirty, isFalse);

    // Simulate newer remote update from another device
    gateway.userGameStats['user-1'] = {
      'id': localAfterPush!.id,
      'user_id': 'user-1',
      'xp': 150,
      'current_streak': 3,
      'longest_streak': 5,
      'last_played_date': '2026-12-22',
      'daily_quest_date': '2026-12-22',
      'client_updated_at': DateTime.utc(2026, 12, 22, 10, 0).toIso8601String(),
      'updated_at': DateTime.utc(2026, 12, 22, 10, 1).toIso8601String(),
      'deleted_at': null,
    };

    final pullResult = await syncService.syncAll('user-1');
    expect(pullResult.isSuccess, isTrue);
    expect(pullResult.pulledCount, 1);

    final localAfterPull = await repo.getStats('user-1');
    expect(localAfterPull?.xp, 150);
    expect(localAfterPull?.currentStreak, 3);
    expect(localAfterPull?.longestStreak, 5);
    expect(localAfterPull?.isDirty, isFalse);
  });

  test('Best time saves first record, celebrates faster, encourages slower',
      () async {
    final db = await _createTestDb();
    addTearDown(db.close);
    final repo = GameRepository(db);

    final first = await repo.recordBestTimeSeconds(
      userId: 'user-1',
      gameType: 'match_pairs',
      level: 'N5',
      lessonId: 'ja-n5-1',
      elapsedSeconds: 18,
    );
    expect(first.isFirstRecord, isTrue);
    expect(first.isNewRecord, isFalse);
    expect(first.bestSeconds, 18);

    // Slower run: keep 18s and encourage
    final slower = await repo.recordBestTimeSeconds(
      userId: 'user-1',
      gameType: 'match_pairs',
      level: 'N5',
      lessonId: 'ja-n5-1',
      elapsedSeconds: 24,
    );
    expect(slower.isFirstRecord, isFalse);
    expect(slower.isNewRecord, isFalse);
    expect(slower.bestSeconds, 18);
    expect(slower.toFeedbackLine(), contains('18s'));

    // Faster run: update to 12s and celebrate new record
    final faster = await repo.recordBestTimeSeconds(
      userId: 'user-1',
      gameType: 'match_pairs',
      level: 'N5',
      lessonId: 'ja-n5-1',
      elapsedSeconds: 12,
    );
    expect(faster.isNewRecord, isTrue);
    expect(faster.previousBestSeconds, 18);
    expect(faster.bestSeconds, 12);
    expect(faster.toFeedbackLine(), contains('Chúc mừng kỷ lục mới: 12s'));

    // Different lesson has independent best time
    final otherLesson = await repo.getBestTimeSeconds(
      userId: 'user-1',
      gameType: 'match_pairs',
      level: 'N5',
      lessonId: 'ja-n5-2',
    );
    expect(otherLesson, isNull);
  });
}
