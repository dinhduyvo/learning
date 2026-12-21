import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jp_learning_tool/core/db/app_database.dart';
import 'package:jp_learning_tool/core/session/session_service.dart';
import 'package:jp_learning_tool/core/settings/display_settings.dart';
import 'package:jp_learning_tool/core/sync/sync_service.dart';
import 'package:jp_learning_tool/features/curriculum/home_screen.dart';
import 'package:jp_learning_tool/repositories/auth_repository.dart';
import 'package:jp_learning_tool/repositories/curriculum_repository.dart';
import 'package:jp_learning_tool/repositories/study_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import 'helpers/fake_auth_gateway.dart';

class _ConfigurableSyncGateway implements SyncGateway {
  final Map<String, Map<String, dynamic>> lessonProgress = {};
  final Map<String, Map<String, dynamic>> srsCards = {};
  final Map<String, Map<String, dynamic>> itemMastery = {};
  final Map<String, Map<String, dynamic>> userGameStats = {};

  Object? nextError;
  Duration? artificialDelay;
  int upsertCalls = 0;
  int fetchCalls = 0;
  DateTime _serverClock = DateTime.utc(2026, 12, 20, 12, 0, 0);

  DateTime _tickServerTime() {
    _serverClock = _serverClock.add(const Duration(seconds: 1));
    return _serverClock;
  }

  Future<void> _maybeFailOrDelay() async {
    if (artificialDelay != null) {
      await Future<void>.delayed(artificialDelay!);
    }
    if (nextError != null) {
      throw nextError!;
    }
  }

