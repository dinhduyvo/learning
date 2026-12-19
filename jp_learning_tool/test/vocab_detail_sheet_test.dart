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

  testWidgets(
      'Vocab list hides examples and tapping card opens VocabDetailSheet with example & mastery toggle',
      (tester) async {
    final user = await authRepo.register(
      email: 'vocab_tester@example.com',
      password: 'password123',
      displayName: 'Vocab Tester',
    );
    final userId = user.id;

    final detail = await curriculumRepo.getLessonDetail('n5_01');
    expect(detail, isNotNull);
    final firstVocab = detail!.vocab.firstWhere(
      (v) => v.exampleJp.isNotEmpty && v.exampleVi.isNotEmpty,
    );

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

    // Lesson description is omitted from the summary banner; vocab word & meaning appear while example is hidden.
    expect(find.text(detail.lesson.description), findsNothing);
    expect(find.text(firstVocab.word), findsOneWidget);
    expect(find.text(firstVocab.meaning), findsOneWidget);
    expect(find.text(firstVocab.exampleVi), findsNothing);
    expect(find.text('Chi tiết từ vựng'), findsNothing);

    // Second vocab starts below firstVocab before mastering.
    final secondVocab = detail.vocab[1];
    expect(
      tester.getTopLeft(find.text(firstVocab.word)).dy,
      lessThan(tester.getTopLeft(find.text(secondVocab.word)).dy),
    );

    // Tapping the vocab card opens the bottom drawer with its example.
    await tester.tap(find.text(firstVocab.word));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('Chi tiết từ vựng'), findsOneWidget);
    expect(find.text('Ví dụ'), findsOneWidget);
    expect(find.text(firstVocab.exampleVi), findsOneWidget);

    // Tapping "Đã thuộc" persists mastery, closes the drawer, and moves the item below unmastered words.
    await tester.tap(find.text('Đã thuộc'));
    await tester.pumpAndSettle();

    expect(find.text('Chi tiết từ vựng'), findsNothing);
    final status = await studyRepo.getLessonSectionStatus(
      userId: userId,
      lessonId: 'n5_01',
    );
    expect(status.masteredVocabIds, contains(firstVocab.id));
    // secondVocab stays at the top while mastered firstVocab moves off-screen to the bottom.
    expect(find.text(secondVocab.word), findsOneWidget);
    expect(find.text(firstVocab.word), findsNothing);
    await tester.scrollUntilVisible(
      find.text(firstVocab.word),
      500,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text(firstVocab.word), findsOneWidget);
  });
}
