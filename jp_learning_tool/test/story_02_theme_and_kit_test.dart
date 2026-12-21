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
import 'package:jp_learning_tool/core/widgets/favorite_icon_button.dart';
import 'package:jp_learning_tool/core/widgets/srs_action_bar.dart';
import 'package:jp_learning_tool/core/widgets/status_badge.dart';
import 'package:jp_learning_tool/core/widgets/study_completion_card.dart';
import 'package:jp_learning_tool/core/widgets/study_sheet_header.dart';
import 'package:jp_learning_tool/features/curriculum/widgets/grammar_detail_sheet.dart';
import 'package:jp_learning_tool/features/curriculum/widgets/kaiwa_sheet.dart';
import 'package:jp_learning_tool/features/curriculum/widgets/kanji_detail_sheet.dart';
import 'package:jp_learning_tool/features/curriculum/widgets/kanji_flashcard_sheet.dart';
import 'package:jp_learning_tool/features/curriculum/widgets/kanji_writing_sheet.dart';
import 'package:jp_learning_tool/features/curriculum/widgets/vocab_detail_sheet.dart';
import 'package:jp_learning_tool/features/curriculum/widgets/vocab_flashcard_sheet.dart';
import 'package:jp_learning_tool/repositories/auth_repository.dart';
import 'package:jp_learning_tool/repositories/curriculum_repository.dart';
import 'package:jp_learning_tool/repositories/study_repository.dart';

import 'helpers/fake_auth_gateway.dart';

