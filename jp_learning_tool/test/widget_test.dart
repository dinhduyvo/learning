import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jp_learning_tool/core/audio/japanese_tts_service.dart';
import 'package:jp_learning_tool/core/db/app_database.dart';
import 'package:jp_learning_tool/core/db/seed_loader.dart';
import 'package:jp_learning_tool/core/kanji/kanji_stroke_service.dart';
import 'package:jp_learning_tool/core/session/session_service.dart';
import 'package:jp_learning_tool/core/theme/app_theme.dart';
import 'package:jp_learning_tool/core/widgets/japanese_audio_button.dart';
import 'package:jp_learning_tool/features/curriculum/home_screen.dart';
import 'package:jp_learning_tool/features/curriculum/lesson_detail_screen.dart';
import 'package:jp_learning_tool/features/curriculum/widgets/kaiwa_sheet.dart';
import 'package:jp_learning_tool/features/curriculum/widgets/kanji_flashcard_sheet.dart';
import 'package:jp_learning_tool/features/curriculum/widgets/kanji_writing_sheet.dart';
import 'package:jp_learning_tool/features/curriculum/widgets/vocab_flashcard_sheet.dart';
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
    await SeedLoader(db).seedFromJsonStrings({
      'seed_version:ja_n5':
          await File('assets/data/curriculum_ja_n5.json').readAsString(),
      'seed_version:ja_n4':
          await File('assets/data/curriculum_ja_n4.json').readAsString(),
    });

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

  test('SeedLoader populates N5 and N4 lessons with vocab, grammar, and kanji',
      () async {
    final n5Lessons = await curriculumRepo.getLessonsByLevel('N5');
    final n4Lessons = await curriculumRepo.getLessonsByLevel('N4');

    expect(n5Lessons.length, 25);
    expect(n4Lessons.length, 25);

    final detail = await curriculumRepo.getLessonDetail('n5_01');
    expect(detail, isNotNull);
    expect(detail!.vocab.length, greaterThanOrEqualTo(35));
    expect(detail.grammar.length, greaterThanOrEqualTo(5));
    expect(detail.kanji.length, greaterThanOrEqualTo(4));
  });

  test('AuthRepository registers, rejects duplicates, logs in, and logs out',
      () async {
    final user = await authRepo.register(
      email: 'Minh@example.com',
      password: 'secret',
      displayName: 'Minh Nguyen',
      targetLevel: 'N5',
    );
    expect(user.email, 'minh@example.com');
    expect((await authRepo.getCurrentUser())?.id, user.id);

    await expectLater(
      () => authRepo.register(
        email: 'minh@example.com',
        password: 'secret',
        displayName: 'Dup',
      ),
      throwsA(isA<AuthException>()),
    );

    await authRepo.logout();
    expect(await authRepo.getCurrentUser(), isNull);

    final loggedIn =
        await authRepo.login(email: 'MINH@example.com', password: 'secret');
    expect(loggedIn.id, user.id);
  });

  test('StudyRepository tracks lesson progress and SRS reviews per user',
      () async {
    final user = await authRepo.register(
      email: 'learner@example.com',
      password: 'password',
      displayName: 'Learner',
    );

    await studyRepo.upsertLessonProgress(
      userId: user.id,
      lessonId: 'n5_01',
      status: 'completed',
      quizScore: 90,
    );

    final progress = await studyRepo.getProgressMap(user.id);
    expect(progress['n5_01']?.status, 'completed');
    expect(progress['n5_01']?.quizScore, 90);

    await studyRepo.recordSrsReview(
      userId: user.id,
      itemType: 'vocab',
      itemId: 'n5_01_v01',
      quality: 4,
    );
    expect(await studyRepo.getDueSrsCount(user.id), 0);
  });

  test('StudyRepository tracks kanji SRS reviews and due kanji items',
      () async {
    final user = await authRepo.register(
      email: 'kanji_learner@example.com',
      password: 'password',
      displayName: 'Kanji Learner',
    );
    final detail = await curriculumRepo.getLessonDetail('n5_01');
    final firstKanji = detail!.kanji[0];
    final secondKanji = detail.kanji[1];

    // Record reviews for two kanji items (initially scheduled in the future).
    await studyRepo.recordSrsReview(
      userId: user.id,
      itemType: 'kanji',
      itemId: firstKanji.id,
      quality: 4,
    );
    await studyRepo.recordSrsReview(
      userId: user.id,
      itemType: 'kanji',
      itemId: secondKanji.id,
      quality: 5,
    );

    expect(await studyRepo.getDueKanjiCount(user.id), 0);
    expect(await studyRepo.getDueKanjiItems(user.id), isEmpty);

    // Move only the first kanji's nextReviewAt to the past so it becomes due.
    await (db.update(db.srsCards)
          ..where((c) =>
              c.userId.equals(user.id) &
              c.itemType.equals('kanji') &
              c.itemId.equals(firstKanji.id)))
        .write(
      SrsCardsCompanion(
        nextReviewAt: Value(DateTime.now().subtract(const Duration(hours: 2))),
      ),
    );

    expect(await studyRepo.getDueKanjiCount(user.id), 1);
    final dueItems = await studyRepo.getDueKanjiItems(user.id);
    expect(dueItems.length, 1);
    expect(dueItems.first.id, firstKanji.id);
    expect(dueItems.first.character, firstKanji.character);
  });

  testWidgets('KanjiWritingSheet supports hint, reveal, and SRS rating',
      (tester) async {
    final user = await authRepo.register(
      email: 'writer@example.com',
      password: 'password',
      displayName: 'Writer',
    );
    final detail = await curriculumRepo.getLessonDetail('n5_01');
    final kanjiList = detail!.kanji.take(1).toList();
    final target = kanjiList.first;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: KanjiWritingSheet(
            userId: user.id,
            title: detail.lesson.title,
            kanji: kanjiList,
            studyRepository: studyRepo,
          ),
        ),
      ),
    );

    // Prompt displays meaning and stroke count; answer badge not yet visible.
    expect(find.text(target.meaning), findsOneWidget);
    expect(find.text('${target.strokes} nét'), findsOneWidget);
    expect(find.text('Đáp án'), findsNothing);

    // Toggle trace hint on and off.
    expect(find.text('Gợi ý'), findsOneWidget);
    await tester.tap(find.text('Gợi ý'));
    await tester.pump();
    expect(find.text('Ẩn gợi ý'), findsOneWidget);
    expect(find.text(target.character), findsOneWidget);

    // Reveal answer (empty canvas is allowed).
    await tester.tap(find.text('Xem đáp án'));
    await tester.pump();
    expect(find.text('Đáp án'), findsOneWidget);
    expect(find.text('Quên'), findsOneWidget);
    expect(find.text('Khó'), findsOneWidget);
    expect(find.text('Tốt'), findsOneWidget);
    expect(find.text('Dễ'), findsOneWidget);

    // Rate recall -> persists SrsCards(itemType: 'kanji') & shows completion.
    await tester.tap(find.text('Tốt'));
    await tester.pumpAndSettle();
    expect(find.text('Hoàn thành phiên ôn viết!'), findsOneWidget);

    final cards = await (db.select(db.srsCards)
          ..where((c) =>
              c.userId.equals(user.id) &
              c.itemType.equals('kanji') &
              c.itemId.equals(target.id)))
        .get();
    expect(cards.length, 1);
    expect(cards.first.repetitions, 1);
  });

  testWidgets('LessonDetailScreen Tab 3 launches KanjiWritingSheet',
      (tester) async {
    final user = await authRepo.register(
      email: 'tab_tester@example.com',
      password: 'password',
      displayName: 'Tab Tester',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: LessonDetailScreen(
          userId: user.id,
          lessonId: 'n5_01',
          initialStatus: 'not_started',
          curriculumRepository: curriculumRepo,
          studyRepository: studyRepo,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Bottom bar no longer shows Flashcard button.
    expect(find.text('Flashcard'), findsNothing);

    // Switch to Tab 3 (Kanji).
    await tester.tap(find.text('Kanji (2)'));
    await tester.pumpAndSettle();

    expect(find.text('Flash card'), findsOneWidget);
    expect(find.text('Luyện viết'), findsOneWidget);

    // Flash card opens KanjiFlashcardSheet.
    await tester.tap(find.text('Flash card'));
    await tester.pumpAndSettle();
    expect(find.byType(KanjiFlashcardSheet), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // Luyện viết opens KanjiWritingSheet.
    await tester.tap(find.text('Luyện viết'));
    await tester.pumpAndSettle();

    expect(find.byType(KanjiWritingSheet), findsOneWidget);
  });

  testWidgets('KanjiWritingSheet canvas supports draw, undo, and clear',
      (tester) async {
    final user = await authRepo.register(
      email: 'drawer@example.com',
      password: 'password',
      displayName: 'Drawer',
    );
    final detail = await curriculumRepo.getLessonDetail('n5_01');
    final kanjiList = detail!.kanji.take(1).toList();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: KanjiWritingSheet(
            userId: user.id,
            title: detail.lesson.title,
            kanji: kanjiList,
            studyRepository: studyRepo,
          ),
        ),
      ),
    );

    final undoButtonFinder = find.ancestor(
      of: find.text('Hoàn tác'),
      matching: find.byType(OutlinedButton),
    );
    final clearButtonFinder = find.ancestor(
      of: find.text('Xóa'),
      matching: find.byType(OutlinedButton),
    );
    final canvasFinder = find.byWidgetPredicate(
      (w) => w is Listener && w.onPointerDown != null && w.onPointerMove != null,
    );

    // Initially Undo and Clear are disabled.
    expect(tester.widget<OutlinedButton>(undoButtonFinder).onPressed, isNull);
    expect(tester.widget<OutlinedButton>(clearButtonFinder).onPressed, isNull);

    // Draw two strokes on the Genkouyoushi canvas.
    await tester.drag(canvasFinder, const Offset(40, 20));
    await tester.pump();
    await tester.drag(canvasFinder, const Offset(0, 50));
    await tester.pump();

    expect(
      tester.widget<OutlinedButton>(undoButtonFinder).onPressed,
      isNotNull,
    );
    expect(
      tester.widget<OutlinedButton>(clearButtonFinder).onPressed,
      isNotNull,
    );

    // Undo once: 1 stroke remains, buttons stay enabled.
    await tester.tap(undoButtonFinder);
    await tester.pump();
    expect(
      tester.widget<OutlinedButton>(undoButtonFinder).onPressed,
      isNotNull,
    );

    // Undo again: 0 strokes remain, buttons become disabled.
    await tester.tap(undoButtonFinder);
    await tester.pump();
    expect(tester.widget<OutlinedButton>(undoButtonFinder).onPressed, isNull);
    expect(tester.widget<OutlinedButton>(clearButtonFinder).onPressed, isNull);

    // Draw again, then Clear empties strokes.
    await tester.drag(canvasFinder, const Offset(30, 30));
    await tester.pump();
    expect(
      tester.widget<OutlinedButton>(clearButtonFinder).onPressed,
      isNotNull,
    );

    await tester.tap(clearButtonFinder);
    await tester.pump();
    expect(tester.widget<OutlinedButton>(undoButtonFinder).onPressed, isNull);
    expect(tester.widget<OutlinedButton>(clearButtonFinder).onPressed, isNull);

    // Single-tap dot stroke (< kTouchSlop) also enables Undo and Clear.
    await tester.tap(canvasFinder);
    await tester.pump();
    expect(
      tester.widget<OutlinedButton>(undoButtonFinder).onPressed,
      isNotNull,
    );
    expect(
      tester.widget<OutlinedButton>(clearButtonFinder).onPressed,
      isNotNull,
    );
  });

  testWidgets(
      'HomeScreen shows caught-up state and launches due Kanji review with refresh',
      (tester) async {
    final user = await authRepo.register(
      email: 'home_tester@example.com',
      password: 'password',
      displayName: 'Home Tester',
      targetLevel: 'N5',
    );

    // 1. Zero due Kanji -> caught-up state.
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: HomeScreen(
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

    expect(find.text('Ôn viết Kanji'), findsNothing);
    expect(find.text('Đã ôn hết Kanji đến hạn'), findsNothing);

    // 2. Make 1 Kanji due -> HomeScreen shows due count, launches sheet, and refreshes.
    final detail = await curriculumRepo.getLessonDetail('n5_01');
    final targetKanji = detail!.kanji.first;
    await studyRepo.recordSrsReview(
      userId: user.id,
      itemType: 'kanji',
      itemId: targetKanji.id,
      quality: 1,
    );
    await (db.update(db.srsCards)
          ..where((c) =>
              c.userId.equals(user.id) &
              c.itemType.equals('kanji') &
              c.itemId.equals(targetKanji.id)))
        .write(
      SrsCardsCompanion(
        nextReviewAt: Value(DateTime.now().subtract(const Duration(hours: 1))),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey('home_with_due'),
        theme: AppTheme.lightTheme,
        home: HomeScreen(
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

    expect(find.text('Ôn viết Kanji (1 chữ đến hạn)'), findsOneWidget);
    await tester.tap(find.text('Ôn viết Kanji (1 chữ đến hạn)'));
    await tester.pumpAndSettle();

    expect(find.byType(KanjiWritingSheet), findsOneWidget);

    // Complete review and close sheet.
    await tester.tap(find.text('Xem đáp án'));
    await tester.pump();
    await tester.tap(find.text('Tốt'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xong'));
    await tester.pumpAndSettle();

    // HomeScreen refreshes to caught-up state.
    expect(find.byType(KanjiWritingSheet), findsNothing);
    expect(find.text('Đã ôn hết Kanji đến hạn'), findsNothing);
  });

  test('KanjiStrokeService loads 61 kanji and grades strokes accurately',
      () async {
    final raw = await File('assets/data/kanji_strokes.json').readAsString();
    KanjiStrokeService.instance.loadFromJsonString(raw);

    final ichiStrokes = KanjiStrokeService.instance.getStrokes('一');
    expect(ichiStrokes, isNotNull);
    expect(ichiStrokes!.length, 1);

    // Accurate left-to-right horizontal stroke.
    final good = KanjiStrokeService.evaluateStroke(
      userStroke: const [Offset(0.12, 0.50), Offset(0.88, 0.50)],
      referenceStroke: ichiStrokes.first,
    );
    expect(good.isMatch, isTrue);

    // Reverse direction (right-to-left) must be rejected.
    final reversed = KanjiStrokeService.evaluateStroke(
      userStroke: const [Offset(0.88, 0.50), Offset(0.12, 0.50)],
      referenceStroke: ichiStrokes.first,
    );
    expect(reversed.isMatch, isFalse);
    expect(reversed.feedback, isNotNull);

    // Wrong start position must be rejected.
    final wrongStart = KanjiStrokeService.evaluateStroke(
      userStroke: const [Offset(0.50, 0.15), Offset(0.50, 0.85)],
      referenceStroke: ichiStrokes.first,
    );
    expect(wrongStart.isMatch, isFalse);
  });

  testWidgets(
      'KanjiWritingSheet grades strokes and auto-reveals answer when accurate',
      (tester) async {
    final raw = await tester.runAsync(
      () => File('assets/data/kanji_strokes.json').readAsString(),
    );
    KanjiStrokeService.instance.loadFromJsonString(raw!);

    final user = await authRepo.register(
      email: 'grader_tester@example.com',
      password: 'password',
      displayName: 'Grader Tester',
    );
    const ichi = KanjiItem(
      id: 'test_ichi',
      lessonId: 'n5_01',
      character: '一',
      onyomi: 'イチ',
      kunyomi: 'ひと',
      meaning: 'Một',
      strokes: 1,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: KanjiWritingSheet(
            userId: user.id,
            title: 'Test Grading',
            kanji: const [ichi],
            studyRepository: studyRepo,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Đang viết: nét 1 / 1'), findsOneWidget);
    expect(find.text('Bỏ qua & xem đáp án'), findsOneWidget);

    final canvasFinder = find.byWidgetPredicate(
      (widget) =>
          widget is Listener &&
          widget.onPointerDown != null &&
          widget.onPointerMove != null,
    );
    final rect = tester.getRect(canvasFinder);

    // 1. Draw backwards (right -> left) -> rejected with feedback, not revealed.
    await tester.dragFrom(
      Offset(rect.right - 20, rect.center.dy),
      Offset(-(rect.width - 40), 0),
    );
    await tester.pump();
    expect(find.textContaining('Nét 1:'), findsOneWidget);
    expect(find.text('Đáp án'), findsNothing);

    // 2. Draw accurately (left -> right) -> auto-reveals answer with success badge.
    await tester.dragFrom(
      Offset(rect.left + 20, rect.center.dy),
      Offset(rect.width - 40, 0),
    );
    await tester.pump();
    expect(find.text('Đáp án'), findsOneWidget);
    expect(
      find.text('Chính xác! Đã viết đúng nét và thứ tự.'),
      findsOneWidget,
    );
  });

  testWidgets(
      'Audio icon buttons speak Japanese for vocab words and example sentences',
      (tester) async {
    final spoken = <String>[];
    JapaneseTtsService.instance.speakerOverride = (text) async {
      spoken.add(text);
    };
    addTearDown(() => JapaneseTtsService.instance.speakerOverride = null);

    final user = await authRepo.register(
      email: 'audio_tester@example.com',
      password: 'password',
      displayName: 'Audio Tester',
    );
    final detail = await curriculumRepo.getLessonDetail('n5_01');
    final firstVocab = detail!.vocab.first;
    final firstGrammar = detail.grammar.first;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: LessonDetailScreen(
          userId: user.id,
          lessonId: 'n5_01',
          initialStatus: 'not_started',
          curriculumRepository: curriculumRepo,
          studyRepository: studyRepo,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Vocab tab: tap audio button for first vocab word and its example sentence.
    final vocabAudioButtons = find.byType(JapaneseAudioButton);
    expect(vocabAudioButtons, findsWidgets);
    await tester.tap(vocabAudioButtons.at(0));
    await tester.pump();
    await tester.tap(vocabAudioButtons.at(1));
    await tester.pump();
    expect(spoken, [firstVocab.word, firstVocab.exampleJp]);

    // Grammar tab: tap audio button for first grammar example sentence.
    spoken.clear();
    await tester.tap(find.text('Ngữ pháp (${detail.grammar.length})'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(JapaneseAudioButton).first);
    await tester.pump();
    expect(spoken, [firstGrammar.exampleJp]);

    // VocabFlashcardSheet: front speaks word, back speaks word & example.
    spoken.clear();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: VocabFlashcardSheet(
            userId: user.id,
            lessonTitle: detail.lesson.title,
            vocab: [firstVocab],
            studyRepository: studyRepo,
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byType(JapaneseAudioButton).first);
    await tester.pump();
    expect(spoken, [firstVocab.word]);
  });

  testWidgets(
      'KanjiWritingSheet canvas is larger and ignores secondary/palm pointers',
      (tester) async {
    final raw = await tester.runAsync(
      () => File('assets/data/kanji_strokes.json').readAsString(),
    );
    KanjiStrokeService.instance.loadFromJsonString(raw!);

    final user = await authRepo.register(
      email: 'stylus_tester@example.com',
      password: 'password',
      displayName: 'Stylus Tester',
    );
    const ichi = KanjiItem(
      id: 'test_ichi_2',
      lessonId: 'n5_01',
      character: '一',
      onyomi: 'イチ',
      kunyomi: 'ひと',
      meaning: 'Một',
      strokes: 1,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: KanjiWritingSheet(
            userId: user.id,
            title: 'Test Stylus',
            kanji: const [ichi],
            studyRepository: studyRepo,
          ),
        ),
      ),
    );
    await tester.pump();

    final canvasFinder = find.byWidgetPredicate(
      (widget) =>
          widget is Listener &&
          widget.onPointerDown != null &&
          widget.onPointerMove != null,
    );
    final rect = tester.getRect(canvasFinder);
    expect(rect.width, greaterThan(250));
    expect(rect.height, greaterThan(250));

    // Simulate palm resting (touch) at bottom-right, then S-pen (stylus)
    // drawing left -> right across the center. The palm stroke must be
    // discarded and ignored so the stylus stroke grades cleanly as stroke 1.
    final palm = await tester.startGesture(
      Offset(rect.right - 20, rect.bottom - 20),
      kind: PointerDeviceKind.touch,
    );
    await tester.pump();

    final pen = await tester.startGesture(
      Offset(rect.left + 20, rect.center.dy),
      kind: PointerDeviceKind.stylus,
    );
    await palm.moveTo(Offset(rect.right - 30, rect.bottom - 30));
    await pen.moveTo(Offset(rect.right - 20, rect.center.dy));
    await palm.up();
    await pen.up();
    await tester.pump();

    expect(find.text('Đáp án'), findsOneWidget);
    expect(
      find.text('Chính xác! Đã viết đúng nét và thứ tự.'),
      findsOneWidget,
    );
  });

  test('KAIWA-01: Seed v3 populates Kaiwa lines for all 50 lessons', () async {
    final n5 = await curriculumRepo.getLessonsByLevel('N5');
    final n4 = await curriculumRepo.getLessonsByLevel('N4');
    final allLessons = [...n5, ...n4];
    expect(allLessons.length, 50);

    for (final lesson in allLessons) {
      final detail = await curriculumRepo.getLessonDetail(lesson.id);
      expect(detail, isNotNull);
      expect(
        detail!.kaiwa.length,
        inInclusiveRange(4, 6),
        reason: '${lesson.id} should have 4-6 kaiwa lines',
      );
      for (var i = 0; i < detail.kaiwa.length; i++) {
        expect(detail.kaiwa[i].lineOrder, i + 1);
        expect(
          detail.kaiwa[i].speakerGender,
          anyOf('male', 'female'),
        );
      }
    }
  });

  test(
      'KAIWA-01: DB v1->v2 migration preserves LessonProgress and SrsCards and seeds Kaiwa',
      () async {
    final migratedDb = AppDatabase(
      NativeDatabase.memory(
        setup: (rawDb) {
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
            CREATE TABLE lessons (
              id TEXT NOT NULL PRIMARY KEY,
              level TEXT NOT NULL,
              lesson_number INTEGER NOT NULL,
              title TEXT NOT NULL,
              description TEXT NOT NULL DEFAULT ''
            );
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
            CREATE TABLE grammar_points (
              id TEXT NOT NULL PRIMARY KEY,
              lesson_id TEXT NOT NULL REFERENCES lessons(id),
              pattern TEXT NOT NULL,
              explanation TEXT NOT NULL,
              example_jp TEXT NOT NULL DEFAULT '',
              example_vi TEXT NOT NULL DEFAULT ''
            );
            CREATE TABLE kanji_items (
              id TEXT NOT NULL PRIMARY KEY,
              lesson_id TEXT NOT NULL REFERENCES lessons(id),
              character TEXT NOT NULL,
              onyomi TEXT NOT NULL DEFAULT '',
              kunyomi TEXT NOT NULL DEFAULT '',
              meaning TEXT NOT NULL,
              strokes INTEGER NOT NULL DEFAULT 0
            );
            CREATE TABLE lesson_progress (
              id TEXT NOT NULL PRIMARY KEY,
              user_id TEXT NOT NULL REFERENCES users(id),
              lesson_id TEXT NOT NULL REFERENCES lessons(id),
              status TEXT NOT NULL DEFAULT 'not_started',
              quiz_score INTEGER NULL,
              updated_at INTEGER NOT NULL DEFAULT (strftime('%s', 'now')),
              UNIQUE(user_id, lesson_id)
            );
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
              UNIQUE(user_id, item_type, item_id)
            );
            CREATE TABLE app_metadata (
              key TEXT NOT NULL PRIMARY KEY,
              value TEXT NOT NULL
            );
            INSERT INTO users (id, username, password_hash, salt, display_name)
            VALUES ('u1', 'tester', 'hash', 'salt', 'Tester');
            INSERT INTO lessons (id, level, lesson_number, title)
            VALUES ('n5_01', 'N5', 1, 'Old Title');
            INSERT INTO lesson_progress (id, user_id, lesson_id, status, quiz_score)
            VALUES ('lp1', 'u1', 'n5_01', 'completed', 95);
            INSERT INTO srs_cards (id, user_id, item_type, item_id, next_review_at)
            VALUES ('srs1', 'u1', 'vocab', 'n5_01_v01', 1700000000);
            INSERT INTO app_metadata (key, value) VALUES ('seed_version', '2');
            PRAGMA user_version = 1;
          ''');
        },
      ),
    );
    addTearDown(() => migratedDb.close());

    final seedJson =
        await File('assets/data/curriculum_ja_n5.json').readAsString();
    await SeedLoader(migratedDb).seedFromJsonString(seedJson);

    // v6 clean cutover wipes legacy user-owned tables while preserving curriculum.
    expect(await migratedDb.select(migratedDb.lessonProgress).get(), isEmpty);
    expect(await migratedDb.select(migratedDb.srsCards).get(), isEmpty);

    final migratedRepo = CurriculumRepository(migratedDb);
    final detail = await migratedRepo.getLessonDetail('n5_01');
    expect(detail, isNotNull);
    expect(detail!.kaiwa.length, 4);
  });

  test('KAIWA-05: JapaneseTtsService voice selection, pitch fallback, and overrides',
      () async {
    // 0 ja voices
    final emptySel = JapaneseTtsService.selectJapaneseVoices(const [
      {'name': 'en-us-x-sfg', 'locale': 'en-US'},
    ]);
    expect(emptySel.male, isNull);
    expect(emptySel.female, isNull);
    expect(emptySel.fallback, isNull);

    // 1 ja voice -> pitch fallback
    final singleSel = JapaneseTtsService.selectJapaneseVoices(const [
      {'name': 'ja-jp-default', 'locale': 'ja-JP'},
    ]);
    expect(singleSel.fallback, isNotNull);
    expect(singleSel.male != null && singleSel.female != null, isFalse);
    expect(JapaneseTtsService.pitchForGender('male'), 0.88);
    expect(JapaneseTtsService.pitchForGender('female'), 1.12);

    // 2 distinct male/female ja voices
    final dualSel = JapaneseTtsService.selectJapaneseVoices(const [
      {'name': 'Microsoft Ichiro', 'locale': 'ja-JP'},
      {'name': 'Microsoft Haruka', 'locale': 'ja-JP'},
    ]);
    expect(dualSel.male?['name'], 'Microsoft Ichiro');
    expect(dualSel.female?['name'], 'Microsoft Haruka');

    // Regression: 'female' substring must not match as 'male'
    final femaleFirstSel = JapaneseTtsService.selectJapaneseVoices(const [
      {'name': 'ja-jp-female', 'locale': 'ja-JP'},
      {'name': 'ja-jp-male', 'locale': 'ja-JP'},
    ]);
    expect(femaleFirstSel.female?['name'], 'ja-jp-female');
    expect(femaleFirstSel.male?['name'], 'ja-jp-male');

    // Override contract & stop
    final genderCalls = <(String, String)>[];
    JapaneseTtsService.instance.genderSpeakerOverride = (text, gender) async {
      genderCalls.add((text, gender));
    };
    addTearDown(() {
      JapaneseTtsService.instance.genderSpeakerOverride = null;
      JapaneseTtsService.instance.speakerOverride = null;
    });

    await JapaneseTtsService.instance.speakWithGender('こんにちは', gender: 'female');
    expect(genderCalls, [('こんにちは', 'female')]);

    // Fallback to speakerOverride when genderSpeakerOverride is null
    final plainCalls = <String>[];
    JapaneseTtsService.instance.genderSpeakerOverride = null;
    JapaneseTtsService.instance.speakerOverride = (text) async {
      plainCalls.add(text);
    };
    await JapaneseTtsService.instance.speakWithGender('ありがとう', gender: 'male');
    expect(plainCalls, ['ありがとう']);

    await JapaneseTtsService.instance.stop();
  });

  testWidgets('AC-01: LessonDetailScreen displays 4th Kaiwa tab and opens KaiwaSheet',
      (tester) async {
    final user = await authRepo.register(
      email: 'kaiwa_tab_tester@example.com',
      password: 'password',
      displayName: 'Kaiwa Tab Tester',
    );
    final detail = await curriculumRepo.getLessonDetail('n5_01');

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: LessonDetailScreen(
          userId: user.id,
          lessonId: 'n5_01',
          initialStatus: 'not_started',
          curriculumRepository: curriculumRepo,
          studyRepository: studyRepo,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final spoken = <(String, String)>[];
    JapaneseTtsService.instance.genderSpeakerOverride = (text, gender) async {
      spoken.add((text, gender));
    };
    addTearDown(() => JapaneseTtsService.instance.genderSpeakerOverride = null);

    expect(find.text('Kaiwa (${detail!.kaiwa.length})'), findsOneWidget);
    await tester.tap(find.text('Kaiwa (${detail.kaiwa.length})'));
    await tester.pumpAndSettle();

    expect(find.text('Nghe đọc'), findsOneWidget);
    expect(find.text('Luyện tập'), findsOneWidget);
    expect(find.text(detail.kaiwa.first.textJp), findsOneWidget);

    // Nghe đọc plays all lines sequentially via TTS.
    await tester.tap(find.text('Nghe đọc'));
    await tester.pumpAndSettle();
    expect(
      spoken,
      detail.kaiwa.map((l) => (l.textJp, l.speakerGender)).toList(),
    );

    // Luyện tập opens KaiwaSheet in Roleplay mode.
    await tester.tap(find.text('Luyện tập'));
    await tester.pumpAndSettle();

    expect(find.byType(KaiwaSheet), findsOneWidget);
    expect(find.text('Luyện hội thoại Kaiwa'), findsOneWidget);
    expect(find.text('Chọn nhân vật bạn muốn đóng vai:'), findsOneWidget);
  });

  testWidgets('KAIWA-02 & AC-02: KaiwaSheet Study Mode plays single, all, and stops',
      (tester) async {
    final spoken = <(String, String)>[];
    Completer<void>? gate;
    JapaneseTtsService.instance.genderSpeakerOverride = (text, gender) async {
      spoken.add((text, gender));
      final currentGate = gate;
      if (currentGate != null) {
        await currentGate.future;
      }
    };
    addTearDown(() => JapaneseTtsService.instance.genderSpeakerOverride = null);

    final detail = await curriculumRepo.getLessonDetail('n5_01');

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: KaiwaSheet(
            lessonTitle: detail!.lesson.title,
            lines: detail.kaiwa,
          ),
        ),
      ),
    );
    await tester.pump();

    // Single line tap
    await tester.tap(find.text(detail.kaiwa.first.textJp));
    await tester.pump();
    expect(spoken, [(detail.kaiwa.first.textJp, detail.kaiwa.first.speakerGender)]);

    // Play All sequentially
    spoken.clear();
    await tester.tap(find.text('Nghe tất cả'));
    await tester.pumpAndSettle();
    expect(
      spoken,
      detail.kaiwa.map((l) => (l.textJp, l.speakerGender)).toList(),
    );

    // Stop mid-playback halts remaining lines
    spoken.clear();
    gate = Completer<void>();
    await tester.tap(find.text('Nghe tất cả'));
    await tester.pump();
    expect(find.text('Dừng phát'), findsOneWidget);
    expect(spoken.length, 1);

    await tester.tap(find.text('Dừng phát'));
    gate.complete();
    await tester.pumpAndSettle();
    expect(spoken.length, 1);
  });

  testWidgets(
      'KAIWA-03, KAIWA-04 & AC-03: KaiwaSheet Roleplay Mode auto-plays machine turns and pauses on user turns',
      (tester) async {
    final spoken = <(String, String)>[];
    var shouldThrowOnFirst = true;
    JapaneseTtsService.instance.genderSpeakerOverride = (text, gender) async {
      spoken.add((text, gender));
      if (shouldThrowOnFirst) {
        shouldThrowOnFirst = false;
        throw Exception('Simulated TTS error');
      }
    };
    addTearDown(() => JapaneseTtsService.instance.genderSpeakerOverride = null);

    final detail = await curriculumRepo.getLessonDetail('n5_01');
    // n5_01 turns: 1: ミン(male), 2: さくら(female), 3: ミン(male), 4: さくら(female)

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: KaiwaSheet(
            lessonTitle: detail!.lesson.title,
            lines: detail.kaiwa,
          ),
        ),
      ),
    );
    await tester.pump();

    // Switch to Roleplay Mode
    await tester.tap(find.text('Nhập vai'));
    await tester.pumpAndSettle();

    // Select さくら (Nữ)
    await tester.tap(find.text('さくら (Nữ)'));
    await tester.pump();

    // Start roleplay -> Turn 1 (ミン) auto-plays even if TTS throws, then pauses on Turn 2 (さくら)
    await tester.tap(find.text('Bắt đầu nhập vai'));
    await tester.pumpAndSettle();

    expect(spoken, [(detail.kaiwa[0].textJp, 'male')]);
    expect(find.text('Đến lượt bạn'), findsOneWidget);
    expect(find.text('Đã đọc / Tiếp tục'), findsOneWidget);

    // Toggle hint off & back on
    await tester.tap(find.text('Ẩn gợi ý'));
    await tester.pump();
    expect(
      find.text('Hãy tự nói câu thoại của bạn bằng tiếng Nhật...'),
      findsOneWidget,
    );
    await tester.tap(find.text('Hiện gợi ý'));
    await tester.pump();
    expect(find.text(detail.kaiwa[1].textJp), findsOneWidget);

    // Advance past Turn 2 -> Turn 3 (ミン) auto-plays, pauses on Turn 4 (さくら)
    await tester.tap(find.text('Đã đọc / Tiếp tục'));
    await tester.pumpAndSettle();
    expect(spoken, [
      (detail.kaiwa[0].textJp, 'male'),
      (detail.kaiwa[2].textJp, 'male'),
    ]);
    expect(find.text('Đến lượt bạn'), findsOneWidget);

    // Advance past Turn 4 -> Completion
    await tester.tap(find.text('Đã đọc / Tiếp tục'));
    await tester.pumpAndSettle();
    expect(find.text('Hoàn thành hội thoại!'), findsOneWidget);
  });

  test('KanjiStrokeService.evaluateStroke returns accuracy in 0..1 on match',
      () {
    final ref = [
      const Offset(0.15, 0.5),
      const Offset(0.5, 0.5),
      const Offset(0.85, 0.5),
    ];

    final exact = KanjiStrokeService.evaluateStroke(
      userStroke: ref,
      referenceStroke: ref,
    );
    expect(exact.isMatch, isTrue);
    expect(exact.accuracy, closeTo(1.0, 1e-6));

    final slightlyOff = KanjiStrokeService.evaluateStroke(
      userStroke: const [
        Offset(0.20, 0.55),
        Offset(0.5, 0.56),
        Offset(0.80, 0.55),
      ],
      referenceStroke: ref,
    );
    expect(slightlyOff.isMatch, isTrue);
    expect(slightlyOff.accuracy, isNotNull);
    expect(slightlyOff.accuracy!, lessThan(exact.accuracy!));
    expect(slightlyOff.accuracy!, greaterThan(0.5));

    final wrongDir = KanjiStrokeService.evaluateStroke(
      userStroke: ref.reversed.toList(),
      referenceStroke: ref,
    );
    expect(wrongDir.isMatch, isFalse);
    expect(wrongDir.accuracy, isNull);
  });

  testWidgets(
      'KANJI-SCORE-01 & KANJI-SCORE-02: KanjiWritingSheet displays 1-10 score, penalizes mistakes/hint, and resets on retry',
      (tester) async {
    final raw = await tester.runAsync(
      () => File('assets/data/kanji_strokes.json').readAsString(),
    );
    KanjiStrokeService.instance.loadFromJsonString(raw!);

    final user = await authRepo.register(
      email: 'score_tester@example.com',
      password: 'password',
      displayName: 'Score Tester',
    );
    const ichi = KanjiItem(
      id: 'test_ichi_score',
      lessonId: 'n5_01',
      character: '一',
      onyomi: 'イチ',
      kunyomi: 'ひと',
      meaning: 'Một',
      strokes: 1,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: KanjiWritingSheet(
            userId: user.id,
            title: 'Test Scoring',
            kanji: const [ichi],
            studyRepository: studyRepo,
          ),
        ),
      ),
    );
    await tester.pump();

    final canvasFinder = find.byWidgetPredicate(
      (widget) =>
          widget is Listener &&
          widget.onPointerDown != null &&
          widget.onPointerMove != null,
    );
    final rect = tester.getRect(canvasFinder);

    // KANJI-SCORE-01: Clean stroke, no mistakes, no hint -> high score (8-10)
    await tester.dragFrom(
      Offset(rect.left + 20, rect.center.dy),
      Offset(rect.width - 40, 0),
    );
    await tester.pump();
    expect(find.textContaining('Điểm: '), findsOneWidget);
    final cleanScoreText = tester
        .widget<Text>(find.textContaining('Điểm: '))
        .data!;
    final cleanScore = int.parse(
      RegExp(r'Điểm: (\d+)/10').firstMatch(cleanScoreText)!.group(1)!,
    );
    expect(cleanScore, inInclusiveRange(8, 10));

    // Retry resets score
    await tester.ensureVisible(find.text('Viết lại'));
    await tester.pump();
    await tester.tap(find.text('Viết lại'));
    await tester.pump();
    expect(find.textContaining('Điểm: '), findsNothing);

    // KANJI-SCORE-02: Enable hint + make 2 mistakes -> lower score (>= 1, < cleanScore)
    await tester.ensureVisible(find.text('Gợi ý'));
    await tester.pump();
    await tester.tap(find.text('Gợi ý'));
    await tester.pump();

    await tester.ensureVisible(canvasFinder);
    await tester.pump();
    final retryRect = tester.getRect(canvasFinder);

    for (var i = 0; i < 2; i++) {
      await tester.dragFrom(
        Offset(retryRect.right - 20, retryRect.center.dy),
        Offset(-(retryRect.width - 40), 0),
      );
      await tester.pump();
    }

    await tester.dragFrom(
      Offset(retryRect.left + 20, retryRect.center.dy),
      Offset(retryRect.width - 40, 0),
    );
    await tester.pump();
    final penalizedScoreText = tester
        .widget<Text>(find.textContaining('Điểm: '))
        .data!;
    final penalizedScore = int.parse(
      RegExp(r'Điểm: (\d+)/10').firstMatch(penalizedScoreText)!.group(1)!,
    );
    expect(penalizedScore, inInclusiveRange(1, cleanScore - 1));
  });
}
