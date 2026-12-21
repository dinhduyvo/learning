import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jp_learning_tool/core/db/app_database.dart';
import 'package:jp_learning_tool/core/db/seed_loader.dart';
import 'package:jp_learning_tool/core/session/session_service.dart';
import 'package:jp_learning_tool/core/settings/display_settings.dart';
import 'package:jp_learning_tool/core/sync/sync_service.dart';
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

  testWidgets(
      'Opening LessonDetailScreen with stale initialStatus preserves DB completed status',
      (tester) async {
    final user = await authRepo.register(
      email: 'stale_status_tester@example.com',
      password: 'password',
      displayName: 'Stale Status Tester',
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
            initialStatus: 'not_started',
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

  testWidgets(
      'HomeScreen refreshes lesson statuses when background sync pulls remote progress',
      (tester) async {
    final user = await authRepo.register(
      email: 'sync_refresh_tester@example.com',
      password: 'password',
      displayName: 'Sync Refresh Tester',
    );
    final now = DateTime.now().toUtc().toIso8601String();
    final syncService = SyncService(
      db,
      gateway: _FakeSyncGateway(
        lessonProgressRows: [
          {
            'id': 'remote-lp-1',
            'user_id': user.id,
            'lesson_id': 'n5_01',
            'status': 'completed',
            'quiz_score': 90,
            'kaiwa_done': true,
            'client_updated_at': now,
            'updated_at': now,
            'deleted_at': null,
          },
        ],
      ),
    );
    addTearDown(syncService.dispose);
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
            syncService: syncService,
            onLoggedOut: () {},
            themeMode: ThemeMode.light,
            onToggleTheme: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Hoàn thành (0)'), findsOneWidget);
    expect(find.text('Hoàn thành'), findsNothing);

    await syncService.syncAll(user.id);
    await tester.pumpAndSettle();

    expect(find.byTooltip('Hoàn thành (1)'), findsOneWidget);
    expect(find.text('Hoàn thành'), findsOneWidget);
  });
}

class _FakeSyncGateway implements SyncGateway {
  final List<Map<String, dynamic>> lessonProgressRows;

  _FakeSyncGateway({this.lessonProgressRows = const []});

  @override
  Future<List<Map<String, dynamic>>> fetchLessonProgressDelta({
    required String userId,
    DateTime? since,
  }) async =>
      lessonProgressRows;

  @override
  Future<List<Map<String, dynamic>>> fetchSrsCardsDelta({
    required String userId,
    DateTime? since,
  }) async =>
      const [];

  @override
  Future<List<Map<String, dynamic>>> fetchItemMasteryDelta({
    required String userId,
    DateTime? since,
  }) async =>
      const [];

  @override
  Future<List<Map<String, dynamic>>> fetchUserGameStatsDelta({
    required String userId,
    DateTime? since,
  }) async =>
      const [];

  @override
  Future<void> upsertLessonProgress(List<Map<String, dynamic>> rows) async {}

  @override
  Future<void> upsertSrsCards(List<Map<String, dynamic>> rows) async {}

  @override
  Future<void> upsertItemMastery(List<Map<String, dynamic>> rows) async {}

  @override
  Future<void> upsertUserGameStats(List<Map<String, dynamic>> rows) async {}
}
