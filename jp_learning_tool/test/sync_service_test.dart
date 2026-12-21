import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jp_learning_tool/core/db/app_database.dart';
import 'package:jp_learning_tool/core/sync/sync_service.dart';
import 'package:jp_learning_tool/repositories/study_repository.dart';

class FakeSyncGateway implements SyncGateway {
  final Map<String, Map<String, dynamic>> lessonProgress = {};
  final Map<String, Map<String, dynamic>> srsCards = {};
  final Map<String, Map<String, dynamic>> itemMastery = {};
  final Map<String, Map<String, dynamic>> userGameStats = {};

  Object? nextError;
  bool ignoreUpsertWrites = false;
  int upsertCalls = 0;
  int fetchCalls = 0;
  Future<void> Function()? onUpsertHook;
  DateTime _serverClock = DateTime.utc(2026, 12, 20, 12, 0, 0);

  DateTime _tickServerTime() {
    _serverClock = _serverClock.add(const Duration(seconds: 1));
    return _serverClock;
  }

  @override
  Future<void> upsertLessonProgress(List<Map<String, dynamic>> rows) async {
    if (nextError != null) throw nextError!;
    upsertCalls++;
    await onUpsertHook?.call();
    if (ignoreUpsertWrites) return;
    for (final row in rows) {
      final key = '${row['user_id']}|${row['lesson_id']}';
      final existing = lessonProgress[key];
      final incomingClientAt =
          DateTime.parse(row['client_updated_at'] as String).toUtc();
      if (existing != null) {
        final existingClientAt =
            DateTime.parse(existing['client_updated_at'] as String).toUtc();
        if (incomingClientAt.isBefore(existingClientAt)) continue;
      }
      lessonProgress[key] = {
        ...row,
        'updated_at': _tickServerTime().toIso8601String(),
      };
    }
  }

  @override
  Future<void> upsertSrsCards(List<Map<String, dynamic>> rows) async {
    if (nextError != null) throw nextError!;
    upsertCalls++;
    await onUpsertHook?.call();
    for (final row in rows) {
      final key = '${row['user_id']}|${row['item_type']}|${row['item_id']}';
      final existing = srsCards[key];
      final incomingClientAt =
          DateTime.parse(row['client_updated_at'] as String).toUtc();
      if (existing != null) {
        final existingClientAt =
            DateTime.parse(existing['client_updated_at'] as String).toUtc();
        if (incomingClientAt.isBefore(existingClientAt)) continue;
      }
      srsCards[key] = {
        ...row,
        'updated_at': _tickServerTime().toIso8601String(),
      };
    }
  }

  @override
  Future<void> upsertItemMastery(List<Map<String, dynamic>> rows) async {
    if (nextError != null) throw nextError!;
    upsertCalls++;
    await onUpsertHook?.call();
    for (final row in rows) {
      final key = '${row['user_id']}|${row['item_type']}|${row['item_id']}';
      final existing = itemMastery[key];
      final incomingClientAt =
          DateTime.parse(row['client_updated_at'] as String).toUtc();
      if (existing != null) {
        final existingClientAt =
            DateTime.parse(existing['client_updated_at'] as String).toUtc();
        if (incomingClientAt.isBefore(existingClientAt)) continue;
      }
      itemMastery[key] = {
        ...row,
        'updated_at': _tickServerTime().toIso8601String(),
      };
    }
  }

