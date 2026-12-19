import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jp_learning_tool/core/audio/japanese_tts_service.dart';
import 'package:jp_learning_tool/core/db/app_database.dart';
import 'package:jp_learning_tool/core/db/seed_loader.dart';
import 'package:jp_learning_tool/core/session/session_service.dart';
import 'package:jp_learning_tool/core/settings/display_settings.dart';
import 'package:jp_learning_tool/core/theme/app_theme.dart';
import 'package:jp_learning_tool/core/widgets/japanese_audio_button.dart';
import 'package:jp_learning_tool/features/curriculum/home_screen.dart';
import 'package:jp_learning_tool/features/curriculum/lesson_detail_screen.dart';
import 'package:jp_learning_tool/features/curriculum/widgets/kaiwa_sheet.dart';
import 'package:jp_learning_tool/features/curriculum/widgets/kanji_detail_sheet.dart';
import 'package:jp_learning_tool/features/curriculum/widgets/kanji_flashcard_sheet.dart';
import 'package:jp_learning_tool/features/curriculum/widgets/vocab_detail_sheet.dart';
import 'package:jp_learning_tool/features/curriculum/widgets/vocab_flashcard_sheet.dart';
import 'package:jp_learning_tool/main.dart';
import 'package:jp_learning_tool/repositories/auth_repository.dart';
import 'package:jp_learning_tool/repositories/curriculum_repository.dart';
import 'package:jp_learning_tool/repositories/study_repository.dart';

import 'helpers/fake_auth_gateway.dart';

class _ToggleableFailCurriculumRepo extends CurriculumRepository {
  bool shouldFail = true;
  _ToggleableFailCurriculumRepo(super.db);

  @override
  Future<List<Lesson>> getAllLessons() async {
    if (shouldFail) throw Exception('Simulated DB load failure');
    return super.getAllLessons();
  }

  @override
  Future<LessonDetailData?> getLessonDetail(String lessonId) async {
    if (shouldFail) throw Exception('Simulated lesson load failure');
    return super.getLessonDetail(lessonId);
  }
}

class _CountingStudyRepo extends StudyRepository {
  int recordSrsCalls = 0;
  Completer<void>? pendingSrs;
  bool shouldThrowOnSrs = false;

  _CountingStudyRepo(super.db);

  @override
  Future<void> recordSrsReview({
    required String userId,
    required String itemType,
    required String itemId,
    required int quality,
  }) async {
    recordSrsCalls++;
    if (pendingSrs != null) {
      await pendingSrs!.future;
    }
    if (shouldThrowOnSrs) {
      throw Exception('SRS write failed');
    }
    return super.recordSrsReview(
      userId: userId,
      itemType: itemType,
      itemId: itemId,
      quality: quality,
    );
  }
}

