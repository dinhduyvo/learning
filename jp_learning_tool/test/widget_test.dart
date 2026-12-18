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
import 'package:jp_learning_tool/features/curriculum/widgets/kanji_writing_sheet.dart';
import 'package:jp_learning_tool/features/curriculum/widgets/vocab_flashcard_sheet.dart';
import 'package:jp_learning_tool/repositories/auth_repository.dart';
import 'package:jp_learning_tool/repositories/curriculum_repository.dart';
import 'package:jp_learning_tool/repositories/study_repository.dart';

void main() {
  late AppDatabase db;
  late AuthRepository authRepo;
  late CurriculumRepository curriculumRepo;
  late StudyRepository studyRepo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    final seedJson =
        await File('assets/data/curriculum_seed.json').readAsString();
    await SeedLoader(db).seedFromJsonString(seedJson);

    authRepo = AuthRepository(db, SessionService());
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
    expect(detail!.vocab.length, 4);
    expect(detail.grammar.length, 2);
    expect(detail.kanji.length, 2);
  });

  test('AuthRepository registers, rejects duplicates, logs in, and logs out',
      () async {
    final user = await authRepo.register(
      username: 'Minh',
      password: 'secret',
      displayName: 'Minh Nguyen',
      targetLevel: 'N5',
    );
    expect(user.username, 'minh');
    expect((await authRepo.getCurrentUser())?.id, user.id);

    await expectLater(
      () => authRepo.register(
        username: 'minh',
        password: 'secret',
        displayName: 'Dup',
      ),
      throwsA(isA<AuthException>()),
    );

    await authRepo.logout();
    expect(await authRepo.getCurrentUser(), isNull);

    final loggedIn = await authRepo.login(username: 'MINH', password: 'secret');
    expect(loggedIn.id, user.id);
  });

  test('StudyRepository tracks lesson progress and SRS reviews per user',
      () async {
    final user = await authRepo.register(
      username: 'learner',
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
      username: 'kanji_learner',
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
      username: 'writer',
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
      username: 'tab_tester',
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

    // Switch to Tab 3 (Kanji).
    await tester.tap(find.text('Kanji (2)'));
    await tester.pumpAndSettle();

    expect(find.text('Luyện viết Kanji SRS (2 chữ)'), findsOneWidget);
    await tester.tap(find.text('Luyện viết Kanji SRS (2 chữ)'));
    await tester.pumpAndSettle();

    expect(find.byType(KanjiWritingSheet), findsOneWidget);
  });

  testWidgets('KanjiWritingSheet canvas supports draw, undo, and clear',
      (tester) async {
    final user = await authRepo.register(
      username: 'drawer',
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
      username: 'home_tester',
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

    expect(find.text('Ôn viết Kanji'), findsOneWidget);
    expect(find.text('Đã ôn hết Kanji đến hạn'), findsOneWidget);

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
    expect(find.text('Đã ôn hết Kanji đến hạn'), findsOneWidget);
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
      username: 'grader_tester',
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
      username: 'audio_tester',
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
      username: 'stylus_tester',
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
}