  @override
  Future<void> upsertUserGameStats(List<Map<String, dynamic>> rows) async {
    if (nextError != null) throw nextError!;
    upsertCalls++;
    await onUpsertHook?.call();
    if (ignoreUpsertWrites) return;
    for (final row in rows) {
      final key = '${row['user_id']}';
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
        'updated_at': _tickServerTime().toIso8601String(),
      };
    }
  }

  List<Map<String, dynamic>> _filterDelta(
    Iterable<Map<String, dynamic>> rows,
    String userId,
    DateTime? since,
  ) {
    return rows.where((row) {
      if (row['user_id'] != userId) return false;
      if (since == null) return true;
      final updatedAt = DateTime.parse(row['updated_at'] as String).toUtc();
      return updatedAt.isAfter(since.toUtc());
    }).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> fetchLessonProgressDelta({
    required String userId,
    DateTime? since,
  }) async {
    if (nextError != null) throw nextError!;
    fetchCalls++;
    return _filterDelta(lessonProgress.values, userId, since);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchSrsCardsDelta({
    required String userId,
    DateTime? since,
  }) async {
    if (nextError != null) throw nextError!;
    fetchCalls++;
    return _filterDelta(srsCards.values, userId, since);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchItemMasteryDelta({
    required String userId,
    DateTime? since,
  }) async {
    if (nextError != null) throw nextError!;
    fetchCalls++;
    return _filterDelta(itemMastery.values, userId, since);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchUserGameStatsDelta({
    required String userId,
    DateTime? since,
  }) async {
    if (nextError != null) throw nextError!;
    fetchCalls++;
    return _filterDelta(userGameStats.values, userId, since);
  }
}

Future<AppDatabase> _createSeededDb() async {
  final db = AppDatabase(NativeDatabase.memory());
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
  await db.into(db.vocabItems).insert(
        VocabItemsCompanion.insert(
          id: 'vocab-2',
          lessonId: 'n5-lesson-1',
          word: 'あなた',
          reading: 'あなた',
          meaning: 'bạn',
        ),
      );
  await db.into(db.kanjiItems).insert(
        KanjiItemsCompanion.insert(
          id: 'kanji-1',
          lessonId: 'n5-lesson-1',
          character: '日',
          meaning: 'nhật',
        ),
      );
  return db;
}

void main() {
  group('SyncService bidirectional delta sync & recovery', () {
    late FakeSyncGateway gateway;

    setUp(() {
      gateway = FakeSyncGateway();
    });

    test('push dirty offline mutations & restore 100% on fresh install (REQ-07, REQ-08, OKR-2, OKR-3)', () async {
      final deviceADb = await _createSeededDb();
      final studyA = StudyRepository(deviceADb);
      SyncResult? telemetry;
      final syncA = SyncService(
        deviceADb,
        gateway: gateway,
        onSyncComplete: (r) => telemetry = r,
      );

      // Offline study on Device A.
      await studyA.setItemMastery(
        userId: 'user-1',
        lessonId: 'n5-lesson-1',
        itemType: 'vocab',
        itemId: 'vocab-1',
        isDone: true,
      );
      await studyA.setItemFavorite(
        userId: 'user-1',
        itemType: 'kanji',
        itemId: 'kanji-1',
        isFavorite: true,
      );
      await studyA.recordSrsReview(
        userId: 'user-1',
        itemType: 'vocab',
        itemId: 'vocab-1',
        quality: 4,
      );
      // Create and undo vocab-2 SRS card (soft-delete).
      await studyA.recordSrsReview(
        userId: 'user-1',
        itemType: 'vocab',
        itemId: 'vocab-2',
        quality: 4,
      );
      await studyA.restoreSrsCard(
        userId: 'user-1',
        itemType: 'vocab',
        itemId: 'vocab-2',
        previous: null,
      );

      final pushResult = await syncA.syncAll('user-1');
      expect(pushResult.isSuccess, isTrue);
      expect(pushResult.pushedCount, 5); // 1 lesson_progress + 2 item_mastery + 2 srs_cards
      expect(pushResult.durationMs, lessThan(2000));
      expect(telemetry, isNotNull);
      expect(telemetry!.errorCode, isNull);

      // All local rows on Device A should now be clean.
      final dirtyLeft = await (deviceADb.select(deviceADb.srsCards)
            ..where((c) => c.userId.equals('user-1') & c.isDirty.equals(true)))
          .get();
      expect(dirtyLeft, isEmpty);

      // Cursor saved in AppMetadata.
      final cursorRow = await (deviceADb.select(deviceADb.appMetadata)
            ..where((m) => m.key.equals(SyncService.cursorKey('user-1'))))
          .getSingleOrNull();
      expect(cursorRow, isNotNull);

      await deviceADb.close();

      // Fresh install on Device B (clean DB with seeded curriculum + user profile).
      final deviceBDb = await _createSeededDb();
      final studyB = StudyRepository(deviceBDb);
      final syncB = SyncService(deviceBDb, gateway: gateway);

      final pullResult = await syncB.syncAll('user-1');
      expect(pullResult.isSuccess, isTrue);
      expect(pullResult.pushedCount, 0);
      expect(pullResult.pulledCount, 5);

      final progressMap = await studyB.getProgressMap('user-1');
      expect(progressMap['n5-lesson-1']?.status, 'in_progress');

      final favKanji = await studyB.getFavoriteKanjiItems('user-1');
      expect(favKanji.map((k) => k.id), ['kanji-1']);

      final section = await studyB.getLessonSectionStatus(
        userId: 'user-1',
        lessonId: 'n5-lesson-1',
      );
      expect(section.masteredVocabIds, {'vocab-1'});
      expect(section.favoriteKanjiIds, {'kanji-1'});

      // Active SRS card restored, undone SRS card remains soft-deleted.
      final activeCard = await studyB.getSrsCard(
        userId: 'user-1',
        itemType: 'vocab',
        itemId: 'vocab-1',
      );
      expect(activeCard, isNotNull);
      final undoneCard = await studyB.getSrsCard(
        userId: 'user-1',
        itemType: 'vocab',
        itemId: 'vocab-2',
      );
      expect(undoneCard, isNull);

      await deviceBDb.close();
    });

    test('offline SocketException keeps isDirty=true, retains cursor, and retries next online sync (REQ-07a, REQ-08)', () async {
      final db = await _createSeededDb();
      final study = StudyRepository(db);
      final sync = SyncService(db, gateway: gateway);

      await study.setItemFavorite(
        userId: 'user-1',
        itemType: 'vocab',
        itemId: 'vocab-1',
        isFavorite: true,
      );

      gateway.nextError = const SocketException('Network unreachable');
      final failResult = await sync.syncAll('user-1');
      expect(failResult.isSuccess, isFalse);
      expect(failResult.errorCode, 'network_offline');

      final rowAfterFail = await (db.select(db.itemMastery)
            ..where((m) => m.userId.equals('user-1')))
          .getSingle();
      expect(rowAfterFail.isDirty, isTrue);

      final cursorAfterFail = await (db.select(db.appMetadata)
            ..where((m) => m.key.equals(SyncService.cursorKey('user-1'))))
          .getSingleOrNull();
      expect(cursorAfterFail, isNull);

      // Reconnect and sync again.
      gateway.nextError = null;
      final retryResult = await sync.syncAll('user-1');
      expect(retryResult.isSuccess, isTrue);
      expect(retryResult.pushedCount, 1);

      final rowAfterRetry = await (db.select(db.itemMastery)
            ..where((m) => m.userId.equals('user-1')))
          .getSingle();
      expect(rowAfterRetry.isDirty, isFalse);

      await db.close();
    });

    test('LWW pull guard skips overwriting dirty local row on older or same-second remote row', () async {
      final db = await _createSeededDb();
      final sync = SyncService(db, gateway: gateway);

      final olderTime = DateTime.utc(2026, 12, 20, 10, 0, 0);
      final localTime = DateTime.utc(2026, 12, 20, 11, 0, 0);

      // Remote has older status='in_progress' from another device.
      gateway.lessonProgress['user-1|n5-lesson-1'] = {
        'id': 'remote-lp-1',
        'user_id': 'user-1',
        'lesson_id': 'n5-lesson-1',
        'status': 'in_progress',
        'quiz_score': null,
        'kaiwa_done': false,
        'reading_done': false,
        'client_updated_at': olderTime.toIso8601String(),
        'updated_at': olderTime.toIso8601String(),
        'deleted_at': null,
      };

      // Local has newer dirty status='completed'.
      await db.into(db.lessonProgress).insert(
            LessonProgressCompanion.insert(
              id: 'local-lp-1',
              userId: 'user-1',
              lessonId: 'n5-lesson-1',
              status: const Value('completed'),
              updatedAt: Value(localTime),
              isDirty: const Value(true),
            ),
          );

      // Simulate concurrent mutation during push + server still returning older row during pull.
      gateway.ignoreUpsertWrites = true;
      gateway.onUpsertHook = () async {
        gateway.onUpsertHook = null;
        sync.notifyMutation();
        // Allow pass 2 to proceed normally after pass 1 exercises the pull guard.
        gateway.ignoreUpsertWrites = false;
      };

      // Also test same-second tie directly on pass 1 by using exact localTime on remote.
      gateway.lessonProgress['user-1|n5-lesson-1']!['client_updated_at'] =
          localTime.toIso8601String();

      final res = await sync.syncAll('user-1');
      expect(res.isSuccess, isTrue);

      final local = await (db.select(db.lessonProgress)
            ..where((p) => p.userId.equals('user-1')))
          .getSingle();
      expect(local.status, 'completed');
      expect(local.isDirty, isFalse);
      // Server now has 'completed' from pass 2 resync.
      expect(gateway.lessonProgress['user-1|n5-lesson-1']!['status'], 'completed');

      await db.close();
    });

    test('mutationEpoch preserves same-second concurrent edit during in-flight push and resyncs', () async {
      final db = await _createSeededDb();
      final study = StudyRepository(db);
      final sync = SyncService(db, gateway: gateway);

      await study.setItemFavorite(
        userId: 'user-1',
        itemType: 'vocab',
        itemId: 'vocab-1',
        isFavorite: true,
      );

      final completedResults = <SyncResult>[];
      final syncWithTelemetry = SyncService(
        db,
        gateway: gateway,
        onSyncComplete: completedResults.add,
      );

      // Simulate user toggling favorite off in the SAME second while push is in flight.
      gateway.onUpsertHook = () async {
        gateway.onUpsertHook = null;
        await (db.update(db.itemMastery)
              ..where((m) => m.itemId.equals('vocab-1')))
            .write(
          const ItemMasteryCompanion(
            isFavorite: Value(false),
            isDirty: Value(true),
          ),
        );
        syncWithTelemetry.notifyMutation();
      };

      await syncWithTelemetry.syncAll('user-1');

      // Pass 1 skipped clearing isDirty; pass 2 pushed the updated isFavorite=false.
      expect(completedResults, hasLength(2));
      expect(gateway.itemMastery['user-1|vocab|vocab-1']!['is_favorite'], isFalse);

      final row = await (db.select(db.itemMastery)
            ..where((m) => m.itemId.equals('vocab-1')))
          .getSingle();
      expect(row.isFavorite, isFalse);
      expect(row.isDirty, isFalse);

      sync.dispose();
      await db.close();
    });

    test('coalesced syncAll awaits in-flight future and cancelPendingSync cancels debounce', () async {
      final db = await _createSeededDb();
      final study = StudyRepository(db);
      final sync = SyncService(
        db,
        gateway: gateway,
        debounceDuration: const Duration(milliseconds: 50),
      );

      await study.setItemFavorite(
        userId: 'user-1',
        itemType: 'vocab',
        itemId: 'vocab-1',
        isFavorite: true,
      );

      final gate = Completer<void>();
      gateway.onUpsertHook = () async {
        gateway.onUpsertHook = null;
        await gate.future;
      };

      final f1 = sync.syncAll('user-1');
      // Give f1 a tick to enter upsertItemMastery.
      await Future<void>.delayed(Duration.zero);
      final f2 = sync.syncAll('user-1');

      gate.complete();
      final results = await Future.wait([f1, f2]);
      expect(results[0].pushedCount, 1);
      expect(results[1].pushedCount, 1);

      // Verify cancelPendingSync cancels scheduled debounce.
      final fetchesBefore = gateway.fetchCalls;
      sync.scheduleSync('user-1');
      sync.cancelPendingSync();
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(gateway.fetchCalls, fetchesBefore);

      await db.close();
    });

    test('scheduleSync debounces rapid mutations into a single sync', () async {
      final db = await _createSeededDb();
      final sync = SyncService(
        db,
        gateway: gateway,
        debounceDuration: const Duration(milliseconds: 50),
      );

      sync.scheduleSync('user-1');
      sync.scheduleSync('user-1');
      sync.scheduleSync('user-1');

      await Future<void>.delayed(const Duration(milliseconds: 120));
      // 4 tables fetched once = 4 fetch calls.
      expect(gateway.fetchCalls, 4);

      sync.dispose();
      await db.close();
    });

    test(
        'reconciles lesson status to completed when all tabs are done across devices and pushes completed status',
        () async {
      // Device A completes vocab-1 and kanji-1 (all items in n5-lesson-1),
      // while Device B had a newer 'in_progress' lesson_progress write.
      final dbA = await _createSeededDb();
      final studyA = StudyRepository(dbA);
      final syncA = SyncService(dbA, gateway: gateway);

      await studyA.setItemMastery(
        userId: 'user-1',
        lessonId: 'n5-lesson-1',
        itemType: 'vocab',
        itemId: 'vocab-1',
        isDone: true,
      );
      await studyA.setItemMastery(
        userId: 'user-1',
        lessonId: 'n5-lesson-1',
        itemType: 'vocab',
        itemId: 'vocab-2',
        isDone: true,
      );
      await studyA.setItemMastery(
        userId: 'user-1',
        lessonId: 'n5-lesson-1',
        itemType: 'kanji',
        itemId: 'kanji-1',
        isDone: true,
      );
      await syncA.syncAll('user-1');
      await dbA.close();

      // Simulate Device B having a newer 'in_progress' row (e.g. opened lesson
      // offline after Device A completed it).
      final dbB = await _createSeededDb();
      final studyB = StudyRepository(dbB);
      final syncB = SyncService(dbB, gateway: gateway);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await studyB.upsertLessonProgress(
        userId: 'user-1',
        lessonId: 'n5-lesson-1',
        status: 'in_progress',
      );

      final resultB = await syncB.syncAll('user-1');
      expect(resultB.isSuccess, isTrue);

      // Device B's local lesson_progress should be reconciled to 'completed'
      // and pushed back to the gateway.
      final localProgress = await studyB.getProgressMap('user-1');
      expect(localProgress['n5-lesson-1']?.status, 'completed');
      expect(
        gateway.lessonProgress['user-1|n5-lesson-1']?['status'],
        'completed',
      );

      await dbB.close();
    });
  });
}
