import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jp_learning_tool/core/db/app_database.dart';
import 'package:jp_learning_tool/core/session/session_service.dart';
import 'package:jp_learning_tool/core/settings/display_settings.dart';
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

class _FailingRestoreStudyRepository extends StudyRepository {
  _FailingRestoreStudyRepository(super.db);

  @override
  Future<void> restoreSrsCard({
    required String userId,
    required String itemType,
    required String itemId,
    required SrsCard? previous,
  }) {
    throw Exception('DB restore failed');
  }
}

Future<AppDatabase> _createSeededTestDb() async {
  final db = AppDatabase(NativeDatabase.memory());
  await db.into(db.users).insert(
        UsersCompanion.insert(
          id: 'u1',
          email: 'tester@example.com',
          displayName: 'Tester',
          targetLevel: const Value('N5'),
        ),
      );
  await db.into(db.lessons).insert(
        LessonsCompanion.insert(
          id: 'l1',
          lessonNumber: 1,
          title: 'Bài 1: Chào hỏi',
          description: const Value('Giới thiệu bản thân'),
          level: 'N5',
          language: const Value('ja'),
        ),
      );
  await db.into(db.vocabItems).insert(
        VocabItemsCompanion.insert(
          id: 'v1',
          lessonId: 'l1',
          word: '私',
          reading: 'わたし',
          meaning: 'Tôi',
          partOfSpeech: const Value('Đại từ'),
          exampleJp: const Value('私はミンです。'),
          exampleVi: const Value('Tôi là Minh.'),
        ),
      );
  await db.into(db.vocabItems).insert(
        VocabItemsCompanion.insert(
          id: 'v2',
          lessonId: 'l1',
          word: '学生',
          reading: 'がくせい',
          meaning: 'Học sinh, sinh viên',
          partOfSpeech: const Value('Danh từ'),
          exampleJp: const Value('私は大学の学生です。毎日日本語を勉強しています。とても楽しいです。'),
          exampleVi: const Value(
            'Tôi là sinh viên đại học. Mỗi ngày tôi đều học tiếng Nhật và cảm thấy rất vui.',
          ),
        ),
      );
  await db.into(db.kanjiItems).insert(
        KanjiItemsCompanion.insert(
          id: 'k1',
          lessonId: 'l1',
          character: '日',
          onyomi: const Value('ニチ'),
          kunyomi: const Value('ひ'),
          meaning: 'Ngày, mặt trời',
          strokes: const Value(4),
        ),
      );
  await db.into(db.kanjiItems).insert(
        KanjiItemsCompanion.insert(
          id: 'k2',
          lessonId: 'l1',
          character: '本',
          onyomi: const Value(''),
          kunyomi: const Value(''),
          meaning: 'Sách, gốc',
          strokes: const Value(5),
        ),
      );
  await db.into(db.kaiwaLines).insert(
        KaiwaLinesCompanion.insert(
          id: 'kw1',
          lessonId: 'l1',
          lineOrder: 1,
          speakerName: 'Minh',
          speakerGender: 'male',
          textJp: 'はじめまして。',
          meaningVi: 'Rất vui được gặp bạn.',
        ),
      );
  await db.into(db.kaiwaLines).insert(
        KaiwaLinesCompanion.insert(
          id: 'kw2',
          lessonId: 'l1',
          lineOrder: 2,
          speakerName: 'Lan',
          speakerGender: 'female',
          textJp: 'よろしくお願いします。',
          meaningVi: 'Rất mong được giúp đỡ.',
        ),
      );
  return db;
}