Widget _wrapSheet({
  required ThemeData theme,
  required DisplaySettingsController settings,
  required Widget child,
}) {
  return DisplaySettingsScope(
    controller: settings,
    child: MaterialApp(
      theme: theme,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  group('REQ-06 / REQ-06a: Warm Wabi-Sabi Light palette & surface hierarchy', () {
    test('Light theme uses Warm Washi tokens and subtle card elevation', () {
      final light = AppTheme.lightTheme;
      expect(AppPalette.lightBg, const Color(0xFFFAF9F6));
      expect(AppPalette.lightSurface, const Color(0xFFFFFFFF));
      expect(AppPalette.lightSurfaceMuted, const Color(0xFFF4F1EA));
      expect(AppPalette.lightBorder, const Color(0xFFE7E5E4));
      expect(AppPalette.lightText, const Color(0xFF1C1917));
      expect(AppPalette.lightTextMuted, const Color(0xFF57534E));

      expect(light.scaffoldBackgroundColor, AppPalette.lightBg);
      expect(light.colorScheme.surface, AppPalette.lightSurface);
      expect(light.colorScheme.surfaceContainerLow, AppPalette.lightSurfaceMuted);
      expect(light.colorScheme.outline, AppPalette.lightBorder);
      expect(light.cardTheme.color, AppPalette.lightSurface);
      expect(light.cardTheme.elevation, 0.5);
    });

    test('Dark theme preserves Sumi Ink surfaces and flat card elevation', () {
      final dark = AppTheme.darkTheme;
      expect(dark.scaffoldBackgroundColor, AppPalette.darkBg);
      expect(dark.colorScheme.surface, AppPalette.darkSurface);
      expect(dark.colorScheme.surfaceContainerLow, AppPalette.darkSurfaceMuted);
      expect(dark.cardTheme.elevation, 0);
    });
  });

  group('REQ-07 / INV-2: WCAG >= 4.5:1 contrast across Light and Dark modes', () {
    test('All semantic accents and ColorScheme onPrimary/onSecondary >= 4.5:1', () {
      final accents = <String, Color>{
        'indigo': AppPalette.indigo,
        'indigoSoft': AppPalette.indigoSoft,
        'sakura': AppPalette.sakura,
        'sakuraSoft': AppPalette.sakuraSoft,
        'matcha': AppPalette.matcha,
        'matchaSoft': AppPalette.matchaSoft,
        'amber': AppPalette.amber,
        'amberSoft': AppPalette.amberSoft,
        'slateTeal': AppPalette.slateTeal,
        'slateTealSoft': AppPalette.slateTealSoft,
      };

      for (final entry in accents.entries) {
        final fg = AppPalette.onAccent(entry.value);
        final ratio = AppPalette.contrastRatio(fg, entry.value);
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason: '${entry.key} with onAccent had contrast $ratio',
        );
      }

      for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        final cs = theme.colorScheme;
        expect(
          AppPalette.contrastRatio(cs.onPrimary, cs.primary),
          greaterThanOrEqualTo(4.5),
          reason: '${theme.brightness} onPrimary/primary',
        );
        expect(
          AppPalette.contrastRatio(cs.onSecondary, cs.secondary),
          greaterThanOrEqualTo(4.5),
          reason: '${theme.brightness} onSecondary/secondary',
        );
      }
    });

    test('SrsActionBar, StatusBadge, and stroke badges achieve >= 4.5:1', () {
      for (final brightness in [Brightness.light, Brightness.dark]) {
        final isDark = brightness == Brightness.dark;
        final surface =
            isDark ? AppPalette.darkSurface : AppPalette.lightSurface;
        final srsTint = isDark ? 0.05 : 0.08;
        final badgeTint = isDark ? 0.08 : 0.07;

        final srsColors = [
          AppPalette.indigoFor(brightness),
          AppPalette.matchaFor(brightness),
          AppPalette.sakuraFor(brightness),
          AppPalette.amberFor(brightness),
          AppPalette.slateTealFor(brightness),
        ];

        for (final color in srsColors) {
          final bg = Color.alphaBlend(color.withValues(alpha: srsTint), surface);
          final ratio = AppPalette.contrastRatio(color, bg);
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason: '$brightness SrsActionBar $color on $bg = $ratio',
          );
        }

        final doneColor = AppPalette.matchaFor(brightness);
        final badgeBg =
            Color.alphaBlend(doneColor.withValues(alpha: badgeTint), surface);
        expect(
          AppPalette.contrastRatio(doneColor, badgeBg),
          greaterThanOrEqualTo(4.5),
        );

        final activeStrokeBg = AppPalette.indigoFor(brightness);
        final inactiveStrokeBg = Color.alphaBlend(
          activeStrokeBg.withValues(alpha: 0.45),
          surface,
        );
        expect(
          AppPalette.contrastRatio(
            AppPalette.onAccent(activeStrokeBg),
            activeStrokeBg,
          ),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          AppPalette.contrastRatio(
            AppPalette.onAccent(inactiveStrokeBg),
            inactiveStrokeBg,
          ),
          greaterThanOrEqualTo(4.5),
        );
      }
    });
  });

  group('REQ-08 / REQ-08a: Shared study kit adoption across all 7 sheets', () {
    late AppDatabase db;
    late CurriculumRepository curriculumRepo;
    late StudyRepository studyRepo;
    late DisplaySettingsController settings;
    late String userId;
    late LessonDetailData detail;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory());
      final seedJson =
          await File('assets/data/curriculum_ja_n5.json').readAsString();
      await SeedLoader(db).seedFromJsonString(seedJson);

      final authRepo = AuthRepository(
        db,
        SessionService(),
        gateway: FakeAuthGateway(),
      );
      final user = await authRepo.register(
        email: 'story02_tester@example.com',
        password: 'password123',
        displayName: 'Story 02',
      );
      userId = user.id;
      curriculumRepo = CurriculumRepository(db);
      studyRepo = StudyRepository(db);
      settings = DisplaySettingsController();
      detail = (await curriculumRepo.getLessonDetail('n5_01'))!;
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets('VocabDetailSheet, GrammarDetailSheet, KanjiDetailSheet use StudySheetHeader & StatusBadge', (tester) async {
      await tester.pumpWidget(
        _wrapSheet(
          theme: AppTheme.lightTheme,
          settings: settings,
          child: VocabDetailSheet(
            lessonTitle: detail.lesson.title,
            item: detail.vocab.first,
            isMastered: true,
            onSetMastered: (_) async {},
          ),
        ),
      );
      expect(find.byType(StudySheetHeader), findsOneWidget);
      expect(find.byType(StatusBadge), findsOneWidget);

      await tester.pumpWidget(
        _wrapSheet(
          theme: AppTheme.lightTheme,
          settings: settings,
          child: GrammarDetailSheet(
            lessonTitle: detail.lesson.title,
            point: detail.grammar.first,
            isUnderstood: false,
            onSetUnderstood: (_) async {},
          ),
        ),
      );
      expect(find.byType(StudySheetHeader), findsOneWidget);
      expect(find.byType(StatusBadge), findsOneWidget);

      await tester.pumpWidget(
        _wrapSheet(
          theme: AppTheme.darkTheme,
          settings: settings,
          child: KanjiDetailSheet(
            lessonTitle: detail.lesson.title,
            kanji: detail.kanji.first,
            isMastered: true,
            onSetMastered: (_) async {},
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(StudySheetHeader), findsOneWidget);
      expect(find.byType(StatusBadge), findsOneWidget);
    });

    testWidgets('VocabFlashcardSheet uses StudySheetHeader, FavoriteIconButton, 52-56dp Material SrsActionBar, and StudyCompletionCard', (tester) async {
      await tester.pumpWidget(
        _wrapSheet(
          theme: AppTheme.lightTheme,
          settings: settings,
          child: VocabFlashcardSheet(
            userId: userId,
            lessonTitle: detail.lesson.title,
            vocab: [detail.vocab.first],
            studyRepository: studyRepo,
          ),
        ),
      );

      expect(find.byType(StudySheetHeader), findsOneWidget);
      expect(find.byType(FavoriteIconButton), findsOneWidget);
      expect(find.byType(SrsActionBar), findsOneWidget);

      final srsInkWell = find.descendant(
        of: find.byType(SrsActionBar),
        matching: find.byType(InkWell),
      );
      expect(srsInkWell, findsNWidgets(2));
      for (final inkWell in srsInkWell.evaluate()) {
        final box = inkWell.renderObject! as RenderBox;
        expect(box.size.height, inInclusiveRange(52.0, 56.0));
        expect(
          find.ancestor(
            of: find.byWidget(inkWell.widget),
            matching: find.byType(Material),
          ),
          findsWidgets,
        );
      }

      // Flip card before rating (REQ-10 flip-gated SRS)
      await tester.tap(find.text('Chạm để lật thẻ'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Đã thuộc'));
      await tester.pumpAndSettle();
      expect(find.byType(StudyCompletionCard), findsOneWidget);
    });

    testWidgets('KanjiFlashcardSheet uses StudySheetHeader, FavoriteIconButton, 52-56dp Material SrsActionBar, and StudyCompletionCard', (tester) async {
      await tester.pumpWidget(
        _wrapSheet(
          theme: AppTheme.darkTheme,
          settings: settings,
          child: KanjiFlashcardSheet(
            userId: userId,
            lessonTitle: detail.lesson.title,
            kanji: [detail.kanji.first],
            studyRepository: studyRepo,
          ),
        ),
      );

      expect(find.byType(StudySheetHeader), findsOneWidget);
      expect(find.byType(FavoriteIconButton), findsOneWidget);
      expect(find.byType(SrsActionBar), findsOneWidget);

      final srsInkWell = find.descendant(
        of: find.byType(SrsActionBar),
        matching: find.byType(InkWell),
      );
      expect(srsInkWell, findsNWidgets(2));
      for (final inkWell in srsInkWell.evaluate()) {
        final box = inkWell.renderObject! as RenderBox;
        expect(box.size.height, inInclusiveRange(52.0, 56.0));
      }

      // Flip card before rating (REQ-10 flip-gated SRS)
      await tester.tap(find.text('Chạm để lật thẻ'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Đã thuộc'));
      await tester.pumpAndSettle();
      expect(find.byType(StudyCompletionCard), findsOneWidget);
    });

    testWidgets('KanjiWritingSheet and KaiwaSheet use StudySheetHeader and shared kit', (tester) async {
      await tester.pumpWidget(
        _wrapSheet(
          theme: AppTheme.lightTheme,
          settings: settings,
          child: KanjiWritingSheet(
            userId: userId,
            title: detail.lesson.title,
            kanji: [detail.kanji.first],
            studyRepository: studyRepo,
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(StudySheetHeader), findsOneWidget);

      await tester.pumpWidget(
        _wrapSheet(
          theme: AppTheme.darkTheme,
          settings: settings,
          child: KaiwaSheet(
            lessonTitle: detail.lesson.title,
            lines: detail.kaiwa,
          ),
        ),
      );
      expect(find.byType(StudySheetHeader), findsOneWidget);

      await tester.tap(find.text('Nhập vai'));
      await tester.pumpAndSettle();
      expect(find.byType(ChoiceChip), findsWidgets);
    });
  });
}
