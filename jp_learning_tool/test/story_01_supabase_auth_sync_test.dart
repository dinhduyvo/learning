import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'package:jp_learning_tool/core/db/app_database.dart';
import 'package:jp_learning_tool/core/db/seed_loader.dart';
import 'package:jp_learning_tool/core/session/session_service.dart';
import 'package:jp_learning_tool/core/settings/display_settings.dart';
import 'package:jp_learning_tool/features/auth/auth_screen.dart';
import 'package:jp_learning_tool/features/curriculum/home_screen.dart';
import 'package:jp_learning_tool/main.dart';
import 'package:jp_learning_tool/repositories/auth_repository.dart';
import 'package:jp_learning_tool/repositories/curriculum_repository.dart';
import 'package:jp_learning_tool/repositories/study_repository.dart';

import 'helpers/fake_auth_gateway.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('REQ-03: Drift v5 -> v6 migration wipes legacy user tables and adds sync columns',
      () async {
    final tempDir = await Directory.systemTemp.createTemp('jp_v5_v6_mig_');
    final dbFile = File('${tempDir.path}/test_v5.sqlite');

    final rawDb = sqlite.sqlite3.open(dbFile.path);
    try {
      rawDb.execute('PRAGMA user_version = 5;');
      rawDb.execute('''
        CREATE TABLE users (
          id TEXT NOT NULL PRIMARY KEY,
          username TEXT NOT NULL UNIQUE,
          password_hash TEXT NOT NULL,
          salt TEXT NOT NULL,
          display_name TEXT NOT NULL,
          target_level TEXT NOT NULL DEFAULT 'N5',
          created_at INTEGER NOT NULL DEFAULT (strftime('%s', 'now'))
        );
      ''');
      rawDb.execute('''
        CREATE TABLE lessons (
          id TEXT NOT NULL PRIMARY KEY,
          language TEXT NOT NULL DEFAULT 'ja',
          level TEXT NOT NULL,
          lesson_number INTEGER NOT NULL,
          title TEXT NOT NULL,
          description TEXT NOT NULL DEFAULT ''
        );
      ''');
      rawDb.execute('''
        CREATE TABLE lesson_progress (
          id TEXT NOT NULL PRIMARY KEY,
          user_id TEXT NOT NULL REFERENCES users(id),
          lesson_id TEXT NOT NULL REFERENCES lessons(id),
          status TEXT NOT NULL DEFAULT 'not_started',
          quiz_score INTEGER NULL,
          kaiwa_done INTEGER NOT NULL DEFAULT 0,
          reading_done INTEGER NOT NULL DEFAULT 0,
          updated_at INTEGER NOT NULL DEFAULT (strftime('%s', 'now')),
          UNIQUE (user_id, lesson_id)
        );
      ''');
      rawDb.execute('''
        CREATE TABLE srs_cards (
          id TEXT NOT NULL PRIMARY KEY,
          user_id TEXT NOT NULL REFERENCES users(id),
          item_type TEXT NOT NULL,
          item_id TEXT NOT NULL,
          ease_factor REAL NOT NULL DEFAULT 2.5,
          interval_days INTEGER NOT NULL DEFAULT 0,
          repetitions INTEGER NOT NULL DEFAULT 0,
          next_review_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL DEFAULT (strftime('%s', 'now')),
          UNIQUE (user_id, item_type, item_id)
        );
      ''');
      rawDb.execute('''
        CREATE TABLE item_mastery (
          id TEXT NOT NULL PRIMARY KEY,
          user_id TEXT NOT NULL REFERENCES users(id),
          item_type TEXT NOT NULL,
          item_id TEXT NOT NULL,
          is_done INTEGER NOT NULL DEFAULT 0,
          is_favorite INTEGER NOT NULL DEFAULT 0,
          updated_at INTEGER NOT NULL DEFAULT (strftime('%s', 'now')),
          UNIQUE (user_id, item_type, item_id)
        );
      ''');
      rawDb.execute('''
        CREATE TABLE app_metadata (
          key TEXT NOT NULL PRIMARY KEY,
          value TEXT NOT NULL
        );
      ''');

      rawDb.execute('''
        INSERT INTO users (id, username, password_hash, salt, display_name)
        VALUES ('legacy-u1', 'olduser', 'hash', 'salt', 'Old User');
      ''');
      rawDb.execute('''
        INSERT INTO lessons (id, language, level, lesson_number, title)
        VALUES ('n5_01', 'ja', 'N5', 1, 'Bài 1');
      ''');
      rawDb.execute('''
        INSERT INTO lesson_progress (id, user_id, lesson_id, status, quiz_score)
        VALUES ('lp1', 'legacy-u1', 'n5_01', 'completed', 90);
      ''');
      rawDb.execute('''
        INSERT INTO srs_cards (id, user_id, item_type, item_id, next_review_at)
        VALUES ('srs1', 'legacy-u1', 'vocab', 'v1', 1800000000);
      ''');
      rawDb.execute('''
        INSERT INTO item_mastery (id, user_id, item_type, item_id, is_done, is_favorite)
        VALUES ('im1', 'legacy-u1', 'vocab', 'v1', 1, 1);
      ''');
    } finally {
      rawDb.close();
    }

    final migratedDb = AppDatabase(NativeDatabase(dbFile));
    try {
      // Legacy user-owned rows are wiped on v5 -> v6 clean cutover.
      expect(await migratedDb.select(migratedDb.users).get(), isEmpty);
      expect(await migratedDb.select(migratedDb.lessonProgress).get(), isEmpty);
      expect(await migratedDb.select(migratedDb.srsCards).get(), isEmpty);
      expect(await migratedDb.select(migratedDb.itemMastery).get(), isEmpty);

      // Curriculum table is preserved.
      final lessons = await migratedDb.select(migratedDb.lessons).get();
      expect(lessons.length, 1);
      expect(lessons.first.id, 'n5_01');

      // New v6 columns work with foreign keys enabled.
      await migratedDb.into(migratedDb.users).insert(
            UsersCompanion.insert(
              id: 'supa-u1',
              email: 'minh@example.com',
              displayName: 'Minh',
              needsOnboarding: const Value(false),
              themeMode: const Value('dark'),
              showReading: const Value(false),
              showMeaningVi: const Value(true),
              isDirty: const Value(false),
            ),
          );
      final insertedUser = await (migratedDb.select(migratedDb.users)
            ..where((u) => u.id.equals('supa-u1')))
          .getSingle();
      expect(insertedUser.email, 'minh@example.com');
      expect(insertedUser.themeMode, 'dark');
      expect(insertedUser.showReading, isFalse);
      expect(insertedUser.isDirty, isFalse);

      await migratedDb.into(migratedDb.lessonProgress).insert(
            LessonProgressCompanion.insert(
              id: 'lp-new',
              userId: 'supa-u1',
              lessonId: 'n5_01',
              isDirty: const Value(true),
              deletedAt: Value(DateTime.now().toUtc()),
            ),
          );
      final lp = await (migratedDb.select(migratedDb.lessonProgress)
            ..where((p) => p.id.equals('lp-new')))
          .getSingle();
      expect(lp.isDirty, isTrue);
      expect(lp.deletedAt, isNotNull);
    } finally {
      await migratedDb.close();
      await tempDir.delete(recursive: true);
    }
  });

  group('AuthScreen & AuthRepository error handling (REQ-02, REQ-02a)', () {
    late AppDatabase db;
    late FakeAuthGateway gateway;
    late AuthRepository authRepo;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory());
      gateway = FakeAuthGateway();
      authRepo = AuthRepository(db, SessionService(), gateway: gateway);
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets('shows inline Vietnamese error for invalid login and duplicate signup',
        (tester) async {
      User? authenticated;
      await tester.pumpWidget(
        MaterialApp(
          home: AuthScreen(
            authRepository: authRepo,
            onAuthenticated: (u) => authenticated = u,
            themeMode: ThemeMode.light,
            onToggleTheme: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Invalid login credentials
      await tester.enterText(
        find.widgetWithText(TextField, 'Email'),
        'missing@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Mật khẩu'),
        'wrongpass',
      );
      await tester.tap(find.text('Bắt đầu học ngay'));
      await tester.pumpAndSettle();

      expect(find.text('Email hoặc mật khẩu không đúng.'), findsOneWidget);
      expect(authenticated, isNull);

      // 2. Switch to Register & test short password (< 6 chars)
      await tester.tap(find.text('Đăng ký'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Email'),
        'minh@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Mật khẩu'),
        '12345',
      );
      await tester.tap(find.text('Tạo hồ sơ học tập'));
      await tester.pumpAndSettle();

      expect(find.text('Mật khẩu phải có ít nhất 6 ký tự.'), findsOneWidget);
      expect(authenticated, isNull);

      // 3. Valid signup succeeds
      await tester.enterText(
        find.widgetWithText(TextField, 'Mật khẩu'),
        'secret123',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Tên hiển thị'),
        'Minh',
      );
      await tester.ensureVisible(find.text('Tạo hồ sơ học tập'));
      await tester.tap(find.text('Tạo hồ sơ học tập'));
      await tester.pumpAndSettle();

      expect(authenticated, isNotNull);
      expect(authenticated!.email, 'minh@example.com');

      // 4. Duplicate email signup shows Vietnamese error
      authenticated = null;
      await tester.ensureVisible(find.text('Tạo hồ sơ học tập'));
      await tester.tap(find.text('Tạo hồ sơ học tập'));
      await tester.pumpAndSettle();

      expect(find.text('Email này đã được đăng ký.'), findsOneWidget);
      expect(authenticated, isNull);
    });

    testWidgets('shows inline Vietnamese network error when offline',
        (tester) async {
      gateway.failNetwork = true;
      await tester.pumpWidget(
        MaterialApp(
          home: AuthScreen(
            authRepository: authRepo,
            onAuthenticated: (_) {},
            themeMode: ThemeMode.light,
            onToggleTheme: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Email'),
        'offline@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Mật khẩu'),
        'secret123',
      );
      await tester.tap(find.text('Bắt đầu học ngay'));
      await tester.pumpAndSettle();

      expect(
        find.text('Không có kết nối mạng. Vui lòng kiểm tra Internet và thử lại.'),
        findsOneWidget,
      );
    });
  });

  group('Profile & display preferences sync and restore (REQ-04, OKR-3, INV-1)', () {
    test('syncProfilePreferences updates locally offline with isDirty=true and restores on fresh login',
        () async {
      SharedPreferences.setMockInitialValues({});
      final gateway = FakeAuthGateway();

      // Device A: register, complete onboarding, update preferences
      final dbA = AppDatabase(NativeDatabase.memory());
      final authA = AuthRepository(dbA, SessionService(), gateway: gateway);

      final userA = await authA.register(
        email: 'sync_user@example.com',
        password: 'password123',
        displayName: 'Sync User',
      );
      await authA.completeCourseOnboarding(userA.id, 'B2');

      // Offline preference update keeps isDirty = true without throwing (INV-1)
      gateway.failProfileUpsert = true;
      final offlineUpdated = await authA.syncProfilePreferences(
        userA.id,
        themeMode: 'dark',
        showReading: false,
        showMeaningVi: false,
      );
      expect(offlineUpdated.themeMode, 'dark');
      expect(offlineUpdated.showReading, isFalse);
      expect(offlineUpdated.showMeaningVi, isFalse);
      expect(offlineUpdated.isDirty, isTrue);

      // Reconnect and sync again
      gateway.failProfileUpsert = false;
      final onlineUpdated = await authA.syncProfilePreferences(
        userA.id,
        themeMode: 'dark',
        showReading: false,
        showMeaningVi: true,
      );
      expect(onlineUpdated.isDirty, isFalse);
      expect(gateway.profileFor(userA.id)?['target_level'], 'B2');
      expect(gateway.profileFor(userA.id)?['theme_mode'], 'dark');
      expect(gateway.profileFor(userA.id)?['show_reading'], isFalse);
      expect(gateway.profileFor(userA.id)?['show_meaning_vi'], isTrue);
      expect(gateway.profileFor(userA.id)?['needs_onboarding'], isFalse);
      await dbA.close();

      // Device B (clean local storage & fresh DB): log in and verify full restore
      SharedPreferences.setMockInitialValues({});
      final dbB = AppDatabase(NativeDatabase.memory());
      final authB = AuthRepository(dbB, SessionService(), gateway: gateway);

      final restored = await authB.login(
        email: 'sync_user@example.com',
        password: 'password123',
      );
      expect(restored.targetLevel, 'B2');
      expect(restored.needsOnboarding, isFalse);
      expect(restored.themeMode, 'dark');
      expect(restored.showReading, isFalse);
      expect(restored.showMeaningVi, isTrue);
      await dbB.close();
    });

    testWidgets('JpLearningApp restores DisplaySettings & ThemeMode from profile on login',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final gateway = FakeAuthGateway();

      final (seeded, appDb) = await tester.runAsync(() async {
        // Seed cloud account with custom preferences
        final seedDb = AppDatabase(NativeDatabase.memory());
        final seedAuth =
            AuthRepository(seedDb, SessionService(), gateway: gateway);
        final seededUser = await seedAuth.register(
          email: 'restore_ui@example.com',
          password: 'password123',
          displayName: 'Restore UI',
        );
        await seedAuth.completeCourseOnboarding(seededUser.id, 'N4');
        await seedAuth.syncProfilePreferences(
          seededUser.id,
          themeMode: 'dark',
          showReading: false,
          showMeaningVi: true,
        );
        await seedDb.close();

        // Fresh app instance with clean local DB and default DisplaySettings
        SharedPreferences.setMockInitialValues({});
        final db = AppDatabase(NativeDatabase.memory());
        await SeedLoader(db).seedFromJsonStrings({
          'seed_version:ja_n5':
              await File('assets/data/curriculum_ja_n5.json').readAsString(),
          'seed_version:ja_n4':
              await File('assets/data/curriculum_ja_n4.json').readAsString(),
        });
        return (seededUser, db);
      }) as (User, AppDatabase);
      addTearDown(() => appDb.close());

      final appAuth = AuthRepository(appDb, SessionService(), gateway: gateway);
      final displaySettings = DisplaySettingsController();
      await displaySettings.load();
      expect(displaySettings.showReading, isTrue);

      await tester.pumpWidget(
        JpLearningApp(
          initialUser: null,
          authRepository: appAuth,
          curriculumRepository: CurriculumRepository(appDb),
          studyRepository: StudyRepository(appDb),
          displaySettings: displaySettings,
          initialThemeMode: ThemeMode.light,
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Email'),
        'restore_ui@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Mật khẩu'),
        'password123',
      );
      await tester.tap(find.text('Bắt đầu học ngay'));
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(displaySettings.showReading, isFalse);
      expect(displaySettings.showMeaningVi, isTrue);

      final appWidget =
          tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(appWidget.themeMode, ThemeMode.dark);

      // Toggling display settings on HomeScreen syncs back to gateway profile
      await displaySettings.toggleReading();
      await tester.pumpAndSettle();
      expect(gateway.profileFor(seeded.id)?['show_reading'], isTrue);
    });
  });
}
