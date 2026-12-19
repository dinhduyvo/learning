import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jp_learning_tool/core/db/app_database.dart';
import 'package:jp_learning_tool/core/db/seed_loader.dart';
import 'package:jp_learning_tool/core/session/session_service.dart';
import 'package:jp_learning_tool/core/settings/display_settings.dart';
import 'package:jp_learning_tool/features/curriculum/course_onboarding_screen.dart';
import 'package:jp_learning_tool/features/curriculum/home_screen.dart';
import 'package:jp_learning_tool/main.dart';
import 'package:jp_learning_tool/repositories/auth_repository.dart';
import 'package:jp_learning_tool/repositories/curriculum_repository.dart';
import 'package:jp_learning_tool/repositories/study_repository.dart';

import 'helpers/fake_auth_gateway.dart';

class _FailingCurriculumRepository extends CurriculumRepository {
  _FailingCurriculumRepository(super.db);

  @override
  Future<List<Lesson>> getAllLessons() async {
    throw Exception('db read error');
  }
}

class _FailingSaveAuthRepository extends AuthRepository {
  _FailingSaveAuthRepository(super.db, super.session)
      : super(gateway: FakeAuthGateway());

  @override
  Future<User> completeCourseOnboarding(String userId, String level) async {
    throw Exception('save failed');
  }
}

void main() {
  late AppDatabase db;
  late SessionService session;
  late AuthRepository authRepo;
  late CurriculumRepository curriculumRepo;
  late StudyRepository studyRepo;
  late DisplaySettingsController displaySettings;

  Future<Map<String, String>> loadAllSeedJsons() async {
    return {
      'seed_version:ja_n5':
          await File('assets/data/curriculum_ja_n5.json').readAsString(),
      'seed_version:ja_n4':
          await File('assets/data/curriculum_ja_n4.json').readAsString(),
      'seed_version:en_b1':
          await File('assets/data/curriculum_en_b1.json').readAsString(),
      'seed_version:en_b2':
          await File('assets/data/curriculum_en_b2.json').readAsString(),
    };
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    await SeedLoader(db).seedFromJsonStrings(await loadAllSeedJsons());

    session = SessionService();
    authRepo = AuthRepository(db, session, gateway: FakeAuthGateway());
    curriculumRepo = CurriculumRepository(db);
    studyRepo = StudyRepository(db);
    displaySettings = DisplaySettingsController();
    await displaySettings.load();
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildApp({User? initialUser, bool initialNeedsOnboarding = false}) {
    return JpLearningApp(
      initialUser: initialUser,
      initialNeedsOnboarding: initialNeedsOnboarding,
      authRepository: authRepo,
      curriculumRepository: curriculumRepo,
      studyRepository: studyRepo,
      displaySettings: displaySettings,
    );
  }

  testWidgets(
      'REQ-01 & REQ-02: Registering shows CourseOnboardingScreen, selecting CEFR B1 persists and opens HomeScreen on B1',
      (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    // Switch to Register tab on AuthScreen.
    await tester.tap(find.text('Đăng ký'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Email'),
      'newlearner@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Mật khẩu'),
      'secret123',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Tên hiển thị'),
      'New Learner',
    );

    await tester.tap(find.text('Tạo hồ sơ học tập'));
    await tester.pumpAndSettle();

    // REQ-01: CourseOnboardingScreen is displayed with grouped courses.
    expect(find.byType(CourseOnboardingScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
    expect(find.text('Tiếng Nhật'), findsOneWidget);
    expect(find.text('Tiếng Anh'), findsOneWidget);
    expect(find.text('JLPT N5'), findsOneWidget);
    expect(find.text('JLPT N4'), findsOneWidget);
    expect(find.text('CEFR B1'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('CEFR B2'), 200);
    expect(find.text('CEFR B2'), findsOneWidget);
    expect(find.textContaining('Mục tiêu'), findsNothing);

    final currentUser = await authRepo.getCurrentUser();
    expect(currentUser, isNotNull);
    expect(await authRepo.needsCourseOnboarding(currentUser!.id), isTrue);

    // CTA is disabled until a course is selected.
    final ctaBefore = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Bắt đầu học'),
    );
    expect(ctaBefore.onPressed, isNull);

    // REQ-02: Select CEFR B1 and confirm.
    await tester.tap(find.text('CEFR B1'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bắt đầu học'));
    await tester.pumpAndSettle();

    expect(find.byType(CourseOnboardingScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('CEFR B1'), findsWidgets);

    final updatedUser = await authRepo.getCurrentUser();
    expect(updatedUser?.targetLevel, 'B1');
    expect(await authRepo.needsCourseOnboarding(currentUser.id), isFalse);
  });

  testWidgets(
      'REQ-03: App restart while needsCourseOnboarding is true resumes at CourseOnboardingScreen',
      (tester) async {
    final user = await authRepo.register(
      email: 'pendinguser@example.com',
      password: 'password123',
      displayName: 'Pending User',
    );
    expect(await authRepo.needsCourseOnboarding(user.id), isTrue);

    final restoredUser = await authRepo.getCurrentUser();
    final initialNeedsOnboarding = restoredUser != null &&
        await authRepo.needsCourseOnboarding(restoredUser.id);

    await tester.pumpWidget(
      buildApp(
        initialUser: restoredUser,
        initialNeedsOnboarding: initialNeedsOnboarding,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CourseOnboardingScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
  });

  testWidgets(
      'REQ-04: Existing user logging in bypasses CourseOnboardingScreen and opens HomeScreen',
      (tester) async {
    final user = await authRepo.register(
      email: 'existinguser@example.com',
      password: 'password123',
      displayName: 'Existing User',
    );
    await authRepo.completeCourseOnboarding(user.id, 'N4');
    await authRepo.logout();

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Email'),
      'existinguser@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Mật khẩu'),
      'password123',
    );

    await tester.tap(find.text('Bắt đầu học ngay'));
    await tester.pumpAndSettle();

    expect(find.byType(CourseOnboardingScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('JLPT N4'), findsWidgets);
  });

  testWidgets(
      'Error handling: shows load error with retry and surfaces save error',
      (tester) async {
    final user = await authRepo.register(
      email: 'erruser@example.com',
      password: 'password123',
      displayName: 'Error User',
    );

    // 1. Load failure
    await tester.pumpWidget(
      MaterialApp(
        home: CourseOnboardingScreen(
          user: user,
          authRepository: authRepo,
          curriculumRepository: _FailingCurriculumRepository(db),
          onCompleted: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Không thể tải danh sách khóa học'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);

    // 2. Save failure
    await tester.pumpWidget(
      MaterialApp(
        home: CourseOnboardingScreen(
          key: const ValueKey('save-error-screen'),
          user: user,
          authRepository: _FailingSaveAuthRepository(db, session),
          curriculumRepository: curriculumRepo,
          onCompleted: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('JLPT N5'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bắt đầu học'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Không thể lưu khóa học đã chọn'), findsOneWidget);
  });
}
