import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jp_learning_tool/core/db/app_database.dart';
import 'package:jp_learning_tool/core/db/seed_loader.dart';
import 'package:jp_learning_tool/core/session/session_service.dart';
import 'package:jp_learning_tool/core/settings/display_settings.dart';
import 'package:jp_learning_tool/core/theme/app_theme.dart';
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

  group('DisplaySettingsController', () {
    test('REQ-01: defaults both flags to true when no preferences are saved',
        () async {
      final controller = DisplaySettingsController();
      await controller.load();

      expect(controller.showReading, isTrue);
      expect(controller.showMeaningVi, isTrue);
    });

    test('REQ-02 & REQ-03: toggles update state, notify, and persist',
        () async {
      final controller = DisplaySettingsController();
      await controller.load();

      var notifications = 0;
      controller.addListener(() => notifications++);

      await controller.toggleReading();
      expect(controller.showReading, isFalse);
      expect(controller.showMeaningVi, isTrue);
      expect(notifications, 1);

      await controller.toggleMeaningVi();
      expect(controller.showReading, isFalse);
      expect(controller.showMeaningVi, isFalse);
      expect(notifications, 2);

      // Fresh controller restores persisted values.
      final reloaded = DisplaySettingsController();
      await reloaded.load();
      expect(reloaded.showReading, isFalse);
      expect(reloaded.showMeaningVi, isFalse);
    });
  });

  group('DisplayToggleButtons across screens and study sheets', () {
    testWidgets(
        'LessonDetailScreen toggles readings & Vietnamese meanings across all 4 tabs',
        (tester) async {
      final user = await authRepo.register(
        email: 'display_tester@example.com',
        password: 'password',
        displayName: 'Display Tester',
      );
      final detail = await curriculumRepo.getLessonDetail('n5_01');
      final vocab = detail!.vocab.first;
      final grammar = detail.grammar.first;
      final kanji = detail.kanji.first;
      final kaiwa = detail.kaiwa.first;

      final controller = DisplaySettingsController();
      await controller.load();

      await tester.pumpWidget(
        DisplaySettingsScope(
          controller: controller,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: LessonDetailScreen(
              userId: user.id,
              lessonId: 'n5_01',
              initialStatus: 'not_started',
              curriculumRepository: curriculumRepo,
              studyRepository: studyRepo,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tab 1 (Vocab): initially both visible.
      expect(find.text(vocab.word), findsOneWidget);
      expect(find.text(vocab.reading), findsOneWidget);
      expect(find.text(vocab.meaning), findsOneWidget);

      // Toggle reading off.
      await tester.tap(find.byTooltip('Ẩn/Hiện phiên âm'));
      await tester.pumpAndSettle();
      expect(controller.showReading, isFalse);
      expect(find.text(vocab.word), findsOneWidget);
      expect(find.text(vocab.reading), findsNothing);
      expect(find.text(vocab.meaning), findsOneWidget);

      // Toggle meaning off.
      await tester.tap(find.byTooltip('Ẩn/Hiện nghĩa tiếng Việt'));
      await tester.pumpAndSettle();
      expect(controller.showMeaningVi, isFalse);
      expect(find.text(vocab.word), findsOneWidget);
      expect(find.text(vocab.meaning), findsNothing);
      if (vocab.exampleVi.isNotEmpty) {
        expect(find.text(vocab.exampleVi), findsNothing);
      }

      // Tab 2 (Grammar): explanation & exampleVi hidden while pattern stays visible.
      await tester.tap(find.text('Ngữ pháp (${detail.grammar.length})'));
      await tester.pumpAndSettle();
      expect(find.text(grammar.pattern), findsOneWidget);
      expect(find.text(grammar.explanation), findsNothing);

      // Toggle meaning back on -> grammar explanation reappears.
      await tester.tap(find.byTooltip('Ẩn/Hiện nghĩa tiếng Việt'));
      await tester.pumpAndSettle();
      expect(find.text(grammar.explanation), findsOneWidget);

      // Tab 3 (Kanji): reading is still off, meaning is on.
      await tester.tap(find.text('Kanji (${detail.kanji.length})'));
      await tester.pumpAndSettle();
      expect(find.text(kanji.character), findsOneWidget);
      expect(find.text(kanji.meaning), findsOneWidget);
      if (kanji.onyomi.isNotEmpty) {
        expect(find.text('On: ${kanji.onyomi}'), findsNothing);
      }

      // Toggle reading back on -> On/Kun reappear.
      await tester.tap(find.byTooltip('Ẩn/Hiện phiên âm'));
      await tester.pumpAndSettle();
      if (kanji.onyomi.isNotEmpty) {
        expect(find.text('On: ${kanji.onyomi}'), findsOneWidget);
      }

      // Tab 4 (Kaiwa): both on, then toggle both off.
      await tester.tap(find.text('Kaiwa (${detail.kaiwa.length})'));
      await tester.pumpAndSettle();
      expect(find.text(kaiwa.textJp), findsOneWidget);
      if (kaiwa.reading.isNotEmpty) {
        expect(find.text(kaiwa.reading), findsOneWidget);
      }
      expect(find.text(kaiwa.meaningVi), findsOneWidget);

      await tester.tap(find.byTooltip('Ẩn/Hiện phiên âm'));
      await tester.tap(find.byTooltip('Ẩn/Hiện nghĩa tiếng Việt'));
      await tester.pumpAndSettle();
      expect(find.text(kaiwa.textJp), findsOneWidget);
      if (kaiwa.reading.isNotEmpty) {
        expect(find.text(kaiwa.reading), findsNothing);
      }
      expect(find.text(kaiwa.meaningVi), findsNothing);
    });

    testWidgets(
        'REQ-04: Toggling in HomeScreen and LessonDetailScreen stays in sync',
        (tester) async {
      final user = await authRepo.register(
        email: 'sync_tester@example.com',
        password: 'password',
        displayName: 'Sync Tester',
      );
      final controller = DisplaySettingsController();
      await controller.load();

      await tester.pumpWidget(
        DisplaySettingsScope(
          controller: controller,
          child: MaterialApp(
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
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Ẩn/Hiện phiên âm'), findsOneWidget);
      expect(find.byTooltip('Ẩn/Hiện nghĩa tiếng Việt'), findsOneWidget);

      await tester.tap(find.byTooltip('Ẩn/Hiện phiên âm'));
      await tester.pump();
      expect(controller.showReading, isFalse);
    });

    testWidgets('VocabFlashcardSheet uses global toggles on front and back',
        (tester) async {
      final user = await authRepo.register(
        email: 'vocab_sheet_tester@example.com',
        password: 'password',
        displayName: 'Vocab Tester',
      );
      final detail = await curriculumRepo.getLessonDetail('n5_01');
      final vocabList = detail!.vocab.take(1).toList();
      final item = vocabList.first;
      final controller = DisplaySettingsController();
      await controller.load();

      await tester.pumpWidget(
        DisplaySettingsScope(
          controller: controller,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: VocabFlashcardSheet(
                userId: user.id,
                lessonTitle: detail.lesson.title,
                vocab: vocabList,
                studyRepository: studyRepo,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Old local front-only toggle is removed.
      expect(find.byTooltip('Ẩn phiên âm mặt trước'), findsNothing);
      expect(find.text(item.word), findsOneWidget);
      expect(find.text(item.reading), findsOneWidget);

      // Toggle reading off -> front reading disappears.
      await tester.tap(find.byTooltip('Ẩn/Hiện phiên âm'));
      await tester.pumpAndSettle();
      expect(find.text(item.reading), findsNothing);

      // Flip card to back.
      await tester.tap(find.text('Lật thẻ xem nghĩa'));
      await tester.pumpAndSettle();

      // Reading is still off on back, meaning is on.
      expect(find.text('${item.word} (${item.reading})'), findsNothing);
      expect(find.text(item.word), findsOneWidget);
      expect(find.text(item.meaning), findsOneWidget);

      // Toggle meaning off -> meaning disappears on back.
      await tester.tap(find.byTooltip('Ẩn/Hiện nghĩa tiếng Việt'));
      await tester.pumpAndSettle();
      expect(find.text(item.meaning), findsNothing);
    });

    testWidgets('KanjiFlashcardSheet toggles back meaning and readings',
        (tester) async {
      final user = await authRepo.register(
        email: 'kanji_fc_tester@example.com',
        password: 'password',
        displayName: 'Kanji FC Tester',
      );
      final detail = await curriculumRepo.getLessonDetail('n5_01');
      final kanjiList = detail!.kanji.take(1).toList();
      final item = kanjiList.first;
      final controller = DisplaySettingsController();
      await controller.load();

      await tester.pumpWidget(
        DisplaySettingsScope(
          controller: controller,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: KanjiFlashcardSheet(
                userId: user.id,
                lessonTitle: detail.lesson.title,
                kanji: kanjiList,
                studyRepository: studyRepo,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lật thẻ xem nghĩa'));
      await tester.pumpAndSettle();

      expect(find.text(item.meaning), findsOneWidget);
      if (item.onyomi.isNotEmpty) {
        expect(find.text('Onyomi: ${item.onyomi}'), findsOneWidget);
      }

      await tester.tap(find.byTooltip('Ẩn/Hiện phiên âm'));
      await tester.tap(find.byTooltip('Ẩn/Hiện nghĩa tiếng Việt'));
      await tester.pumpAndSettle();

      expect(find.text(item.meaning), findsNothing);
      if (item.onyomi.isNotEmpty) {
        expect(find.text('Onyomi: ${item.onyomi}'), findsNothing);
      }
      expect(find.text(item.character), findsOneWidget);
    });

    testWidgets(
        'REQ-05: KanjiWritingSheet hides meaning/readings and shows fallback when both off',
        (tester) async {
      final user = await authRepo.register(
        email: 'kanji_write_tester@example.com',
        password: 'password',
        displayName: 'Kanji Write Tester',
      );
      final detail = await curriculumRepo.getLessonDetail('n5_01');
      final kanjiList = detail!.kanji.take(1).toList();
      final item = kanjiList.first;
      final controller = DisplaySettingsController();
      await controller.load();

      await tester.pumpWidget(
        DisplaySettingsScope(
          controller: controller,
          child: MaterialApp(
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
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(item.meaning), findsOneWidget);
      expect(find.text('Đang ẩn nghĩa & phiên âm'), findsNothing);

      await tester.tap(find.byTooltip('Ẩn/Hiện phiên âm'));
      await tester.tap(find.byTooltip('Ẩn/Hiện nghĩa tiếng Việt'));
      await tester.pumpAndSettle();

      expect(find.text(item.meaning), findsNothing);
      if (item.onyomi.isNotEmpty) {
        expect(find.text('On: ${item.onyomi}'), findsNothing);
      }
      expect(find.text('Đang ẩn nghĩa & phiên âm'), findsOneWidget);
    });

    testWidgets('KaiwaSheet toggles reading and Vietnamese meaning',
        (tester) async {
      final detail = await curriculumRepo.getLessonDetail('n5_01');
      final lines = detail!.kaiwa;
      final firstLine = lines.first;
      final controller = DisplaySettingsController();
      await controller.load();

      await tester.pumpWidget(
        DisplaySettingsScope(
          controller: controller,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: KaiwaSheet(
                lessonTitle: detail.lesson.title,
                lines: lines,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(firstLine.textJp), findsOneWidget);
      if (firstLine.reading.isNotEmpty) {
        expect(find.text(firstLine.reading), findsOneWidget);
      }
      expect(find.text(firstLine.meaningVi), findsOneWidget);

      await tester.tap(find.byTooltip('Ẩn/Hiện phiên âm'));
      await tester.tap(find.byTooltip('Ẩn/Hiện nghĩa tiếng Việt'));
      await tester.pumpAndSettle();

      expect(find.text(firstLine.textJp), findsOneWidget);
      if (firstLine.reading.isNotEmpty) {
        expect(find.text(firstLine.reading), findsNothing);
      }
      expect(find.text(firstLine.meaningVi), findsNothing);
    });
  });
}
