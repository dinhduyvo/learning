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
import 'package:jp_learning_tool/features/curriculum/lesson_detail_screen.dart';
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
        await File('assets/data/curriculum_ja_n5.json').readAsString();
    await SeedLoader(db).seedFromJsonString(seedJson);

    authRepo = AuthRepository(db, SessionService());
    curriculumRepo = CurriculumRepository(db);
    studyRepo = StudyRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets(
      'Kanji tab opens KanjiDetailSheet with examples and mastery toggle on card tap',
      (tester) async {
    final user = await authRepo.register(
      username: 'kanji_tester',
      password: 'password123',
      displayName: 'Kanji Tester',
    );
    final userId = user.id;

    final detail = await curriculumRepo.getLessonDetail('n5_01');
    expect(detail, isNotNull);
    final firstKanji = detail!.kanji.first;

    final settings = DisplaySettingsController();
    await tester.pumpWidget(
      DisplaySettingsScope(
        controller: settings,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: LessonDetailScreen(
            userId: userId,
            lessonId: 'n5_01',
            initialStatus: 'not_started',
            curriculumRepository: curriculumRepo,
            studyRepository: studyRepo,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Switch to Kanji tab.
    await tester.tap(find.text('Kanji'));
    await tester.pumpAndSettle();

    expect(find.text(firstKanji.character), findsOneWidget);
    expect(find.text('Chi tiết Kanji'), findsNothing);

    // Tapping the top-left brush icon on the Kanji card opens KanjiWritingSheet directly for that 1 Kanji.
    final brushButton = find.byTooltip('Luyện viết chữ này').first;
    await tester.ensureVisible(brushButton);
    await tester.tap(brushButton);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('Chi tiết Kanji'), findsNothing);
    expect(find.text('1 / 1'), findsOneWidget);
    expect(find.text(firstKanji.character), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded).first);
    await tester.pumpAndSettle();

    // Tapping the Kanji card opens KanjiDetailSheet.
    await tester.tap(find.text(firstKanji.character));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('Chi tiết Kanji'), findsOneWidget);
    expect(find.text('Ví dụ'), findsOneWidget);
    expect(find.text('${firstKanji.strokes} nét'), findsWidgets);
    expect(find.text('Luyện viết chữ này'), findsOneWidget);

    // Tapping "Luyện viết chữ này" opens KanjiWritingSheet for only that 1 Kanji.
    await tester.tap(find.text('Luyện viết chữ này'));
    await tester.pumpAndSettle();
    expect(find.text('Chi tiết Kanji'), findsNothing);
    expect(find.text('1 / 1'), findsOneWidget);
    expect(find.text(firstKanji.character), findsOneWidget);

    // Close KanjiWritingSheet and re-open KanjiDetailSheet to test mastery toggle.
    await tester.tap(find.byIcon(Icons.close_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(firstKanji.character));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    // Tapping "Đã thuộc" persists Kanji mastery and closes the drawer.
    await tester.tap(find.text('Đã thuộc'));
    await tester.pumpAndSettle();

    expect(find.text('Chi tiết Kanji'), findsNothing);
    final status = await studyRepo.getLessonSectionStatus(
      userId: userId,
      lessonId: 'n5_01',
    );
    expect(status.masteredKanjiIds, contains(firstKanji.id));
  });
}