  @override
  Future<void> upsertLessonProgress(List<Map<String, dynamic>> rows) async {
    await _maybeFailOrDelay();
    upsertCalls++;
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
    await _maybeFailOrDelay();
    upsertCalls++;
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
    await _maybeFailOrDelay();
    upsertCalls++;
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
    await _maybeFailOrDelay();
    upsertCalls++;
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
    await _maybeFailOrDelay();
    fetchCalls++;
    return _filterDelta(lessonProgress.values, userId, since);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchSrsCardsDelta({
    required String userId,
    DateTime? since,
  }) async {
    await _maybeFailOrDelay();
    fetchCalls++;
    return _filterDelta(srsCards.values, userId, since);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchItemMasteryDelta({
    required String userId,
    DateTime? since,
  }) async {
    await _maybeFailOrDelay();
    fetchCalls++;
    return _filterDelta(itemMastery.values, userId, since);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchUserGameStatsDelta({
    required String userId,
    DateTime? since,
  }) async {
    await _maybeFailOrDelay();
    fetchCalls++;
    return _filterDelta(userGameStats.values, userId, since);
  }
}

class _OfflineSignOutAuthGateway extends FakeAuthGateway {
  @override
  Future<void> signOut() async {
    throw const SocketException('Offline signout');
  }
}

Future<void> _seedCurriculum(AppDatabase db) async {
  await db.into(db.lessons).insert(
        LessonsCompanion.insert(
          id: 'n5-lesson-1',
          level: 'N5',
          lessonNumber: 1,
          title: 'Bài 1: Chào hỏi',
        ),
      );
  await db.into(db.lessons).insert(
        LessonsCompanion.insert(
          id: 'n5-lesson-2',
          level: 'N5',
          lessonNumber: 2,
          title: 'Bài 2: Gia đình',
        ),
      );
  await db.into(db.vocabItems).insert(
        VocabItemsCompanion.insert(
          id: 'vocab-1',
          lessonId: 'n5-lesson-1',
          word: 'こんにちは',
          reading: 'こんにちは',
          meaning: 'Xin chào',
        ),
      );
  await db.into(db.appMetadata).insertOnConflictUpdate(
        AppMetadataCompanion.insert(key: 'seed_version', value: '1'),
      );
}

Widget _buildHomeTestApp({
  required User user,
  required AuthRepository authRepo,
  required CurriculumRepository curriculumRepo,
  required StudyRepository studyRepo,
  required SyncService syncService,
  required VoidCallback onLoggedOut,
}) {
  final displaySettings = DisplaySettingsController();
  return DisplaySettingsScope(
    controller: displaySettings,
    child: MaterialApp(
      home: HomeScreen(
        user: user,
        authRepository: authRepo,
        curriculumRepository: curriculumRepo,
        studyRepository: studyRepo,
        syncService: syncService,
        onLoggedOut: onLoggedOut,
        themeMode: ThemeMode.light,
        onToggleTheme: () {},
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('REQ-09 & REQ-09a: Offline logout safety and clean wipe', () {
    test('AuthRepository.logout wipes user tables and sync cursors even when offline',
        () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedCurriculum(db);

      final session = SessionService();
      final gateway = _OfflineSignOutAuthGateway();
      final authRepo = AuthRepository(db, session, gateway: gateway);

      final user = await authRepo.register(
        email: 'wipe@example.com',
        password: 'password123',
        displayName: 'Wipe User',
      );
      final studyRepo = StudyRepository(db);
      await studyRepo.upsertLessonProgress(
        userId: user.id,
        lessonId: 'n5-lesson-1',
        status: 'completed',
        quizScore: 95,
      );
      await studyRepo.recordSrsReview(
        userId: user.id,
        itemType: 'vocab',
        itemId: 'vocab-1',
        quality: 4,
      );
      await studyRepo.setItemFavorite(
        userId: user.id,
        itemType: 'vocab',
        itemId: 'vocab-1',
        isFavorite: true,
      );
      await db.into(db.appMetadata).insertOnConflictUpdate(
            AppMetadataCompanion.insert(
              key: SyncService.cursorKey(user.id),
              value: DateTime.now().toUtc().toIso8601String(),
            ),
          );

      await authRepo.logout();

      expect(await db.select(db.users).get(), isEmpty);
      expect(await db.select(db.lessonProgress).get(), isEmpty);
      expect(await db.select(db.srsCards).get(), isEmpty);
      expect(await db.select(db.itemMastery).get(), isEmpty);
      expect(
        await (db.select(db.appMetadata)
              ..where((m) => m.key.equals(SyncService.cursorKey(user.id))))
            .getSingleOrNull(),
        isNull,
      );
      // Curriculum and non-cursor metadata stay intact.
      expect(await db.select(db.lessons).get(), hasLength(2));
      expect(
        await (db.select(db.appMetadata)
              ..where((m) => m.key.equals('seed_version')))
            .getSingleOrNull(),
        isNotNull,
      );
      expect(await session.getCurrentUserId(), isNull);
    });

    test('pushBeforeLogout returns false on timeout when gateway is slow', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedCurriculum(db);

      final session = SessionService();
      final authRepo = AuthRepository(db, session, gateway: FakeAuthGateway());
      final user = await authRepo.register(
        email: 'timeout@example.com',
        password: 'password123',
        displayName: 'Timeout User',
      );
      final studyRepo = StudyRepository(db);
      await studyRepo.upsertLessonProgress(
        userId: user.id,
        lessonId: 'n5-lesson-1',
        status: 'in_progress',
      );

      final syncGateway = _ConfigurableSyncGateway()
        ..artificialDelay = const Duration(milliseconds: 250);
      final syncService = SyncService(db, gateway: syncGateway);
      addTearDown(syncService.dispose);

      final ok = await syncService.pushBeforeLogout(
        user.id,
        timeout: const Duration(milliseconds: 40),
      );
      expect(ok, isFalse);
      expect(await syncService.hasDirtyRows(user.id), isTrue);
    });

    testWidgets(
        'Offline logout with dirty rows warns user; cancel preserves data, confirm wipes',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedCurriculum(db);

      final session = SessionService();
      final authGateway = FakeAuthGateway();
      final authRepo = AuthRepository(db, session, gateway: authGateway);
      final user = await authRepo.register(
        email: 'offline-logout@example.com',
        password: 'password123',
        displayName: 'Offline User',
      );
      final studyRepo = StudyRepository(db);
      await studyRepo.upsertLessonProgress(
        userId: user.id,
        lessonId: 'n5-lesson-1',
        status: 'in_progress',
        quizScore: 70,
      );

      final syncGateway = _ConfigurableSyncGateway()
        ..nextError = const SocketException('Offline');
      final syncService = SyncService(db, gateway: syncGateway);
      addTearDown(syncService.dispose);

      var loggedOut = false;
      await tester.pumpWidget(
        _buildHomeTestApp(
          user: user,
          authRepo: authRepo,
          curriculumRepo: CurriculumRepository(db),
          studyRepo: studyRepo,
          syncService: syncService,
          onLoggedOut: () => loggedOut = true,
        ),
      );
      await tester.pumpAndSettle();

      // Open profile settings sheet and tap Đăng xuất.
      await tester.tap(find.byTooltip('Cài đặt hồ sơ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đăng xuất'));
      await tester.pumpAndSettle();

      // Warning dialog appears; cancel keeps user logged in and dirty rows intact.
      expect(find.text('Dữ liệu chưa được đồng bộ'), findsOneWidget);
      await tester.tap(find.text('Hủy'));
      await tester.pumpAndSettle();

      expect(loggedOut, isFalse);
      final progressAfterCancel = await db.select(db.lessonProgress).get();
      expect(progressAfterCancel, hasLength(1));
      expect(progressAfterCancel.first.isDirty, isTrue);

      // Re-open profile settings, tap Đăng xuất, then confirm wipe.
      await tester.tap(find.byTooltip('Cài đặt hồ sơ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đăng xuất'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đăng xuất và xóa'));
      await tester.pumpAndSettle();

      expect(loggedOut, isTrue);
      expect(await db.select(db.users).get(), isEmpty);
      expect(await db.select(db.lessonProgress).get(), isEmpty);
    });
  });

  group('REQ-10 & REQ-10a: 401 recovery and manual sync trigger', () {
    testWidgets(
        '401 pauses sync, preserves dirty rows, and in-place re-login resumes sync',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedCurriculum(db);

      final session = SessionService();
      final authGateway = FakeAuthGateway();
      final authRepo = AuthRepository(db, session, gateway: authGateway);
      final user = await authRepo.register(
        email: 'expired@example.com',
        password: 'secret123',
        displayName: 'Expired User',
      );
      final studyRepo = StudyRepository(db);
      await studyRepo.upsertLessonProgress(
        userId: user.id,
        lessonId: 'n5-lesson-1',
        status: 'completed',
        quizScore: 100,
      );

      final syncGateway = _ConfigurableSyncGateway()
        ..nextError = const sb.AuthException('JWT expired', statusCode: '401');
      final syncService = SyncService(db, gateway: syncGateway);
      addTearDown(syncService.dispose);

      await tester.pumpWidget(
        _buildHomeTestApp(
          user: user,
          authRepo: authRepo,
          curriculumRepo: CurriculumRepository(db),
          studyRepo: studyRepo,
          syncService: syncService,
          onLoggedOut: () {},
        ),
      );
      await tester.pumpAndSettle();

      // Trigger sync -> 401 sets sessionExpired and pauses further syncs.
      final firstResult = await syncService.syncAll(user.id);
      await tester.pumpAndSettle();

      expect(firstResult.errorCode, 'auth_401');
      expect(syncService.sessionExpired.value, isTrue);
      expect(await syncService.hasDirtyRows(user.id), isTrue);

      // Paused sync should not hit gateway.
      final callsBefore = syncGateway.upsertCalls;
      final pausedResult = await syncService.syncAll(user.id);
      expect(pausedResult.errorCode, 'auth_401');
      expect(syncGateway.upsertCalls, callsBefore);

      // Re-login banner is visible on HomeScreen.
      expect(find.text('Đăng nhập lại'), findsOneWidget);

      // Clear server error so post-login sync succeeds.
      syncGateway.nextError = null;

      await tester.tap(find.text('Đăng nhập lại'));
      await tester.pumpAndSettle();

      // Wrong password shows inline error and stays in dialog.
      await tester.enterText(find.byType(TextField).last, 'wrongpass');
      await tester.tap(find.text('Đăng nhập'));
      await tester.pumpAndSettle();
      expect(find.text('Email hoặc mật khẩu không đúng.'), findsOneWidget);

      // Correct password re-authenticates, clears sessionExpired, and pushes dirty rows.
      await tester.enterText(find.byType(TextField).last, 'secret123');
      await tester.tap(find.text('Đăng nhập'));
      await tester.pumpAndSettle();

      expect(syncService.sessionExpired.value, isFalse);
      expect(find.text('Đăng nhập lại'), findsNothing);
      expect(await syncService.hasDirtyRows(user.id), isFalse);
      expect(syncGateway.lessonProgress['${user.id}|n5-lesson-1']?['quiz_score'],
          100);
    });

    testWidgets('Đồng bộ ngay shows success SnackBar online and error SnackBar offline',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await _seedCurriculum(db);

      final session = SessionService();
      final authRepo = AuthRepository(db, session, gateway: FakeAuthGateway());
      final user = await authRepo.register(
        email: 'manual@example.com',
        password: 'password123',
        displayName: 'Manual User',
      );
      final studyRepo = StudyRepository(db);
      await studyRepo.upsertLessonProgress(
        userId: user.id,
        lessonId: 'n5-lesson-1',
        status: 'in_progress',
      );

      final syncGateway = _ConfigurableSyncGateway()
        ..nextError = const SocketException('Offline');
      final syncService = SyncService(db, gateway: syncGateway);
      addTearDown(syncService.dispose);

      await tester.pumpWidget(
        _buildHomeTestApp(
          user: user,
          authRepo: authRepo,
          curriculumRepo: CurriculumRepository(db),
          studyRepo: studyRepo,
          syncService: syncService,
          onLoggedOut: () {},
        ),
      );
      await tester.pumpAndSettle();

      // Initially has dirty local rows -> shows pending upload icon.
      expect(find.byIcon(Icons.cloud_upload_outlined), findsOneWidget);

      // Offline manual sync shows non-blocking error SnackBar & error icon.
      await tester.tap(find.byTooltip('Đồng bộ ngay'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
      expect(
        find.text('Không thể đồng bộ lúc này. Dữ liệu vẫn được lưu trên máy.'),
        findsOneWidget,
      );
      expect(await syncService.hasDirtyRows(user.id), isTrue);

      // Go online and tap Đồng bộ ngay via AppBar -> shows up-to-date icon.
      syncGateway.nextError = null;
      await tester.tap(find.byTooltip('Đồng bộ ngay'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.cloud_done_outlined), findsOneWidget);
      expect(find.text('Đã đồng bộ (đẩy 1, tải 1)'), findsOneWidget);
      expect(await syncService.hasDirtyRows(user.id), isFalse);
    });
  });

  group('OKR-3 QA: Multi-device LWW convergence', () {
    test('Device A & Device B offline edits converge deterministically via LWW',
        () async {
      final dbA = AppDatabase(NativeDatabase.memory());
      final dbB = AppDatabase(NativeDatabase.memory());
      addTearDown(dbA.close);
      addTearDown(dbB.close);
      await _seedCurriculum(dbA);
      await _seedCurriculum(dbB);

      const userId = 'multi-device-user';
      for (final db in [dbA, dbB]) {
        await db.into(db.users).insert(
              UsersCompanion.insert(
                id: userId,
                email: 'multi@example.com',
                displayName: 'Multi User',
              ),
            );
      }

      final sharedServer = _ConfigurableSyncGateway();
      final syncA = SyncService(dbA, gateway: sharedServer);
      final syncB = SyncService(dbB, gateway: sharedServer);
      addTearDown(syncA.dispose);
      addTearDown(syncB.dispose);

      final t1 = DateTime.utc(2026, 12, 20, 10, 0, 0);
      final t2 = DateTime.utc(2026, 12, 20, 10, 5, 0);

      // Device A edits Lesson 1 at t1 and favorites Vocab 1.
      await dbA.into(dbA.lessonProgress).insert(
            LessonProgressCompanion.insert(
              id: 'lp-a-1',
              userId: userId,
              lessonId: 'n5-lesson-1',
              status: const Value('in_progress'),
              quizScore: const Value(60),
              updatedAt: Value(t1),
              isDirty: const Value(true),
            ),
          );
      await dbA.into(dbA.itemMastery).insert(
            ItemMasteryCompanion.insert(
              id: 'im-a-1',
              userId: userId,
              itemType: 'vocab',
              itemId: 'vocab-1',
              isFavorite: const Value(true),
              updatedAt: Value(t1),
              isDirty: const Value(true),
            ),
          );

      // Device B edits Lesson 1 at newer t2 and starts Lesson 2 at t2.
      await dbB.into(dbB.lessonProgress).insert(
            LessonProgressCompanion.insert(
              id: 'lp-b-1',
              userId: userId,
              lessonId: 'n5-lesson-1',
              status: const Value('completed'),
              quizScore: const Value(95),
              updatedAt: Value(t2),
              isDirty: const Value(true),
            ),
          );
      await dbB.into(dbB.lessonProgress).insert(
            LessonProgressCompanion.insert(
              id: 'lp-b-2',
              userId: userId,
              lessonId: 'n5-lesson-2',
              status: const Value('in_progress'),
              updatedAt: Value(t2),
              isDirty: const Value(true),
            ),
          );

      // Device A syncs first, then Device B syncs, then Device A pulls final convergence.
      await syncA.syncAll(userId);
      await syncB.syncAll(userId);
      await syncA.syncAll(userId);

      final studyA = StudyRepository(dbA);
      final studyB = StudyRepository(dbB);

      final progressA = await studyA.getProgressMap(userId);
      final progressB = await studyB.getProgressMap(userId);

      // Newer t2 wins on Lesson 1 across both devices.
      expect(progressA['n5-lesson-1']?.status, 'completed');
      expect(progressA['n5-lesson-1']?.quizScore, 95);
      expect(progressB['n5-lesson-1']?.status, 'completed');
      expect(progressB['n5-lesson-1']?.quizScore, 95);

      // Lesson 2 from Device B propagates to Device A.
      expect(progressA['n5-lesson-2']?.status, 'in_progress');
      expect(progressB['n5-lesson-2']?.status, 'in_progress');

      // Vocab 1 favorite from Device A propagates to Device B.
      final favA = await studyA.getFavoriteVocabItems(userId);
      final favB = await studyB.getFavoriteVocabItems(userId);
      expect(favA.map((v) => v.id), ['vocab-1']);
      expect(favB.map((v) => v.id), ['vocab-1']);

      expect(await syncA.hasDirtyRows(userId), isFalse);
      expect(await syncB.hasDirtyRows(userId), isFalse);
    });
  });
}