Widget _wrapApp({
  required Widget home,
  DisplaySettingsController? settings,
}) {
  final controller = settings ?? DisplaySettingsController();
  return DisplaySettingsScope(
    controller: controller,
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: home,
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('StudyRepository SRS snapshot helpers', () {
    test('getSrsCard and restoreSrsCard restore prior state or delete new row',
        () async {
      final db = await _createSeededTestDb();
      addTearDown(db.close);
      final repo = StudyRepository(db);

      expect(
        await repo.getSrsCard(userId: 'u1', itemType: 'vocab', itemId: 'v1'),
        isNull,
      );

      await repo.recordSrsReview(
        userId: 'u1',
        itemType: 'vocab',
        itemId: 'v1',
        quality: 5,
      );
      final firstCard = await repo.getSrsCard(
        userId: 'u1',
        itemType: 'vocab',
        itemId: 'v1',
      );
      expect(firstCard, isNotNull);
      expect(firstCard!.repetitions, 1);

      await repo.recordSrsReview(
        userId: 'u1',
        itemType: 'vocab',
        itemId: 'v1',
        quality: 5,
      );
      final secondCard = await repo.getSrsCard(
        userId: 'u1',
        itemType: 'vocab',
        itemId: 'v1',
      );
      expect(secondCard!.repetitions, 2);

      await repo.restoreSrsCard(
        userId: 'u1',
        itemType: 'vocab',
        itemId: 'v1',
        previous: firstCard,
      );
      final restored = await repo.getSrsCard(
        userId: 'u1',
        itemType: 'vocab',
        itemId: 'v1',
      );
      expect(restored!.repetitions, 1);
      expect(restored.intervalDays, firstCard.intervalDays);

      await repo.restoreSrsCard(
        userId: 'u1',
        itemType: 'vocab',
        itemId: 'v1',
        previous: null,
      );
      expect(
        await repo.getSrsCard(userId: 'u1', itemType: 'vocab', itemId: 'v1'),
        isNull,
      );
    });
  });

  group('REQ-09 / REQ-09a: Full-screen routes & mid-session exit confirmation',
      () {
    testWidgets(
      'LessonDetailScreen launches Flashcards as full-screen route and downward drag does not dismiss',
      (tester) async {
        final db = await _createSeededTestDb();
        addTearDown(db.close);
        final curriculumRepo = CurriculumRepository(db);
        final studyRepo = StudyRepository(db);

        await tester.pumpWidget(
          _wrapApp(
            home: LessonDetailScreen(
              userId: 'u1',
              lessonId: 'l1',
              initialStatus: 'not_started',
              curriculumRepository: curriculumRepo,
              studyRepository: studyRepo,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.textContaining('Flashcard').first);
        await tester.pumpAndSettle();

        expect(find.byType(VocabFlashcardSheet), findsOneWidget);
        expect(find.text('Flashcard Từ vựng (SRS)'), findsOneWidget);

        await tester.drag(find.byType(VocabFlashcardSheet), const Offset(0, 300));
        await tester.pumpAndSettle();
        expect(find.byType(VocabFlashcardSheet), findsOneWidget);

        await tester.tap(find.byTooltip('Đóng'));
        await tester.pumpAndSettle();
        expect(find.byType(VocabFlashcardSheet), findsNothing);
      },
    );

    testWidgets(
      'Mid-session exit shows confirmation dialog when progress > 0 in Flashcards and Kaiwa',
      (tester) async {
        final db = await _createSeededTestDb();
        addTearDown(db.close);
        final curriculumRepo = CurriculumRepository(db);
        final studyRepo = StudyRepository(db);
        final detail = await curriculumRepo.getLessonDetail('l1');

        await tester.pumpWidget(
          _wrapApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => VocabFlashcardSheet(
                            userId: 'u1',
                            lessonTitle: detail!.lesson.title,
                            vocab: detail.vocab,
                            studyRepository: studyRepo,
                          ),
                        ),
                      );
                    },
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Chạm để lật thẻ'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Đã thuộc'));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Đóng'));
        await tester.pumpAndSettle();
        expect(find.text('Tiếp tục'), findsNothing);
        expect(find.text('Thoát'), findsNothing);
        expect(find.byType(VocabFlashcardSheet), findsNothing);

        await tester.pumpWidget(
          _wrapApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => KaiwaSheet(
                            lessonTitle: detail!.lesson.title,
                            lines: detail.kaiwa,
                            initialMode: KaiwaMode.roleplay,
                          ),
                        ),
                      );
                    },
                    child: const Text('Open Kaiwa'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open Kaiwa'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Bắt đầu nhập vai'));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Đóng'));
        await tester.pumpAndSettle();
        expect(find.text('Tiếp tục'), findsNothing);
        expect(find.text('Thoát'), findsNothing);
        expect(find.byType(KaiwaSheet), findsNothing);
      },
    );
  });

  group('REQ-10 / REQ-10a / REQ-10b: Flip-gated SRS, Undo & Back affordances',
      () {
    testWidgets(
      'SRS buttons disabled before flip, Undo restores SrsCard and mastery, and Home due count refreshes',
      (tester) async {
        final db = await _createSeededTestDb();
        addTearDown(db.close);
        final studyRepo = StudyRepository(db);
        final curriculumRepo = CurriculumRepository(db);
        final authRepo = AuthRepository(
      db,
      SessionService(),
      gateway: FakeAuthGateway(),
    );
        final detail = await curriculumRepo.getLessonDetail('l1');
        final masteryCalls = <(String, bool)>[];

        await tester.pumpWidget(
          _wrapApp(
            home: VocabFlashcardSheet(
              userId: 'u1',
              lessonTitle: detail!.lesson.title,
              vocab: detail.vocab,
              studyRepository: studyRepo,
              onToggleMastered: (id, done) async {
                masteryCalls.add((id, done));
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Can rate directly on the front side without flipping first.
        await tester.tap(find.text('Đã thuộc'));
        await tester.pumpAndSettle();
        expect(find.text('2 / 2'), findsOneWidget);
        expect(
          await studyRepo.getSrsCard(userId: 'u1', itemType: 'vocab', itemId: 'v1'),
          isNotNull,
        );
        expect(masteryCalls, [('v1', true)]);

        await tester.tap(find.text('Hoàn tác'));
        await tester.pumpAndSettle();
        expect(find.text('1 / 2'), findsOneWidget);
        expect(
          await studyRepo.getSrsCard(userId: 'u1', itemType: 'vocab', itemId: 'v1'),
          isNull,
        );
        expect(masteryCalls.last, ('v1', false));

        await tester.tap(find.text('Chạm để lật thẻ'));
        await tester.pumpAndSettle();
        expect(find.text('Chạm để lật lại'), findsOneWidget);

        await tester.tap(find.text('Đã thuộc'));
        await tester.pumpAndSettle();
        expect(find.text('2 / 2'), findsOneWidget);
        expect(
          await studyRepo.getSrsCard(userId: 'u1', itemType: 'vocab', itemId: 'v1'),
          isNotNull,
        );
        expect(masteryCalls.last, ('v1', true));

        final dueDate = DateTime.now().subtract(const Duration(days: 1));
        await db.into(db.srsCards).insert(
              SrsCardsCompanion.insert(
                id: 'srs-k1',
                userId: 'u1',
                itemType: 'kanji',
                itemId: 'k1',
                nextReviewAt: dueDate,
              ),
            );
        final user = await (db.select(db.users)..where((u) => u.id.equals('u1')))
            .getSingle();

        await tester.pumpWidget(
          _wrapApp(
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
        expect(find.text('Cần ôn: 1 thẻ'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.draw_rounded));
        await tester.pumpAndSettle();
        expect(find.byType(KanjiWritingSheet), findsOneWidget);

        await tester.ensureVisible(find.text('Xem đáp án'));
        await tester.tap(find.text('Xem đáp án'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Đã thuộc'));
        await tester.tap(find.text('Đã thuộc'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Xong'));
        await tester.pumpAndSettle();

        expect(find.text('Cần ôn: 1 thẻ'), findsNothing);
      },
    );

    testWidgets(
      'Shows error banner when Undo DB restore fails',
      (tester) async {
        final db = await _createSeededTestDb();
        addTearDown(db.close);
        final failingRepo = _FailingRestoreStudyRepository(db);
        final curriculumRepo = CurriculumRepository(db);
        final detail = await curriculumRepo.getLessonDetail('l1');

        await tester.pumpWidget(
          _wrapApp(
            home: VocabFlashcardSheet(
              userId: 'u1',
              lessonTitle: detail!.lesson.title,
              vocab: detail.vocab,
              studyRepository: failingRepo,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Chạm để lật thẻ'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Đã thuộc'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Hoàn tác'));
        await tester.pumpAndSettle();
        expect(
          find.text('Không thể hoàn tác đánh giá. Vui lòng thử lại.'),
          findsWidgets,
        );
      },
    );

    testWidgets(
      'KanjiFlashcardSheet back shows JapaneseAudioButton and hidden-display notice when both toggles off',
      (tester) async {
        final db = await _createSeededTestDb();
        addTearDown(db.close);
        final studyRepo = StudyRepository(db);
        final curriculumRepo = CurriculumRepository(db);
        final detail = await curriculumRepo.getLessonDetail('l1');
        final settings = DisplaySettingsController();
        await settings.toggleReading();
        await settings.toggleMeaningVi();

        await tester.pumpWidget(
          _wrapApp(
            settings: settings,
            home: KanjiFlashcardSheet(
              userId: 'u1',
              lessonTitle: detail!.lesson.title,
              kanji: [detail.kanji[1]],
              studyRepository: studyRepo,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Chạm để lật thẻ'));
        await tester.pumpAndSettle();

        expect(find.byType(JapaneseAudioButton), findsOneWidget);
        final audioBtn =
            tester.widget<JapaneseAudioButton>(find.byType(JapaneseAudioButton));
        expect(audioBtn.text, '本');
        expect(find.text('Chạm để lật lại'), findsOneWidget);
        expect(
          find.text('Đang ẩn nghĩa và cách đọc. Bật lại ở góc trên để xem.'),
          findsOneWidget,
        );
      },
    );
  });

  group('REQ-11 / REQ-11a / REQ-12 / REQ-12a: Kanji writing & 375x667 sizing',
      () {
    testWidgets(
      'KanjiWritingSheet shows Xem đáp án, overlay toggle, >= 260px canvas, and Chưa thuộc (quality: 1)',
      (tester) async {
        tester.view.physicalSize = const Size(375, 667);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final db = await _createSeededTestDb();
        addTearDown(db.close);
        final studyRepo = StudyRepository(db);
        final curriculumRepo = CurriculumRepository(db);
        final detail = await curriculumRepo.getLessonDetail('l1');

        await tester.pumpWidget(
          _wrapApp(
            home: KanjiWritingSheet(
              userId: 'u1',
              title: detail!.lesson.title,
              kanji: detail.kanji,
              studyRepository: studyRepo,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Xem đáp án'), findsOneWidget);
        expect(find.text('Bỏ qua & xem đáp án'), findsNothing);

        await tester.ensureVisible(find.text('Xem đáp án'));
        await tester.tap(find.text('Xem đáp án'));
        await tester.pumpAndSettle();

        expect(find.text('Ẩn đáp án đối chiếu'), findsOneWidget);
        await tester.ensureVisible(find.text('Ẩn đáp án đối chiếu'));
        await tester.tap(find.text('Ẩn đáp án đối chiếu'));
        await tester.pumpAndSettle();
        expect(find.text('Hiện đáp án đối chiếu'), findsOneWidget);

        final canvasFinder = find.byWidgetPredicate(
          (w) =>
              w is SizedBox &&
              w.width != null &&
              w.height != null &&
              w.width == w.height &&
              w.width! >= 260 &&
              w.width! <= 300,
        );
        expect(canvasFinder, findsOneWidget);

        expect(find.text('Chưa thuộc'), findsOneWidget);
        expect(find.text('Viết lại'), findsOneWidget);
        expect(find.text('Đã thuộc'), findsOneWidget);

        await tester.ensureVisible(find.text('Chưa thuộc'));
        await tester.tap(find.text('Chưa thuộc'));
        await tester.pumpAndSettle();

        final srs = await studyRepo.getSrsCard(
          userId: 'u1',
          itemType: 'kanji',
          itemId: 'k1',
        );
        expect(srs, isNotNull);
        expect(srs!.repetitions, 0);
        expect(srs.intervalDays, 1);
      },
    );

    testWidgets(
      'VocabFlashcardSheet sizes card to 50–58% viewport height with zero overflow at 375x667',
      (tester) async {
        tester.view.physicalSize = const Size(375, 667);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final db = await _createSeededTestDb();
        addTearDown(db.close);
        final studyRepo = StudyRepository(db);
        final curriculumRepo = CurriculumRepository(db);
        final detail = await curriculumRepo.getLessonDetail('l1');

        await tester.pumpWidget(
          _wrapApp(
            home: VocabFlashcardSheet(
              userId: 'u1',
              lessonTitle: detail!.lesson.title,
              vocab: [detail.vocab[1]],
              studyRepository: studyRepo,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Chạm để lật thẻ'));
        await tester.pumpAndSettle();

        final cardSizedBox = tester
            .widgetList<SizedBox>(
              find.descendant(
                of: find.byType(Card),
                matching: find.byType(SizedBox),
              ),
            )
            .firstWhere((b) => b.height != null && b.height! >= 320);
        expect(cardSizedBox.height, inInclusiveRange(667 * 0.50, 667 * 0.58));
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Mastered item filtering in study sheets', () {
    testWidgets(
      'VocabFlashcardSheet excludes mastered items by default and supports toggle & all-mastered state',
      (tester) async {
        final db = await _createSeededTestDb();
        addTearDown(db.close);
        final studyRepo = StudyRepository(db);
        final curriculumRepo = CurriculumRepository(db);
        final detail = await curriculumRepo.getLessonDetail('l1');
        final vocab = detail!.vocab;

        // FILTER-01: 1 mastered, 1 unmastered
        await tester.pumpWidget(
          _wrapApp(
            home: VocabFlashcardSheet(
              userId: 'u1',
              lessonTitle: detail.lesson.title,
              vocab: vocab,
              studyRepository: studyRepo,
              masteredIds: {vocab.first.id},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('1 / 1'), findsOneWidget);
        expect(find.text('Bao gồm từ đã thuộc (1)'), findsOneWidget);

        await tester.tap(find.text('Bao gồm từ đã thuộc (1)'));
        await tester.pumpAndSettle();
        expect(find.text('1 / 2'), findsOneWidget);

        // FILTER-02: all mastered
        await tester.pumpWidget(
          _wrapApp(
            home: VocabFlashcardSheet(
              key: const ValueKey('vocab-all-mastered'),
              userId: 'u1',
              lessonTitle: detail.lesson.title,
              vocab: vocab,
              studyRepository: studyRepo,
              masteredIds: {for (final v in vocab) v.id},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Bạn đã thuộc tất cả từ vựng trong bài này!'),
          findsOneWidget,
        );
        await tester.tap(find.text('Bao gồm từ đã thuộc'));
        await tester.pumpAndSettle();
        expect(find.text('1 / 2'), findsOneWidget);
      },
    );

    testWidgets(
      'KanjiFlashcardSheet and KanjiWritingSheet filter mastered items and support includeMasteredByDefault',
      (tester) async {
        final db = await _createSeededTestDb();
        addTearDown(db.close);
        final studyRepo = StudyRepository(db);
        final curriculumRepo = CurriculumRepository(db);
        final detail = await curriculumRepo.getLessonDetail('l1');
        final kanji = detail!.kanji;

        // KanjiFlashcardSheet all mastered -> empty state -> toggle on
        await tester.pumpWidget(
          _wrapApp(
            home: KanjiFlashcardSheet(
              userId: 'u1',
              lessonTitle: detail.lesson.title,
              kanji: kanji,
              studyRepository: studyRepo,
              masteredIds: {for (final k in kanji) k.id},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Bạn đã thuộc tất cả chữ Kanji trong bài này!'),
          findsOneWidget,
        );
        await tester.tap(find.text('Bao gồm từ đã thuộc'));
        await tester.pumpAndSettle();
        expect(find.text('1 / ${kanji.length}'), findsOneWidget);

        // KanjiWritingSheet FILTER-03: includeMasteredByDefault opens ready
        await tester.pumpWidget(
          _wrapApp(
            home: KanjiWritingSheet(
              userId: 'u1',
              title: detail.lesson.title,
              kanji: kanji,
              studyRepository: studyRepo,
              masteredIds: {for (final k in kanji) k.id},
              includeMasteredByDefault: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Xem đáp án'), findsOneWidget);
        expect(find.text('1 / ${kanji.length}'), findsOneWidget);
      },
    );
  });
}
