import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'package:jp_learning_tool/core/audio/japanese_tts_service.dart';
import 'package:jp_learning_tool/core/db/app_database.dart';
import 'package:jp_learning_tool/core/db/seed_loader.dart';
import 'package:jp_learning_tool/core/session/session_service.dart';
import 'package:jp_learning_tool/core/settings/display_settings.dart';
import 'package:jp_learning_tool/core/widgets/furigana_text.dart';
import 'package:jp_learning_tool/core/widgets/japanese_audio_button.dart';
import 'package:jp_learning_tool/features/curriculum/home_screen.dart';
import 'package:jp_learning_tool/features/curriculum/lesson_detail_screen.dart';
import 'package:jp_learning_tool/repositories/auth_repository.dart';
import 'package:jp_learning_tool/repositories/curriculum_repository.dart';
import 'package:jp_learning_tool/repositories/study_repository.dart';

import 'helpers/fake_auth_gateway.dart';

Widget _wrapWithApp(Widget child) {
  return DisplaySettingsScope(
    controller: DisplaySettingsController(),
    child: MaterialApp(
      theme: ThemeData.light(),
      home: child,
    ),
  );
}

void main() {
  late AppDatabase db;
  late AuthRepository authRepo;
  late CurriculumRepository curriculumRepo;
  late StudyRepository studyRepo;

  Future<Map<String, String>> loadAllSeedJsons() async {
    return {
      'seed_version:ja_n5':
          await File('assets/data/curriculum_ja_n5.json').readAsString(),
      'seed_version:ja_n4':
          await File('assets/data/curriculum_ja_n4.json').readAsString(),
      'seed_version:en_b1':
          await File('assets/data/curriculum_en_b1.json').readAsString(),
      'seed_version:en_b2':
          await File('assets/data/curriculum_en_b2.json').readAsString(),
    };
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    await SeedLoader(db).seedFromJsonStrings(await loadAllSeedJsons());

    authRepo = AuthRepository(
      db,
      SessionService(),
      gateway: FakeAuthGateway(),
    );
    curriculumRepo = CurriculumRepository(db);
    studyRepo = StudyRepository(db);
  });

  tearDown(() async {
    JapaneseTtsService.instance.languageSpeakerOverride = null;
    JapaneseTtsService.instance.speakerOverride = null;
    JapaneseTtsService.instance.genderSpeakerOverride = null;
    await db.close();
  });

  test(
      'REQ-01: DB v4 -> v5 migration preserves Japanese progress and seeds B1/B2 English lessons',
      () async {
    final tempDir = await Directory.systemTemp.createTemp('jp_mig_v4_v5_');
    final dbFile = File('${tempDir.path}/test_v4.sqlite');

    final rawDb = sqlite.sqlite3.open(dbFile.path);
    try {
      rawDb.execute('PRAGMA user_version = 4;');
      rawDb.execute('''
        CREATE TABLE users (
          id TEXT NOT NULL PRIMARY KEY,
          username TEXT NOT NULL UNIQUE,
          password_hash TEXT NOT NULL,
          salt TEXT NOT NULL,
          display_name TEXT NOT NULL,
          target_level TEXT NOT NULL DEFAULT 'N5',
          created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER))
        );
      ''');
      rawDb.execute('''
        CREATE TABLE lessons (
          id TEXT NOT NULL PRIMARY KEY,
          level TEXT NOT NULL,
          lesson_number INTEGER NOT NULL,
          title TEXT NOT NULL,
          description TEXT NOT NULL DEFAULT ''
        );
      ''');
      rawDb.execute('''
        CREATE TABLE vocab_items (
          id TEXT NOT NULL PRIMARY KEY,
          lesson_id TEXT NOT NULL REFERENCES lessons(id),
          word TEXT NOT NULL,
          reading TEXT NOT NULL,
          meaning TEXT NOT NULL,
          part_of_speech TEXT NOT NULL DEFAULT '',
          example_jp TEXT NOT NULL DEFAULT '',
          example_vi TEXT NOT NULL DEFAULT ''
        );
      ''');
      rawDb.execute('''
        CREATE TABLE grammar_points (
          id TEXT NOT NULL PRIMARY KEY,
          lesson_id TEXT NOT NULL REFERENCES lessons(id),
          pattern TEXT NOT NULL,
          explanation TEXT NOT NULL,
          example_jp TEXT NOT NULL DEFAULT '',
          example_vi TEXT NOT NULL DEFAULT ''
        );
      ''');
      rawDb.execute('''
        CREATE TABLE kanji_items (
          id TEXT NOT NULL PRIMARY KEY,
          lesson_id TEXT NOT NULL REFERENCES lessons(id),
          character TEXT NOT NULL,
          onyomi TEXT NOT NULL DEFAULT '',
          kunyomi TEXT NOT NULL DEFAULT '',
          meaning TEXT NOT NULL,
          strokes INTEGER NOT NULL DEFAULT 0
        );
      ''');
      rawDb.execute('''
        CREATE TABLE kaiwa_lines (
          id TEXT NOT NULL PRIMARY KEY,
          lesson_id TEXT NOT NULL REFERENCES lessons(id),
          line_order INTEGER NOT NULL,
          speaker_name TEXT NOT NULL,
          speaker_gender TEXT NOT NULL,
          text_jp TEXT NOT NULL,
          reading TEXT NOT NULL DEFAULT '',
          meaning_vi TEXT NOT NULL
        );
      ''');
      rawDb.execute('''
        CREATE TABLE lesson_progress (
          id TEXT NOT NULL PRIMARY KEY,
          user_id TEXT NOT NULL REFERENCES users(id),
          lesson_id TEXT NOT NULL REFERENCES lessons(id),
          status TEXT NOT NULL DEFAULT 'not_started',
          quiz_score INTEGER,
          kaiwa_done INTEGER NOT NULL DEFAULT 0,
          updated_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER)),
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
          updated_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER)),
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
        CREATE TABLE item_mastery (
          id TEXT NOT NULL PRIMARY KEY,
          user_id TEXT NOT NULL REFERENCES users(id),
          item_type TEXT NOT NULL,
          item_id TEXT NOT NULL,
          is_done INTEGER NOT NULL DEFAULT 0,
          is_favorite INTEGER NOT NULL DEFAULT 0,
          updated_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER)),
          UNIQUE (user_id, item_type, item_id)
        );
      ''');

      rawDb.execute(
        "INSERT INTO users (id, username, password_hash, salt, display_name) VALUES ('u1', 'minh', 'h', 's', 'Minh');",
      );
      rawDb.execute(
        "INSERT INTO lessons (id, level, lesson_number, title) VALUES ('n5_01', 'N5', 1, 'Bài 1');",
      );
      rawDb.execute(
        "INSERT INTO lesson_progress (id, user_id, lesson_id, status, kaiwa_done) VALUES ('p1', 'u1', 'n5_01', 'completed', 1);",
      );
      rawDb.execute(
        "INSERT INTO app_metadata (key, value) VALUES ('seed_version', '3');",
      );
    } finally {
      rawDb.close();
    }

    final migratedDb = AppDatabase(NativeDatabase(dbFile));
    try {
      await SeedLoader(migratedDb).seedFromJsonStrings(await loadAllSeedJsons());

      final n5Lesson = await (migratedDb.select(migratedDb.lessons)
            ..where((l) => l.id.equals('n5_01')))
          .getSingle();
      expect(n5Lesson.language, 'ja');

      // v6 clean cutover wipes legacy user-owned rows while preserving curriculum.
      expect(await migratedDb.select(migratedDb.lessonProgress).get(), isEmpty);

      final b1Lessons = await (migratedDb.select(migratedDb.lessons)
            ..where((l) => l.level.equals('B1')))
          .get();
      final b2Lessons = await (migratedDb.select(migratedDb.lessons)
            ..where((l) => l.level.equals('B2')))
          .get();
      expect(b1Lessons.length, 14);
      expect(b2Lessons.length, 14);
      expect(b1Lessons.every((l) => l.language == 'en'), isTrue);
      expect(b2Lessons.every((l) => l.language == 'en'), isTrue);

      final passages = await migratedDb.select(migratedDb.readingPassages).get();
      final questions =
          await migratedDb.select(migratedDb.readingQuestions).get();
      expect(passages.length, 28);
      expect(questions.length, 84);

      for (final entry in {
        'seed_version:ja_n5': '6',
        'seed_version:ja_n4': '6',
        'seed_version:en_b1': '5',
        'seed_version:en_b2': '5',
      }.entries) {
        final meta = await (migratedDb.select(migratedDb.appMetadata)
              ..where((m) => m.key.equals(entry.key)))
            .getSingle();
        expect(meta.value, entry.value);
      }
    } finally {
      await migratedDb.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    }
  });

  testWidgets(
      'REQ-02: CourseSwitcherSheet switches between Japanese and English B1/B2 and hides Kanji cards',
      (tester) async {
    final user = await authRepo.register(
      email: 'hoa_en@example.com',
      password: 'password123',
      displayName: 'Hoa',
      targetLevel: 'N5',
    );

    // Seed one due Kanji SRS card and one favourite Kanji to verify they hide on B1.
    await db.into(db.srsCards).insert(
          SrsCardsCompanion.insert(
            id: 'srs_k1',
            userId: user.id,
            itemType: 'kanji',
            itemId: 'n5_01_k01',
            nextReviewAt: DateTime.now().subtract(const Duration(hours: 1)),
          ),
        );
    await studyRepo.setItemFavorite(
      userId: user.id,
      itemType: 'kanji',
      itemId: 'n5_01_k01',
      isFavorite: true,
    );

    await tester.pumpWidget(
      _wrapWithApp(
        HomeScreen(
          user: user,
          authRepository: authRepo,
          curriculumRepository: curriculumRepo,
          studyRepository: studyRepo,
          onLoggedOut: () {},
          themeMode: ThemeMode.light,
          onToggleTheme: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Đang học: JLPT N5'), findsOneWidget);
    expect(find.text('JLPT N5'), findsNothing);
    expect(find.textContaining('Ôn viết Kanji'), findsOneWidget);
    expect(find.text('Kanji (1)'), findsOneWidget);

    await tester.tap(find.text('Đang học: JLPT N5'));
    await tester.pumpAndSettle();

    expect(find.text('Tiếng Nhật'), findsOneWidget);
    expect(find.text('Tiếng Anh'), findsOneWidget);
    expect(find.text('CEFR B1'), findsOneWidget);
    expect(find.text('CEFR B2'), findsOneWidget);

    await tester.tap(find.text('CEFR B1'));
    await tester.pumpAndSettle();

    expect(find.text('CEFR B1'), findsNothing);
    expect(find.text('Unit 1: Fun and Games'), findsOneWidget);
    expect(find.textContaining('Ôn viết Kanji'), findsNothing);
    expect(find.text('Kanji (1)'), findsNothing);
    expect(find.textContaining('Mục tiêu'), findsNothing);
    expect(find.text('Đang học: CEFR B1'), findsOneWidget);

    // Simulate closing and reopening the app with the persisted current user.
    final reloadedUser = await authRepo.getCurrentUser();
    expect(reloadedUser, isNotNull);
    expect(reloadedUser!.targetLevel, 'B1');

    await tester.pumpWidget(
      _wrapWithApp(
        HomeScreen(
          key: const ValueKey('reopened_home'),
          user: reloadedUser,
          authRepository: authRepo,
          curriculumRepository: curriculumRepo,
          studyRepository: studyRepo,
          onLoggedOut: () {},
          themeMode: ThemeMode.light,
          onToggleTheme: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CEFR B1'), findsNothing);
    expect(find.text('Đang học: CEFR B1'), findsOneWidget);
    expect(find.text('Unit 1: Fun and Games'), findsOneWidget);
  });

  testWidgets(
      'REQ-03: English LessonDetailScreen renders 4 English tabs without Furigana and uses en-US TTS',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final user = await authRepo.register(
      email: 'nam_en@example.com',
      password: 'password123',
      displayName: 'Nam',
      targetLevel: 'B1',
    );

    final spoken = <(String, String)>[];
    JapaneseTtsService.instance.languageSpeakerOverride =
        (text, lang) async => spoken.add((text, lang));

    await tester.pumpWidget(
      _wrapWithApp(
        LessonDetailScreen(
          userId: user.id,
          lessonId: 'b1_01',
          initialStatus: 'not_started',
          curriculumRepository: curriculumRepo,
          studyRepository: studyRepo,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Từ vựng (4)'), findsOneWidget);
    expect(find.text('Ngữ pháp (2)'), findsOneWidget);
    expect(find.text('Hội thoại (4)'), findsOneWidget);
    expect(find.text('Đọc'), findsOneWidget);
    expect(find.textContaining('Kanji'), findsNothing);
    expect(find.byType(FuriganaText), findsNothing);

    final audioButtons = find.byType(JapaneseAudioButton);
    expect(audioButtons, findsWidgets);
    expect(
      tester.widget<JapaneseAudioButton>(audioButtons.first).languageCode,
      'en-US',
    );
    await tester.tap(audioButtons.first);
    await tester.pump(const Duration(milliseconds: 400));
    expect(spoken, isNotEmpty);
    expect(spoken.first.$2, 'en-US');
  });

  testWidgets(
      'REQ-04: Reading quiz submits score, marks readingDone, and auto-completes English lesson',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final user = await authRepo.register(
      email: 'lan_en@example.com',
      password: 'password123',
      displayName: 'Lan',
      targetLevel: 'B1',
    );

    final detail = (await curriculumRepo.getLessonDetail('b1_01'))!;
    for (final v in detail.vocab) {
      await studyRepo.setItemMastery(
        userId: user.id,
        lessonId: 'b1_01',
        itemType: 'vocab',
        itemId: v.id,
        isDone: true,
      );
    }
    for (final g in detail.grammar) {
      await studyRepo.setItemMastery(
        userId: user.id,
        lessonId: 'b1_01',
        itemType: 'grammar',
        itemId: g.id,
        isDone: true,
      );
    }
    await studyRepo.setKaiwaDone(
      userId: user.id,
      lessonId: 'b1_01',
      isDone: true,
    );

    final beforeStatus = await studyRepo.getLessonSectionStatus(
      userId: user.id,
      lessonId: 'b1_01',
    );
    expect(beforeStatus.readingDone, isFalse);
    expect(beforeStatus.lessonStatus, 'in_progress');

    await tester.pumpWidget(
      _wrapWithApp(
        LessonDetailScreen(
          userId: user.id,
          lessonId: 'b1_01',
          initialStatus: 'in_progress',
          curriculumRepository: curriculumRepo,
          studyRepository: studyRepo,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Đọc'));
    await tester.pumpAndSettle();

    expect(find.text('Why Board Games Are Making a Comeback'), findsOneWidget);

    final listScrollable = find.byType(Scrollable).last;
    final submitFinder = find.widgetWithText(FilledButton, 'Nộp bài');

    // Answer all 3 questions (all correct: index 1, 2, 0).
    for (final optionText in [
      'Every Friday evening',
      'Teamwork, patience, and creative strategy',
      'Because they give a break from computer screens',
    ]) {
      final optionFinder = find.text(optionText);
      await tester.scrollUntilVisible(
        optionFinder,
        200,
        scrollable: listScrollable,
      );
      await tester.ensureVisible(optionFinder);
      await tester.pumpAndSettle();
      await tester.tap(optionFinder);
      await tester.pump();
    }

    await tester.scrollUntilVisible(
      submitFinder,
      200,
      scrollable: listScrollable,
    );
    await tester.ensureVisible(submitFinder);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(submitFinder).onPressed, isNotNull);

    await tester.tap(submitFinder);
    await tester.pumpAndSettle();

    expect(find.text('Kết quả: 100%'), findsOneWidget);

    final afterStatus = await studyRepo.getLessonSectionStatus(
      userId: user.id,
      lessonId: 'b1_01',
    );
    expect(afterStatus.readingDone, isTrue);
    expect(afterStatus.quizScore, 100);
    expect(afterStatus.lessonStatus, 'completed');

    // Retake resets selection and shows disabled Submit again.
    await tester.tap(find.text('Làm lại'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Nộp bài'))
          .onPressed,
      isNull,
    );
  });

  testWidgets(
      'INV-01: Japanese lesson keeps 4 Japanese tabs with Kanji and FuriganaText',
      (tester) async {
    final user = await authRepo.register(
      email: 'tuan_ja@example.com',
      password: 'password123',
      displayName: 'Tuan',
      targetLevel: 'N5',
    );

    await tester.pumpWidget(
      _wrapWithApp(
        LessonDetailScreen(
          userId: user.id,
          lessonId: 'n5_01',
          initialStatus: 'not_started',
          curriculumRepository: curriculumRepo,
          studyRepository: studyRepo,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final tabBar = find.byType(TabBar);
    expect(
      find.descendant(of: tabBar, matching: find.textContaining('Từ vựng')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tabBar, matching: find.textContaining('Ngữ pháp')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tabBar, matching: find.textContaining('Kanji')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tabBar, matching: find.textContaining('Kaiwa')),
      findsOneWidget,
    );
    expect(find.text('Đọc'), findsNothing);
    expect(find.byType(FuriganaText), findsWidgets);
  });

  test(
      'SeedLoader.seedFromAssetIfNeeded seeds 50 ja, 14 B1, and 14 B2 lessons with complete English sections',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final freshDb = AppDatabase(NativeDatabase.memory());
    addTearDown(() => freshDb.close());

    await SeedLoader(freshDb).seedFromAssetIfNeeded();

    final jaLessons = await (freshDb.select(freshDb.lessons)
          ..where((l) => l.language.equals('ja')))
        .get();
    final b1Lessons = await (freshDb.select(freshDb.lessons)
          ..where((l) => l.level.equals('B1')))
        .get();
    final b2Lessons = await (freshDb.select(freshDb.lessons)
          ..where((l) => l.level.equals('B2')))
        .get();

    expect(jaLessons.length, 50);
    expect(b1Lessons.map((l) => l.lessonNumber).toList()..sort(),
        List.generate(14, (i) => i + 1));
    expect(b2Lessons.map((l) => l.lessonNumber).toList()..sort(),
        List.generate(14, (i) => i + 1));

    final repo = CurriculumRepository(freshDb);
    for (final lesson in [...b1Lessons, ...b2Lessons]) {
      final detail = await repo.getLessonDetail(lesson.id);
      expect(detail, isNotNull, reason: 'Missing detail for ${lesson.id}');
      expect(detail!.vocab.length, greaterThanOrEqualTo(4));
      expect(detail.vocab.every((v) => v.reading.isEmpty), isTrue);
      expect(detail.grammar.length, greaterThanOrEqualTo(2));
      expect(detail.kaiwa.length, 4);
      expect(detail.readingPassage, isNotNull);
      expect(detail.readingQuestions.length, 3);
    }
  });

  test(
      'Upgrade from v4 single-file seed expands B1/B2 to 14 lessons each while preserving LessonProgress',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final upgradeDb = AppDatabase(NativeDatabase.memory());
    addTearDown(() => upgradeDb.close());

    final user = await AuthRepository(
      upgradeDb,
      SessionService(),
      gateway: FakeAuthGateway(),
    ).register(
      email: 'v4_user@example.com',
      password: 'password123',
      displayName: 'V4 User',
      targetLevel: 'B1',
    );
    await upgradeDb.into(upgradeDb.lessons).insert(
          LessonsCompanion.insert(
            id: 'b1_01',
            language: const Value('en'),
            level: 'B1',
            lessonNumber: 1,
            title: 'Unit 1: Fun and Games',
          ),
        );
    await upgradeDb.into(upgradeDb.lessonProgress).insert(
          LessonProgressCompanion.insert(
            id: 'prog_b1_01',
            userId: user.id,
            lessonId: 'b1_01',
            status: const Value('completed'),
            quizScore: const Value(100),
            kaiwaDone: const Value(true),
            readingDone: const Value(true),
          ),
        );
    await upgradeDb.into(upgradeDb.appMetadata).insert(
          AppMetadataCompanion.insert(key: 'seed_version', value: '4'),
        );

    await SeedLoader(upgradeDb).seedFromAssetIfNeeded();

    final b1Count = await (upgradeDb.select(upgradeDb.lessons)
          ..where((l) => l.level.equals('B1')))
        .get();
    final b2Count = await (upgradeDb.select(upgradeDb.lessons)
          ..where((l) => l.level.equals('B2')))
        .get();
    expect(b1Count.length, 14);
    expect(b2Count.length, 14);

    final preserved = await (upgradeDb.select(upgradeDb.lessonProgress)
          ..where((p) => p.id.equals('prog_b1_01')))
        .getSingle();
    expect(preserved.status, 'completed');
    expect(preserved.quizScore, 100);
    expect(preserved.readingDone, isTrue);
  });
}
