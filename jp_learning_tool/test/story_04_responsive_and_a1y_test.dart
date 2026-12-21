import 'dart:ui' show SemanticsAction, Tristate;

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jp_learning_tool/core/db/app_database.dart';
import 'package:jp_learning_tool/core/session/session_service.dart';
import 'package:jp_learning_tool/core/settings/display_settings.dart';
import 'package:jp_learning_tool/core/theme/app_theme.dart';
import 'package:jp_learning_tool/core/widgets/favorite_icon_button.dart';
import 'package:jp_learning_tool/core/widgets/furigana_text.dart';
import 'package:jp_learning_tool/core/widgets/japanese_audio_button.dart';
import 'package:jp_learning_tool/core/widgets/srs_action_bar.dart';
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

Future<AppDatabase> _createSeededTestDb() async {
  final db = AppDatabase(NativeDatabase.memory());
  await db.into(db.users).insert(
        UsersCompanion.insert(
          id: 'u1',
          email: 'tester@example.com',
          displayName: 'Nguyễn Văn Tester',
          targetLevel: const Value('N5'),
        ),
      );
  await db.into(db.lessons).insert(
        LessonsCompanion.insert(
          id: 'l1',
          lessonNumber: 1,
          title: 'Bài 1: Chào hỏi & Giới thiệu bản thân',
          description: const Value('Mẫu câu giao tiếp cơ bản hằng ngày'),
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
  await db.into(db.grammarPoints).insert(
        GrammarPointsCompanion.insert(
          id: 'g1',
          lessonId: 'l1',
          pattern: '〜は 〜です',
          explanation: 'Khẳng định danh từ',
          exampleJp: const Value('私は学生です。'),
          exampleVi: const Value('Tôi là học sinh.'),
        ),
      );
  await db.into(db.kanjiItems).insert(
        KanjiItemsCompanion.insert(
          id: 'k1',
          lessonId: 'l1',
          character: '日',
          onyomi: const Value('ニチ・ジツ'),
          kunyomi: const Value('ひ・か'),
          meaning: 'Ngày, mặt trời',
          strokes: const Value(4),
        ),
      );
  await db.into(db.kaiwaLines).insert(
        KaiwaLinesCompanion.insert(
          id: 'kw1',
          lessonId: 'l1',
          lineOrder: 1,
          speakerName: 'Nhân vật rất dài tên Nguyễn Văn A',
          speakerGender: 'male',
          textJp: 'はじめまして。私はミンです。',
          reading: const Value('はじめまして。わたしはみんです。'),
          meaningVi: 'Rất hân hạnh được gặp bạn. Tôi là Minh.',
        ),
      );
  await db.into(db.kaiwaLines).insert(
        KaiwaLinesCompanion.insert(
          id: 'kw2',
          lessonId: 'l1',
          lineOrder: 2,
          speakerName: 'Yuki',
          speakerGender: 'female',
          textJp: 'よろしくお願いします。',
          reading: const Value('よろしくおねがいします。'),
          meaningVi: 'Rất mong được giúp đỡ.',
        ),
      );
  return db;
}

Widget _wrap360({
  required Widget child,
  required DisplaySettingsController settings,
  double textScale = 1.0,
}) {
  return DisplaySettingsScope(
    controller: settings,
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      builder: (context, inner) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            size: const Size(360, 640),
            textScaler: TextScaler.linear(textScale),
          ),
          child: inner ?? const SizedBox.shrink(),
        );
      },
      home: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('REQ-13 / INV-1: >= 48x48dp tap targets across study controls', () {
    testWidgets(
      'Core widgets (audio, display toggles, favorite, SRS bar) meet 48x48dp',
      (tester) async {
        final settings = DisplaySettingsController();
        await tester.pumpWidget(
          DisplaySettingsScope(
            controller: settings,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: Column(
                  children: [
                    const JapaneseAudioButton(text: '私'),
                    const DisplayToggleButtons(),
                    FavoriteIconButton(isFavorite: true, onTap: () {}),
                    SrsActionBar(
                      actions: [
                        SrsActionOption(
                          label: 'Chưa thuộc',
                          color: AppPalette.sakura,
                          onTap: () {},
                        ),
                        SrsActionOption(
                          label: 'Đã thuộc',
                          color: AppPalette.matcha,
                          onTap: () {},
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        final audioSize =
            tester.getSize(find.byType(JapaneseAudioButton));
        expect(audioSize.width, greaterThanOrEqualTo(48));
        expect(audioSize.height, greaterThanOrEqualTo(48));

        final toggleButtons = tester
            .widgetList<IconButton>(
              find.descendant(
                of: find.byType(DisplayToggleButtons),
                matching: find.byType(IconButton),
              ),
            )
            .toList();
        expect(toggleButtons.length, 2);
        for (final finder in [
          find.byTooltip('Ẩn/Hiện phiên âm'),
          find.byTooltip('Ẩn/Hiện nghĩa tiếng Việt'),
        ]) {
          final size = tester.getSize(finder);
          expect(size.width, greaterThanOrEqualTo(48));
          expect(size.height, greaterThanOrEqualTo(48));
        }

        final favSize = tester.getSize(find.byType(FavoriteIconButton));
        expect(favSize.width, greaterThanOrEqualTo(48));
        expect(favSize.height, greaterThanOrEqualTo(48));

        final srsInkWells = find.descendant(
          of: find.byType(SrsActionBar),
          matching: find.byType(InkWell),
        );
        expect(srsInkWells, findsNWidgets(2));
        for (var i = 0; i < 2; i++) {
          final size = tester.getSize(srsInkWells.at(i));
          expect(size.width, greaterThanOrEqualTo(48));
          expect(size.height, greaterThanOrEqualTo(48));
        }
      },
    );

    testWidgets(
      'LessonDetailScreen tabs, Kanji brush, and mastery chip meet 48dp',
      (tester) async {
        final db = await _createSeededTestDb();
        addTearDown(db.close);

        final settings = DisplaySettingsController();
        final studyRepo = StudyRepository(db);
        final curriculumRepo = CurriculumRepository(db);

        await tester.pumpWidget(
          DisplaySettingsScope(
            controller: settings,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: LessonDetailScreen(
                userId: 'u1',
                lessonId: 'l1',
                initialStatus: 'not_started',
                curriculumRepository: curriculumRepo,
                studyRepository: studyRepo,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // All 4 Lesson tabs >= 48dp height
        final tabs = find.byType(Tab);
        expect(tabs, findsNWidgets(4));
        for (var i = 0; i < 4; i++) {
          final size = tester.getSize(tabs.at(i));
          expect(size.height, greaterThanOrEqualTo(48));
        }

        // Switch to Kanji tab and verify brush IconButton >= 48x48dp
        await tester.tap(find.text('Kanji'));
        await tester.pumpAndSettle();

        final brushFinder = find.byTooltip('Luyện viết chữ này');
        expect(brushFinder, findsOneWidget);
        final brushSize = tester.getSize(brushFinder);
        expect(brushSize.width, greaterThanOrEqualTo(48));
        expect(brushSize.height, greaterThanOrEqualTo(48));

        // Switch to Kaiwa tab and verify _MasteryToggleChip >= 48dp height
        await tester.tap(find.text('Kaiwa'));
        await tester.pumpAndSettle();
        final masteryChip = find.text('Đã xong');
        expect(masteryChip, findsOneWidget);
        final chipInkWell = find.ancestor(
          of: masteryChip,
          matching: find.byType(InkWell),
        );
        expect(
          tester.getSize(chipInkWell.first).height,
          greaterThanOrEqualTo(48),
        );
      },
    );
  });

  group('REQ-14 & REQ-14a: Furigana >= 11px floor & Semantics tree', () {
    testWidgets(
      'FuriganaText clamps ruby fontSize >= 11px and exposes single-read Semantics',
      (tester) async {
        final handle = tester.ensureSemantics();

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  FuriganaText(
                    text: '私は学生です。',
                    readings: {'私': 'わたし', '学生': 'がくせい'},
                    style: TextStyle(fontSize: 14),
                  ),
                  FuriganaText(
                    text: '日本語',
                    readings: {'日本語': 'にほんご'},
                    style: TextStyle(fontSize: 14),
                    furiganaStyle: TextStyle(fontSize: 8),
                  ),
                ],
              ),
            ),
          ),
        );

        final ruby1 = tester.widget<Text>(find.text('わたし'));
        expect(ruby1.style?.fontSize, greaterThanOrEqualTo(11.0));

        final ruby2 = tester.widget<Text>(find.text('にほんご'));
        expect(ruby2.style?.fontSize, greaterThanOrEqualTo(11.0));

        // Ruby text wrapped in ExcludeSemantics
        expect(
          find.ancestor(
            of: find.text('わたし'),
            matching: find.byType(ExcludeSemantics),
          ),
          findsWidgets,
        );

        // Unified Semantics label on FuriganaText
        final sem = tester.getSemantics(find.byType(FuriganaText).first);
        expect(sem.label, '私は学生です。');
        handle.dispose();
      },
    );

    testWidgets(
      'Custom controls expose button/toggled/enabled Semantics',
      (tester) async {
        final handle = tester.ensureSemantics();

        final settings = DisplaySettingsController();
        await tester.pumpWidget(
          DisplaySettingsScope(
            controller: settings,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: Column(
                  children: [
                    const DisplayToggleButtons(),
                    FavoriteIconButton(isFavorite: true, onTap: () {}),
                    SrsActionBar(
                      actions: [
                        SrsActionOption(
                          label: 'Chưa thuộc',
                          color: AppPalette.sakura,
                          onTap: null,
                        ),
                        SrsActionOption(
                          label: 'Đã thuộc',
                          color: AppPalette.matcha,
                          onTap: () {},
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        final readingSem = tester.getSemantics(
          find.ancestor(
            of: find.byTooltip('Ẩn/Hiện phiên âm'),
            matching: find.byType(MergeSemantics),
          ),
        );
        expect(readingSem.flagsCollection.isToggled, Tristate.isTrue);
        expect(
          readingSem.getSemanticsData().hasAction(SemanticsAction.tap),
          isTrue,
        );

        final favSem = tester.getSemantics(find.byType(FavoriteIconButton));
        expect(favSem.flagsCollection.isToggled, Tristate.isTrue);
        expect(
          favSem.getSemanticsData().hasAction(SemanticsAction.tap),
          isTrue,
        );

        final disabledSrs = tester.getSemantics(find.text('Chưa thuộc'));
        expect(disabledSrs.flagsCollection.isButton, isTrue);
        expect(disabledSrs.flagsCollection.isEnabled, Tristate.isFalse);

        final enabledSrs = tester.getSemantics(find.text('Đã thuộc'));
        expect(enabledSrs.flagsCollection.isButton, isTrue);
        expect(enabledSrs.flagsCollection.isEnabled, Tristate.isTrue);
        handle.dispose();
      },
    );
  });

  group('REQ-15 / REQ-15a / INV-3: 360x640 at 1.0x and 1.3x zero overflow', () {
    for (final scale in [1.0, 1.3]) {
      testWidgets(
        'HomeScreen, LessonDetailScreen, Flashcards, KanjiWriting & Kaiwa render cleanly at 360x640 (${scale}x)',
        (tester) async {
          tester.view.physicalSize = const Size(360, 640);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final db = await _createSeededTestDb();
          addTearDown(db.close);

          final studyRepo = StudyRepository(db);
          final curriculumRepo = CurriculumRepository(db);
          final sessionService = SessionService();
          final authRepo = AuthRepository(
      db,
      sessionService,
      gateway: FakeAuthGateway(),
    );
          final user = await (db.select(db.users)..where((u) => u.id.equals('u1')))
              .getSingle();
          final settings = DisplaySettingsController();

          // Seed favorite & due kanji so _FavoriteReviewCard and _DueKanjiReviewCard render
          await studyRepo.setItemFavorite(
            userId: 'u1',
            itemType: 'vocab',
            itemId: 'v1',
            isFavorite: true,
          );
          await studyRepo.setItemFavorite(
            userId: 'u1',
            itemType: 'kanji',
            itemId: 'k1',
            isFavorite: true,
          );

          // 1. HomeScreen
          await tester.pumpWidget(
            _wrap360(
              settings: settings,
              textScale: scale,
              child: HomeScreen(
                user: user,
                authRepository: authRepo,
                curriculumRepository: curriculumRepo,
                studyRepository: studyRepo,
                themeMode: ThemeMode.light,
                onToggleTheme: () {},
                onLoggedOut: () {},
              ),
            ),
          );
          await tester.pumpAndSettle();

          // 2. LessonDetailScreen (all 4 tabs)
          await tester.pumpWidget(
            _wrap360(
              settings: settings,
              textScale: scale,
              child: LessonDetailScreen(
                userId: user.id,
                lessonId: 'l1',
                initialStatus: 'not_started',
                curriculumRepository: curriculumRepo,
                studyRepository: studyRepo,
              ),
            ),
          );
          await tester.pumpAndSettle();
          for (final tabLabel in ['Ngữ pháp', 'Kanji', 'Kaiwa']) {
            await tester.tap(find.text(tabLabel));
            await tester.pumpAndSettle();
          }

          final detail = (await curriculumRepo.getLessonDetail('l1'))!;

          // 3. VocabFlashcardSheet
          await tester.pumpWidget(
            _wrap360(
              settings: settings,
              textScale: scale,
              child: VocabFlashcardSheet(
                lessonTitle: detail.lesson.title,
                vocab: detail.vocab,
                userId: user.id,
                studyRepository: studyRepo,
              ),
            ),
          );
          await tester.pumpAndSettle();

          // 4. KanjiFlashcardSheet
          await tester.pumpWidget(
            _wrap360(
              settings: settings,
              textScale: scale,
              child: KanjiFlashcardSheet(
                lessonTitle: detail.lesson.title,
                kanji: detail.kanji,
                userId: user.id,
                studyRepository: studyRepo,
              ),
            ),
          );
          await tester.pumpAndSettle();

          // 5. KanjiWritingSheet (also check TextScaler.noScaling on canvas glyph only)
          await tester.pumpWidget(
            _wrap360(
              settings: settings,
              textScale: scale,
              child: KanjiWritingSheet(
                title: detail.lesson.title,
                kanji: detail.kanji,
                userId: user.id,
                studyRepository: studyRepo,
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          if (scale == 1.3) {
            // Pump with a Kanji without stroke data so _GenkouyoushiCanvas
            // renders its fallback glyph Text and verify only it clamps textScaler.
            await tester.pumpWidget(
              _wrap360(
                settings: settings,
                textScale: scale,
                child: KanjiWritingSheet(
                  title: detail.lesson.title,
                  kanji: const [
                    KanjiItem(
                      id: 'k_fallback',
                      lessonId: 'l1',
                      character: '鬱',
                      onyomi: 'ウツ',
                      kunyomi: '',
                      meaning: 'U uất',
                      strokes: 29,
                    ),
                  ],
                  userId: user.id,
                  studyRepository: studyRepo,
                ),
              ),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 500));
            await tester.ensureVisible(find.text('Gợi ý'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Gợi ý'));
            await tester.pump();
            final noScalingGlyphs = tester
                .widgetList<Text>(find.text('鬱'))
                .where((t) => t.textScaler == TextScaler.noScaling)
                .toList();
            expect(noScalingGlyphs, isNotEmpty);
            final nonCanvasText = tester.widget<Text>(find.text('Ẩn gợi ý').first);
            expect(nonCanvasText.textScaler, isNull);
          }

          // 6. KaiwaSheet (Study mode + Roleplay mode)
          await tester.pumpWidget(
            _wrap360(
              settings: settings,
              textScale: scale,
              child: KaiwaSheet(
                lessonTitle: detail.lesson.title,
                lines: detail.kaiwa,
                readings: const {},
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Nhập vai'));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Bắt đầu nhập vai'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Bắt đầu nhập vai'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
        },
      );
    }
  });
}
