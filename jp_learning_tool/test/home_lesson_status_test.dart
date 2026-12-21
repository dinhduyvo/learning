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

  testWidgets('Opening a not_started lesson marks it in_progress',
      (tester) async {
    final user = await authRepo.register(
      email: 'progress_tester@example.com',
      password: 'password',
      displayName: 'Progress Tester',
    );
    final controller = DisplaySettingsController();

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

    final progress = await studyRepo.getProgressMap(user.id);
    expect(progress['n5_01']?.status, 'in_progress');
  });

  testWidgets('Opening a completed lesson preserves completed status',
      (tester) async {
    final user = await authRepo.register(
      email: 'completed_tester@example.com',
      password: 'password',
      displayName: 'Completed Tester',
    );
    await studyRepo.upsertLessonProgress(
      userId: user.id,
      lessonId: 'n5_01',
      status: 'completed',
    );
    final controller = DisplaySettingsController();

    await tester.pumpWidget(
      DisplaySettingsScope(
        controller: controller,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: LessonDetailScreen(
            userId: user.id,
            lessonId: 'n5_01',
            initialStatus: 'completed',
            curriculumRepository: curriculumRepo,
            studyRepository: studyRepo,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final progress = await studyRepo.getProgressMap(user.id);
    expect(progress['n5_01']?.status, 'completed');
  });

  testWidgets('HomeScreen shows icon filters without horizontal scroll',
      (tester) async {
    final user = await authRepo.register(
      email: 'filter_tester@example.com',
      password: 'password',
      displayName: 'Filter Tester',
    );
    await studyRepo.upsertLessonProgress(
      userId: user.id,
      lessonId: 'n5_01',
      status: 'in_progress',
    );
    final controller = DisplaySettingsController();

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

    expect(find.byIcon(Icons.apps_rounded), findsOneWidget);
    expect(find.byIcon(Icons.timelapse_rounded), findsWidgets);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    expect(find.byIcon(Icons.radio_button_unchecked_rounded), findsOneWidget);

    final detail = await curriculumRepo.getLessonDetail('n5_01');
    await tester.tap(find.byTooltip('Đang học (1)'));
    await tester.pumpAndSettle();

    expect(find.text(detail!.lesson.title), findsOneWidget);
  });
}