void main() {
  late AppDatabase db;
  late AuthRepository authRepo;
  late CurriculumRepository curriculumRepo;
  late StudyRepository studyRepo;
  late DisplaySettingsController displaySettings;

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
    displaySettings = DisplaySettingsController();
    await displaySettings.load();
  });

  tearDown(() async {
    JapaneseTtsService.instance.speakerOverride = null;
    JapaneseTtsService.instance.languageSpeakerOverride = null;
    JapaneseTtsService.instance.genderSpeakerOverride = null;
    await db.close();
  });

  group('REQ-01: Empty study lists render gracefully', () {
    testWidgets('VocabFlashcardSheet([]) shows empty state without crashing',
        (tester) async {
      await tester.pumpWidget(
        DisplaySettingsScope(
          controller: displaySettings,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: VocabFlashcardSheet(
                userId: 'u1',
                lessonTitle: 'Bài 1',
                vocab: const [],
                studyRepository: studyRepo,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Chưa có từ vựng để ôn tập'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('KanjiFlashcardSheet([]) shows empty state without crashing',
        (tester) async {
      await tester.pumpWidget(
        DisplaySettingsScope(
          controller: displaySettings,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: KanjiFlashcardSheet(
                userId: 'u1',
                lessonTitle: 'Bài 1',
                kanji: const [],
                studyRepository: studyRepo,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Chưa có chữ Kanji để ôn tập'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('KaiwaSheet(lines: []) shows empty state without crashing',
        (tester) async {
      await tester.pumpWidget(
        DisplaySettingsScope(
          controller: displaySettings,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: KaiwaSheet(
                lessonTitle: 'Bài 1',
                lines: [],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Chưa có hội thoại cho bài học này'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('REQ-02: DB load failure & retry recovery', () {
    testWidgets('HomeScreen shows error + Retry and recovers when retried',
        (tester) async {
      final user = await authRepo.register(
        email: 'home_err_user@example.com',
        password: 'password123',
        displayName: 'Tester',
      );
      final failingRepo = _ToggleableFailCurriculumRepo(db);

      await tester.pumpWidget(
        DisplaySettingsScope(
          controller: displaySettings,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: HomeScreen(
              user: user,
              authRepository: authRepo,
              curriculumRepository: failingRepo,
              studyRepository: studyRepo,
              themeMode: ThemeMode.light,
              onToggleTheme: () {},
              onLoggedOut: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Không thể tải dữ liệu bài học. Vui lòng thử lại.'),
        findsOneWidget,
      );
      expect(find.text('Thử lại'), findsOneWidget);

      failingRepo.shouldFail = false;
      await tester.tap(find.text('Thử lại'));
      await tester.pumpAndSettle();

      expect(find.text('Thử lại'), findsNothing);
      expect(
        find.text('Không thể tải dữ liệu bài học. Vui lòng thử lại.'),
        findsNothing,
      );
      expect(find.textContaining('0 / 25'), findsOneWidget);
    });

    testWidgets(
        'LessonDetailScreen shows error + Retry and recovers when retried',
        (tester) async {
      final user = await authRepo.register(
        email: 'lesson_err_user@example.com',
        password: 'password123',
        displayName: 'Tester',
      );
      final failingRepo = _ToggleableFailCurriculumRepo(db);

      await tester.pumpWidget(
        DisplaySettingsScope(
          controller: displaySettings,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: LessonDetailScreen(
              userId: user.id,
              lessonId: 'n5_01',
              initialStatus: 'not_started',
              curriculumRepository: failingRepo,
              studyRepository: studyRepo,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Không thể tải nội dung bài học. Vui lòng thử lại.'),
        findsOneWidget,
      );
      expect(find.text('Thử lại'), findsOneWidget);

      failingRepo.shouldFail = false;
      await tester.tap(find.text('Thử lại'));
      await tester.pumpAndSettle();

      expect(find.text('Thử lại'), findsNothing);
      expect(find.text('Từ vựng'), findsOneWidget);
    });
  });

  group('REQ-03 & REQ-03a: Write locks, rollback, and SnackBar', () {
    testWidgets(
        'VocabFlashcardSheet ignores double-tap SRS while in flight and rolls back favorite on error',
        (tester) async {
      final user = await authRepo.register(
        email: 'srs_lock_user@example.com',
        password: 'password123',
        displayName: 'Tester',
      );
      final detail = await curriculumRepo.getLessonDetail('n5_01');
      final countingRepo = _CountingStudyRepo(db);
      countingRepo.pendingSrs = Completer<void>();

      await tester.pumpWidget(
        DisplaySettingsScope(
          controller: displaySettings,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: VocabFlashcardSheet(
                userId: user.id,
                lessonTitle: detail!.lesson.title,
                vocab: detail.vocab.take(2).toList(),
                studyRepository: countingRepo,
                onToggleFavorite: (_, _) async {
                  throw Exception('Favorite write failed');
                },
              ),
            ),
          ),
        ),
      );

      // Tap favorite -> should revert to outline icon and show SnackBar
      await tester.tap(find.byIcon(Icons.favorite_border_rounded));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);
      expect(
        find.text('Không thể cập nhật yêu thích. Vui lòng thử lại.'),
        findsOneWidget,
      );

      // Flip card before rating (REQ-10 flip-gated SRS)
      await tester.tap(find.text('Chạm để lật thẻ'));
      await tester.pumpAndSettle();

      // Double-tap SRS "Đã thuộc" while pending -> only 1 call
      await tester.tap(find.text('Đã thuộc'));
      await tester.pump();
      await tester.tap(find.text('Đã thuộc'));
      await tester.pump();
      expect(countingRepo.recordSrsCalls, 1);

      countingRepo.pendingSrs!.complete();
      await tester.pumpAndSettle();
      expect(find.text('2 / 2'), findsOneWidget);
    });

    testWidgets('VocabDetailSheet shows SnackBar when mastery write fails',
        (tester) async {
      final detail = await curriculumRepo.getLessonDetail('n5_01');
      final item = detail!.vocab.first;

      await tester.pumpWidget(
        DisplaySettingsScope(
          controller: displaySettings,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: VocabDetailSheet(
                lessonTitle: detail.lesson.title,
                item: item,
                isMastered: false,
                onSetMastered: (_) async {
                  throw Exception('Mastery failed');
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Đã thuộc'));
      await tester.pumpAndSettle();

      expect(
        find.text('Không thể cập nhật tiến độ. Vui lòng thử lại.'),
        findsOneWidget,
      );
      expect(find.byType(VocabDetailSheet), findsOneWidget);
    });
  });

  group('REQ-04 & REQ-04a: TTS playing state and error SnackBar', () {
    testWidgets(
        'JapaneseAudioButton shows playing indicator while speaking and SnackBar on error',
        (tester) async {
      final completer = Completer<void>();
      JapaneseTtsService.instance.speakerOverride = (_) => completer.future;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: JapaneseAudioButton(text: 'こんにちは'),
          ),
        ),
      );

      await tester.tap(find.byType(JapaneseAudioButton));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete();
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);

      // Now simulate TTS failure
      JapaneseTtsService.instance.speakerOverride = (_) async {
        throw Exception('No voice pack');
      };
      await tester.tap(find.byType(JapaneseAudioButton));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Không thể phát âm thanh. Vui lòng kiểm tra gói giọng đọc TTS trên thiết bị.',
        ),
        findsOneWidget,
      );
    });

    testWidgets(
        'KaiwaSheet stops playback cleanly and shows SnackBar on TTS failure',
        (tester) async {
      final detail = await curriculumRepo.getLessonDetail('n5_01');
      JapaneseTtsService.instance.genderSpeakerOverride = (_, _) async {
        throw Exception('TTS unavailable');
      };

      await tester.pumpWidget(
        DisplaySettingsScope(
          controller: displaySettings,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: KaiwaSheet(
                lessonTitle: detail!.lesson.title,
                lines: detail.kaiwa,
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Nghe tất cả'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Không thể phát âm thanh. Vui lòng kiểm tra gói giọng đọc TTS trên thiết bị.',
        ),
        findsOneWidget,
      );
      expect(find.text('Nghe tất cả'), findsOneWidget);
    });
  });

  group('REQ-04b: Async Kanji example loading & error fallback', () {
    testWidgets(
        'KanjiDetailSheet shows loading indicator while extra examples load and error+Retry on failure',
        (tester) async {
      final detail = await curriculumRepo.getLessonDetail('n5_01');
      final kanji = detail!.kanji.first;
      var completer = Completer<List<VocabItem>>();

      await tester.pumpWidget(
        DisplaySettingsScope(
          controller: displaySettings,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: KanjiDetailSheet(
                lessonTitle: detail.lesson.title,
                kanji: kanji,
                lessonVocab: const [],
                lessonKaiwa: const [],
                loadExtraVocabExamples: (_) => completer.future,
                isMastered: false,
                onSetMastered: (_) async {},
                onPracticeWriting: () {},
              ),
            ),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.completeError(Exception('Query failed'));
      await tester.pumpAndSettle();

      expect(find.text('Không thể tải thêm ví dụ.'), findsOneWidget);
      expect(find.text('Thử lại'), findsOneWidget);
    });
  });

  group('REQ-05: Theme toggle from system Dark & persistence', () {
    testWidgets(
        'Single tap from system Dark switches to Light immediately and persists',
        (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(
          tester.platformDispatcher.clearPlatformBrightnessTestValue);

      await tester.pumpWidget(
        JpLearningApp(
          initialUser: null,
          authRepository: authRepo,
          curriculumRepository: curriculumRepo,
          studyRepository: studyRepo,
          displaySettings: displaySettings,
          initialThemeMode: ThemeMode.system,
        ),
      );
      await tester.pumpAndSettle();

      // Verify initially dark
      final initialApp =
          tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(initialApp.themeMode, ThemeMode.system);

      // Tap theme toggle once
      await tester.tap(find.byTooltip('Chế độ sáng'));
      await tester.pumpAndSettle();

      final updatedApp =
          tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(updatedApp.themeMode, ThemeMode.light);

      // Verify persisted across restart
      final reloaded = await loadSavedThemeMode();
      expect(reloaded, ThemeMode.light);
    });
  });
}
