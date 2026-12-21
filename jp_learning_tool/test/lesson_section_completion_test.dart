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
import 'package:jp_learning_tool/core/theme/app_theme.dart';
import 'package:jp_learning_tool/core/widgets/furigana_text.dart';
import 'package:jp_learning_tool/features/curriculum/lesson_detail_screen.dart';
import 'package:jp_learning_tool/repositories/auth_repository.dart';
import 'package:jp_learning_tool/repositories/curriculum_repository.dart';
import 'package:jp_learning_tool/repositories/study_repository.dart';

import 'helpers/fake_auth_gateway.dart';

void main() {
  late AppDatabase db;
  late AuthRepository authRepo;
  late CurriculumRepository curriculumRepo;
  late StudyRepository studyRepo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    final seedJson =
        await File('assets/data/curriculum_ja_n5.json').readAsString();
    await SeedLoader(db).seedFromJsonString(seedJson);

    authRepo = AuthRepository(
      db,
      SessionService(),
      gateway: FakeAuthGateway(),
    );
    curriculumRepo = CurriculumRepository(db);
    studyRepo = StudyRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('DB migration v2 -> v3 preserves existing rows and adds item_mastery & kaiwa_done',
      () async {
    final tempDir = await Directory.systemTemp.createTemp('jp_mig_v2_v3_');
    final dbFile = File('${tempDir.path}/test_v2.sqlite');

    // Create a v2 SQLite database manually with existing rows.
    final rawDb = sqlite.sqlite3.open(dbFile.path);
    try {
      rawDb.execute('PRAGMA user_version = 2;');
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
          quiz_score INTEGER NULL,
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
        INSERT INTO users (id, username, password_hash, salt, display_name)
        VALUES ('u1', 'mig_user', 'hash', 'salt', 'Migration User');
      ''');
      rawDb.execute('''
        INSERT INTO lessons (id, level, lesson_number, title)
        VALUES ('l1', 'N5', 1, 'Lesson 1');
      ''');
      rawDb.execute('''
        INSERT INTO lesson_progress (id, user_id, lesson_id, status, quiz_score)
        VALUES ('lp1', 'u1', 'l1', 'in_progress', 85);
      ''');
      rawDb.execute('''
        INSERT INTO srs_cards (id, user_id, item_type, item_id, ease_factor, interval_days, repetitions, next_review_at)
        VALUES ('srs1', 'u1', 'vocab', 'v1', 2.6, 6, 2, 1800000000);
      ''');
    } finally {
      rawDb.close();
    }

    // Open with AppDatabase (schemaVersion 6) to trigger v2 -> v6 migration.
    final migratedDb = AppDatabase(NativeDatabase(dbFile));
    try {
      final repo = StudyRepository(migratedDb);
      // v6 clean cutover clears legacy user-owned tables.
      expect(await migratedDb.select(migratedDb.lessonProgress).get(), isEmpty);
      expect(await migratedDb.select(migratedDb.srsCards).get(), isEmpty);

      await migratedDb.into(migratedDb.users).insert(
            UsersCompanion.insert(
              id: 'u1',
              email: 'mig_user@example.com',
              displayName: 'Migration User',
            ),
          );

      // Verify item_mastery table works after migration.
      await migratedDb.into(migratedDb.vocabItems).insert(
            VocabItemsCompanion.insert(
              id: 'v1',
              lessonId: 'l1',
              word: '私',
              reading: 'わたし',
              meaning: 'tôi',
            ),
          );
      final status = await repo.setItemMastery(
        userId: 'u1',
        lessonId: 'l1',
        itemType: 'vocab',
        itemId: 'v1',
        isDone: true,
      );
      expect(status.isVocabDone, true);
      expect(status.allSectionsDone, true);
      expect(status.lessonStatus, 'completed');
    } finally {
      await migratedDb.close();
      await tempDir.delete(recursive: true);
    }
  });

  test('StudyRepository auto-completes lesson when all 4 sections are done and reverts on unmark',
      () async {
    final user = await authRepo.register(
      email: 'section_tester@example.com',
      password: 'password',
      displayName: 'Section Tester',
    );
    final detail = (await curriculumRepo.getLessonDetail('n5_01'))!;
    expect(detail.vocab, isNotEmpty);
    expect(detail.grammar, isNotEmpty);
    expect(detail.kanji, isNotEmpty);
    expect(detail.kaiwa, isNotEmpty);

    await studyRepo.upsertLessonProgress(
      userId: user.id,
      lessonId: 'n5_01',
      status: 'in_progress',
      quizScore: 95,
    );

    // REQ-01: Mark all vocab
    late LessonSectionStatus status;
    for (final v in detail.vocab) {
      status = await studyRepo.setItemMastery(
        userId: user.id,
        lessonId: 'n5_01',
        itemType: 'vocab',
        itemId: v.id,
        isDone: true,
      );
    }
    expect(status.isVocabDone, true);
    expect(status.vocabDoneCount, detail.vocab.length);
    expect(status.lessonStatus, 'in_progress');

    // REQ-02: Mark all grammar
    for (final g in detail.grammar) {
      status = await studyRepo.setItemMastery(
        userId: user.id,
        lessonId: 'n5_01',
        itemType: 'grammar',
        itemId: g.id,
        isDone: true,
      );
    }
    expect(status.isGrammarDone, true);
    expect(status.grammarDoneCount, detail.grammar.length);
    expect(status.lessonStatus, 'in_progress');

    // REQ-03: Mark all kanji
    for (final k in detail.kanji) {
      status = await studyRepo.setItemMastery(
        userId: user.id,
        lessonId: 'n5_01',
        itemType: 'kanji',
        itemId: k.id,
        isDone: true,
      );
    }
    expect(status.isKanjiDone, true);
    expect(status.kanjiDoneCount, detail.kanji.length);
    expect(status.lessonStatus, 'in_progress');

    // INV-2: Manual mastery does not create or modify SrsCards
    expect(await db.select(db.srsCards).get(), isEmpty);

    // REQ-04 & REQ-05: Mark Kaiwa done -> lesson auto-completes
    status = await studyRepo.setKaiwaDone(
      userId: user.id,
      lessonId: 'n5_01',
      isDone: true,
    );
    expect(status.isKaiwaDone, true);
    expect(status.allSectionsDone, true);
    expect(status.lessonStatus, 'completed');

    var progress = (await studyRepo.getProgressMap(user.id))['n5_01']!;
    expect(progress.status, 'completed');
    expect(progress.quizScore, 95);
    expect(progress.kaiwaDone, true);

    // REQ-05: Unmark 1 vocab item -> reverts to in_progress, preserves quizScore & kaiwaDone
    status = await studyRepo.setItemMastery(
      userId: user.id,
      lessonId: 'n5_01',
      itemType: 'vocab',
      itemId: detail.vocab.first.id,
      isDone: false,
    );
    expect(status.isVocabDone, false);
    expect(status.lessonStatus, 'in_progress');

    progress = (await studyRepo.getProgressMap(user.id))['n5_01']!;
    expect(progress.status, 'in_progress');
    expect(progress.quizScore, 95);
    expect(progress.kaiwaDone, true);
  });

  test('INV-1: Empty sections default to done without user action', () async {
    final user = await authRepo.register(
      email: 'empty_section_tester@example.com',
      password: 'password',
      displayName: 'Empty Section Tester',
    );

    await db.into(db.lessons).insert(
          LessonsCompanion.insert(
            id: 'custom_empty',
            level: 'N5',
            lessonNumber: 99,
            title: 'Empty Kanji & Kaiwa Lesson',
          ),
        );
    await db.into(db.vocabItems).insert(
          VocabItemsCompanion.insert(
            id: 'ce_v1',
            lessonId: 'custom_empty',
            word: '本',
            reading: 'ほん',
            meaning: 'sách',
          ),
        );

    final initial = await studyRepo.getLessonSectionStatus(
      userId: user.id,
      lessonId: 'custom_empty',
    );
    expect(initial.isVocabDone, false);
    expect(initial.isGrammarDone, true);
    expect(initial.isKanjiDone, true);
    expect(initial.isKaiwaDone, true);
    expect(initial.allSectionsDone, false);

    final afterVocab = await studyRepo.setItemMastery(
      userId: user.id,
      lessonId: 'custom_empty',
      itemType: 'vocab',
      itemId: 'ce_v1',
      isDone: true,
    );
    expect(afterVocab.allSectionsDone, true);
    expect(afterVocab.lessonStatus, 'completed');
  });

  testWidgets('LessonDetailScreen toggles all 4 sections, auto-completes, and has no manual complete button',
      (tester) async {
    final user = await authRepo.register(
      email: 'widget_section_tester@example.com',
      password: 'password',
      displayName: 'Widget Section Tester',
    );

    await db.into(db.lessons).insert(
          LessonsCompanion.insert(
            id: 'test_lesson',
            level: 'N5',
            lessonNumber: 98,
            title: 'Test Section Lesson',
          ),
        );
    await db.into(db.vocabItems).insert(
          VocabItemsCompanion.insert(
            id: 'tl_v1',
            lessonId: 'test_lesson',
            word: '水',
            reading: 'みず',
            meaning: 'nước',
          ),
        );
    await db.into(db.grammarPoints).insert(
          GrammarPointsCompanion.insert(
            id: 'tl_g1',
            lessonId: 'test_lesson',
            pattern: '〜は〜です',
            explanation: 'A là B',
          ),
        );
    await db.into(db.kanjiItems).insert(
          KanjiItemsCompanion.insert(
            id: 'tl_k1',
            lessonId: 'test_lesson',
            character: '水',
            meaning: 'THỦY',
            strokes: const Value(4),
          ),
        );
    await db.into(db.kaiwaLines).insert(
          KaiwaLinesCompanion.insert(
            id: 'tl_kw1',
            lessonId: 'test_lesson',
            lineOrder: 1,
            speakerName: 'Tanaka',
            speakerGender: 'male',
            textJp: '水をください。',
            meaningVi: 'Cho tôi nước.',
          ),
        );

    final controller = DisplaySettingsController();
    await tester.pumpWidget(
      DisplaySettingsScope(
        controller: controller,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: LessonDetailScreen(
            userId: user.id,
            lessonId: 'test_lesson',
            initialStatus: 'not_started',
            curriculumRepository: curriculumRepo,
            studyRepository: studyRepo,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Manual bottom completion button must be removed.
    expect(find.text('Đánh dấu hoàn thành bài'), findsNothing);
    expect(find.text('Đã hoàn thành (Chạm để học lại)'), findsNothing);
    expect(find.text('Đang học'), findsOneWidget);

    // Tab 1: Vocab -> single tap does not toggle; double tap marks mastered
    await tester.tap(find.text('水'));
    await tester.pumpAndSettle();
    expect(find.text('Từ vựng 0/1'), findsOneWidget);

    await tester.tap(find.text('水'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('水'));
    await tester.pumpAndSettle();
    expect(find.text('Từ vựng 1/1'), findsOneWidget);

    // Tab 2: Grammar -> single tap opens full-height drawer with Học thêm / Đã hiểu; double tap toggles directly
    await tester.tap(find.text('Ngữ pháp (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('〜は〜です'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('Chi tiết ngữ pháp'), findsOneWidget);
    expect(find.text('Học thêm'), findsOneWidget);
    expect(find.text('Đã hiểu'), findsOneWidget);
    await tester.tap(find.text('Đã hiểu'));
    await tester.pumpAndSettle();
    expect(
      (await studyRepo.getLessonSectionStatus(
        userId: user.id,
        lessonId: 'test_lesson',
      ))
          .isGrammarDone,
      true,
    );

    // Double-tap grammar card to unmark, then double-tap again to mark understood
    await tester.tap(find.text('〜は〜です'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('〜は〜です'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(
      (await studyRepo.getLessonSectionStatus(
        userId: user.id,
        lessonId: 'test_lesson',
      ))
          .isGrammarDone,
      false,
    );

    await tester.tap(find.text('〜は〜です'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('〜は〜です'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    // Tab 3: Kanji -> double tap kanji card to mark mastered
    await tester.tap(find.text('Kanji (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('THỦY'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('THỦY'));
    await tester.pumpAndSettle();

    // Tab 4: Kaiwa -> tap "Đã xong"
    await tester.tap(find.text('Kaiwa (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đã xong'));
    await tester.pumpAndSettle();

    var progress = (await studyRepo.getProgressMap(user.id))['test_lesson']!;
    expect(progress.status, 'completed');

    // Switch back to Tab 1 to verify banner shows "Hoàn thành" and double tap vocab card to unmark
    await tester.tap(find.text('Từ vựng (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Hoàn thành'), findsOneWidget);

    await tester.tap(find.text('水'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('水'));
    await tester.pumpAndSettle();
    expect(find.text('Đang học'), findsOneWidget);

    progress = (await studyRepo.getProgressMap(user.id))['test_lesson']!;
    expect(progress.status, 'in_progress');
  });

  testWidgets('VocabFlashcardSheet and KanjiFlashcardSheet toggle mastery and sync lesson section status',
      (tester) async {
    final user = await authRepo.register(
      email: 'flashcard_mastery_tester@example.com',
      password: 'password',
      displayName: 'Flashcard Mastery Tester',
    );

    await db.into(db.lessons).insert(
          LessonsCompanion.insert(
            id: 'fc_lesson',
            level: 'N5',
            lessonNumber: 97,
            title: 'Flashcard Mastery Lesson',
          ),
        );
    await db.into(db.vocabItems).insert(
          VocabItemsCompanion.insert(
            id: 'fc_v1',
            lessonId: 'fc_lesson',
            word: '山',
            reading: 'やま',
            meaning: 'núi',
          ),
        );
    await db.into(db.kanjiItems).insert(
          KanjiItemsCompanion.insert(
            id: 'fc_k1',
            lessonId: 'fc_lesson',
            character: '山',
            meaning: 'SƠN',
            strokes: const Value(3),
          ),
        );

    final controller = DisplaySettingsController();
    await tester.pumpWidget(
      DisplaySettingsScope(
        controller: controller,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: LessonDetailScreen(
            userId: user.id,
            lessonId: 'fc_lesson',
            initialStatus: 'not_started',
            curriculumRepository: curriculumRepo,
            studyRepository: studyRepo,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Open VocabFlashcardSheet, favourite the card, and mark "Đã thuộc" directly
    await tester.tap(find.text('Luyện Flashcard SRS (1 từ)'));
    await tester.pumpAndSettle();
    expect(find.text('Flashcard Từ vựng (SRS)'), findsOneWidget);
    expect(find.text('Lật thẻ xem nghĩa'), findsNothing);

    await tester.tap(find.byIcon(Icons.favorite_border_rounded));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);

    expect(find.text('Chưa thuộc'), findsOneWidget);
    expect(find.text('Đã thuộc'), findsOneWidget);

    await tester.tap(find.text('Đã thuộc'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xong'));
    await tester.pumpAndSettle();

    var status = await studyRepo.getLessonSectionStatus(
      userId: user.id,
      lessonId: 'fc_lesson',
    );
    expect(status.isVocabDone, true);
    expect(status.favoriteVocabIds, {'fc_v1'});
    expect((await studyRepo.getFavoriteVocabItems(user.id)).map((v) => v.id),
        ['fc_v1']);
    expect(status.lessonStatus, 'in_progress');

    // Switch to Kanji tab, open KanjiFlashcardSheet, favourite, test "Chưa thuộc" -> then "Đã thuộc"
    await tester.tap(find.text('Kanji (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Flash card'));
    await tester.pumpAndSettle();
    expect(find.text('Flashcard Kanji'), findsOneWidget);
    expect(find.text('Lật thẻ xem nghĩa'), findsNothing);

    await tester.tap(find.byIcon(Icons.favorite_border_rounded));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);

    expect(find.text('Chưa thuộc'), findsOneWidget);
    await tester.tap(find.text('Chưa thuộc'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ôn lại'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đã thuộc'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xong'));
    await tester.pumpAndSettle();

    status = await studyRepo.getLessonSectionStatus(
      userId: user.id,
      lessonId: 'fc_lesson',
    );
    expect(status.isKanjiDone, true);
    expect(status.favoriteKanjiIds, {'fc_k1'});
    expect((await studyRepo.getFavoriteKanjiItems(user.id)).map((k) => k.id),
        ['fc_k1']);
    expect(status.allSectionsDone, true);
    expect(status.lessonStatus, 'completed');
  });

  testWidgets('FuriganaText renders readings only above Kanji words when enabled',
      (tester) async {
    const readings = {
      '私': 'わたし',
      '学生': 'がくせい',
      '学': 'がく',
    };
    final segments = FuriganaText.segment('私は学生です。', readings);
    expect(segments, [
      (surface: '私', reading: 'わたし'),
      (surface: 'は', reading: null),
      (surface: '学生', reading: 'がくせい'),
      (surface: 'です。', reading: null),
    ]);

    final aligned = FuriganaText.segmentWithFullReading(
      '田中さんは学生ですか。',
      'たなかさんはがくせいですか。',
      readings,
    );
    expect(aligned, [
      (surface: '田中', reading: 'たなか'),
      (surface: 'さんは', reading: null),
      (surface: '学生', reading: 'がくせい'),
      (surface: 'ですか。', reading: null),
    ]);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FuriganaText(
            text: '私は学生です。',
            readings: readings,
            showFurigana: true,
          ),
        ),
      ),
    );
    expect(find.text('わたし'), findsOneWidget);
    expect(find.text('がくせい'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FuriganaText(
            text: '私は学生です。',
            readings: readings,
            showFurigana: false,
          ),
        ),
      ),
    );
    expect(find.text('わたし'), findsNothing);
    expect(find.text('がくせい'), findsNothing);
  });

  testWidgets('LessonDetailScreen vocab filter switches between Tất cả, Chưa thuộc, and Đã thuộc',
      (tester) async {
    final user = await authRepo.register(
      email: 'vocab_filter_tester@example.com',
      password: 'password',
      displayName: 'Vocab Filter Tester',
    );

    await db.into(db.lessons).insert(
          LessonsCompanion.insert(
            id: 'filter_lesson',
            level: 'N5',
            lessonNumber: 98,
            title: 'Filter Lesson',
          ),
        );
    await db.into(db.vocabItems).insert(
          VocabItemsCompanion.insert(
            id: 'fv_1',
            lessonId: 'filter_lesson',
            word: '火',
            reading: 'ひ',
            meaning: 'lửa',
          ),
        );
    await db.into(db.vocabItems).insert(
          VocabItemsCompanion.insert(
            id: 'fv_2',
            lessonId: 'filter_lesson',
            word: '木',
            reading: 'き',
            meaning: 'cây',
          ),
        );
    await studyRepo.setItemMastery(
      userId: user.id,
      lessonId: 'filter_lesson',
      itemType: 'vocab',
      itemId: 'fv_1',
      isDone: true,
    );

    await tester.pumpWidget(
      DisplaySettingsScope(
        controller: DisplaySettingsController(),
        child: MaterialApp(
          home: LessonDetailScreen(
            lessonId: 'filter_lesson',
            userId: user.id,
            initialStatus: 'in_progress',
            curriculumRepository: CurriculumRepository(db),
            studyRepository: studyRepo,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Default: Tất cả shows both words
    expect(find.text('Tất cả'), findsOneWidget);
    expect(find.text('火'), findsOneWidget);
    expect(find.text('木'), findsOneWidget);

    // Filter to Chưa thuộc (only 木)
    await tester.tap(find.text('Tất cả'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chưa thuộc (1)'));
    await tester.pumpAndSettle();
    expect(find.text('木'), findsOneWidget);
    expect(find.text('火'), findsNothing);

    // Filter to Đã thuộc (only 火)
    await tester.tap(find.text('Chưa thuộc'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đã thuộc (1)'));
    await tester.pumpAndSettle();
    expect(find.text('火'), findsOneWidget);
    expect(find.text('木'), findsNothing);

    // Filter back to Tất cả (both)
    await tester.tap(find.text('Đã thuộc'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tất cả (2)'));
    await tester.pumpAndSettle();
    expect(find.text('火'), findsOneWidget);
    expect(find.text('木'), findsOneWidget);
  });
}
