import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jp_learning_tool/core/audio/japanese_tts_service.dart';
import 'package:jp_learning_tool/core/db/app_database.dart';
import 'package:jp_learning_tool/core/settings/display_settings.dart';
import 'package:jp_learning_tool/features/curriculum/lesson_detail_screen.dart';
import 'package:jp_learning_tool/core/widgets/furigana_text.dart';
import 'package:jp_learning_tool/features/tutor/data/tutor_gateway.dart';
import 'package:jp_learning_tool/features/tutor/tutor_controller.dart';
import 'package:jp_learning_tool/features/tutor/tutor_screen.dart';
import 'package:jp_learning_tool/features/tutor/widgets/correction_card.dart';
import 'package:jp_learning_tool/repositories/curriculum_repository.dart';
import 'package:jp_learning_tool/repositories/study_repository.dart';
import 'package:jp_learning_tool/repositories/tutor_repository.dart';

class _MockTutorGateway extends Mock implements TutorGateway {}

class _FakeTutorChatRequestDto extends Fake implements TutorChatRequestDto {}

Future<void> _seedLesson(
  AppDatabase db, {
  required String id,
  required String language,
  required String level,
  required String title,
  bool withKaiwa = true,
}) async {
  await db.into(db.lessons).insert(
        LessonsCompanion.insert(
          id: id,
          language: Value(language),
          level: level,
          lessonNumber: 1,
          title: title,
          description: const Value('Làm quen trong lớp học'),
        ),
      );
  await db.into(db.vocabItems).insert(
        VocabItemsCompanion.insert(
          id: '${id}_v1',
          lessonId: id,
          word: '学生',
          reading: 'がくせい',
          meaning: 'học sinh, sinh viên',
          partOfSpeech: const Value('noun'),
          exampleJp: const Value('わたしは学生です。'),
          exampleVi: const Value('Tôi là sinh viên.'),
        ),
      );
  await db.into(db.grammarPoints).insert(
        GrammarPointsCompanion.insert(
          id: '${id}_g1',
          lessonId: id,
          pattern: 'N1はN2です',
          explanation: 'N1 là N2',
          exampleJp: const Value('わたしは学生です。'),
          exampleVi: const Value('Tôi là sinh viên.'),
        ),
      );
  if (withKaiwa) {
    await db.into(db.kaiwaLines).insert(
          KaiwaLinesCompanion.insert(
            id: '${id}_kw0',
            lessonId: id,
            lineOrder: 0,
            speakerName: 'A',
            speakerGender: 'female',
            textJp: 'はじめまして。お名前は何ですか。',
            reading: const Value('はじめまして。おなまえはなんですか。'),
            meaningVi: 'Rất vui được gặp bạn. Tên bạn là gì?',
          ),
        );
    await db.into(db.kaiwaLines).insert(
          KaiwaLinesCompanion.insert(
            id: '${id}_kw1',
            lessonId: id,
            lineOrder: 1,
            speakerName: 'B',
            speakerGender: 'male',
            textJp: 'わたしは学生です。',
            reading: const Value('わたしはがくせいです。'),
            meaningVi: 'Tôi là sinh viên.',
          ),
        );
  }
}

Widget _wrapApp(Widget child, DisplaySettingsController settings) {
  return DisplaySettingsScope(
    controller: settings,
    child: MaterialApp(home: child),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(_FakeTutorChatRequestDto());
  });

  late AppDatabase db;
  late CurriculumRepository curriculumRepo;
  late StudyRepository studyRepo;
  late TutorRepository tutorRepo;
  late DisplaySettingsController displaySettings;
  late _MockTutorGateway mockGateway;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    curriculumRepo = CurriculumRepository(db);
    studyRepo = StudyRepository(db);
    tutorRepo = TutorRepository(db);
    displaySettings = DisplaySettingsController();
    await displaySettings.load();
    mockGateway = _MockTutorGateway();

    await db.into(db.users).insert(
          UsersCompanion.insert(
            id: 'u1',
            email: 'u1@example.com',
            displayName: 'Tester',
          ),
        );

    JapaneseTtsService.instance.speakerOverride = null;
    JapaneseTtsService.instance.genderSpeakerOverride = null;
    JapaneseTtsService.instance.languageSpeakerOverride = null;
  });

  tearDown(() async {
    JapaneseTtsService.instance.speakerOverride = null;
    JapaneseTtsService.instance.genderSpeakerOverride = null;
    JapaneseTtsService.instance.languageSpeakerOverride = null;
    await db.close();
  });

  group('REQ-08: TUTOR_ENABLED feature flag on LessonDetailScreen', () {
    testWidgets('shows button for ja N5 when tutorEnabled is true',
        (tester) async {
      await _seedLesson(
        db,
        id: 'ja_n5_01',
        language: 'ja',
        level: 'N5',
        title: 'Bài 1 N5',
      );

      await tester.pumpWidget(
        _wrapApp(
          LessonDetailScreen(
            userId: 'u1',
            lessonId: 'ja_n5_01',
            initialStatus: 'not_started',
            curriculumRepository: curriculumRepo,
            studyRepository: studyRepo,
            tutorEnabled: true,
            tutorRepository: tutorRepo,
            tutorGateway: mockGateway,
          ),
          displaySettings,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('AI Tutor'), findsOneWidget);
    });

    testWidgets('shows button for ja N4 when tutorEnabled is true',
        (tester) async {
      await _seedLesson(
        db,
        id: 'ja_n4_01',
        language: 'ja',
        level: 'N4',
        title: 'Bài 1 N4',
      );

      await tester.pumpWidget(
        _wrapApp(
          LessonDetailScreen(
            userId: 'u1',
            lessonId: 'ja_n4_01',
            initialStatus: 'not_started',
            curriculumRepository: curriculumRepo,
            studyRepository: studyRepo,
            tutorEnabled: true,
            tutorRepository: tutorRepo,
          ),
          displaySettings,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('AI Tutor'), findsOneWidget);
    });

    testWidgets('hides button for ja N5 when tutorEnabled is false',
        (tester) async {
      await _seedLesson(
        db,
        id: 'ja_n5_01',
        language: 'ja',
        level: 'N5',
        title: 'Bài 1 N5',
      );

      await tester.pumpWidget(
        _wrapApp(
          LessonDetailScreen(
            userId: 'u1',
            lessonId: 'ja_n5_01',
            initialStatus: 'not_started',
            curriculumRepository: curriculumRepo,
            studyRepository: studyRepo,
            tutorEnabled: false,
            tutorRepository: tutorRepo,
          ),
          displaySettings,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('AI Tutor'), findsNothing);
    });

    testWidgets('hides button for en B1 even when tutorEnabled is true',
        (tester) async {
      await _seedLesson(
        db,
        id: 'en_b1_01',
        language: 'en',
        level: 'B1',
        title: 'Lesson 1 B1',
      );

      await tester.pumpWidget(
        _wrapApp(
          LessonDetailScreen(
            userId: 'u1',
            lessonId: 'en_b1_01',
            initialStatus: 'not_started',
            curriculumRepository: curriculumRepo,
            studyRepository: studyRepo,
            tutorEnabled: true,
            tutorRepository: tutorRepo,
          ),
          displaySettings,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('AI Tutor'), findsNothing);
    });
  });

  group('REQ-09, REQ-09a, REQ-10, REQ-10a: TutorController & TutorScreen', () {
    test(
        'defaults learner to 2nd speaker, speaks partner opening with speakWithGender, handles lookup/script/AI/reset and telemetry',
        () async {
      await _seedLesson(
        db,
        id: 'ja_n5_01',
        language: 'ja',
        level: 'N5',
        title: 'Bài 1',
      );
      final lessonData = (await curriculumRepo.getLessonDetail('ja_n5_01'))!;

      final genderSpoken = <({String text, String gender})>[];
      final plainSpoken = <String>[];
      JapaneseTtsService.instance.genderSpeakerOverride = (text, gender) async {
        genderSpoken.add((text: text, gender: gender));
      };
      JapaneseTtsService.instance.speakerOverride = (text) async {
        plainSpoken.add(text);
      };

      final logs = <String>[];
      final oldDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null) logs.add(message);
      };

      try {
        when(() => mockGateway.sendTurn(any())).thenAnswer(
          (_) async => const TutorChatResponseDto(
            replyJa: 'そうですか。がくせいですね。',
            reading: 'そうですか。がくせいですね。',
            translationVi: 'Vậy à. Bạn là học sinh nhỉ.',
            corrections: [
              TutorCorrectionDto(
                wrong: 'わたしが学生です',
                right: 'わたしは学生です',
                explanationVi: 'Dùng trợ từ は cho chủ đề.',
              ),
            ],
            usage: TutorUsageDto(inputTokens: 1120, outputTokens: 120),
          ),
        );

        final controller = TutorController(
          userId: 'u1',
          lessonData: lessonData,
          tutorRepository: tutorRepo,
          tutorGateway: mockGateway,
        );
        addTearDown(controller.dispose);

        await controller.loadOrStart();
        expect(controller.learnerSpeaker, 'B');
        expect(controller.isFreeMode, isFalse);
        expect(controller.turns, hasLength(1));
        expect(controller.turns.first.source, 'script');
        expect(genderSpoken, hasLength(1));
        expect(genderSpoken.first.gender, 'female');

        // 1. Local lookup (0 AI calls)
        await controller.sendText('学生 nghĩa là gì');
        expect(controller.turns.last.source, 'lookup');
        expect(plainSpoken.last, contains('学生'));
        verifyNever(() => mockGateway.sendTurn(any()));

        // 2. Script match -> advances cursor -> enters free mode
        await controller.sendText('わたしは学生です。');
        expect(controller.turns.last.source, 'script');
        expect(controller.isFreeMode, isTrue);
        expect(genderSpoken, hasLength(2));
        verifyNever(() => mockGateway.sendTurn(any()));

        // 3. Free-form AI turn -> saves tokens & corrections
        await controller.sendText('わたしが学生です');
        final aiTurn = controller.turns.last;
        expect(aiTurn.source, 'ai');
        expect(aiTurn.inputTokens, 1120);
        expect(aiTurn.outputTokens, 120);
        expect(TutorController.parseCorrections(aiTurn.correctionsJson),
            hasLength(1));
        expect(plainSpoken.last, 'そうですか。がくせいですね。');

        // Telemetry logged without sensitive utterance text
        expect(
          logs.any((l) => l.contains('[TutorTelemetry]') && l.contains('route=ai')),
          isTrue,
        );
        expect(
          logs.any((l) => l.contains('わたしが学生です')),
          isFalse,
        );

        // 4. Reset conversation ("Bắt đầu lại")
        await controller.resetConversation();
        expect(controller.session?.scenarioCursor, 0);
        expect(controller.isFreeMode, isFalse);
        expect(controller.turns, hasLength(1));
      } finally {
        debugPrint = oldDebugPrint;
      }
    });

    test('lesson without KaiwaLines starts immediately in free mode', () async {
      await _seedLesson(
        db,
        id: 'ja_n5_free',
        language: 'ja',
        level: 'N5',
        title: 'Bài tự do',
        withKaiwa: false,
      );
      final lessonData =
          (await curriculumRepo.getLessonDetail('ja_n5_free'))!;

      final controller = TutorController(
        userId: 'u1',
        lessonData: lessonData,
        tutorRepository: tutorRepo,
        tutorGateway: mockGateway,
      );
      addTearDown(controller.dispose);

      await controller.loadOrStart();
      expect(controller.isFreeMode, isTrue);
      expect(controller.turns, isEmpty);
    });

    testWidgets(
        'renders Tutor (AI) badge, CorrectionCard, and retries failed turn reusing client_turn_id',
        (tester) async {
      await _seedLesson(
        db,
        id: 'ja_n5_01',
        language: 'ja',
        level: 'N5',
        title: 'Bài 1',
        withKaiwa: false,
      );
      final lessonData = (await curriculumRepo.getLessonDetail('ja_n5_01'))!;
      JapaneseTtsService.instance.speakerOverride = (_) async {};

      final capturedTurnIds = <String>[];
      var callCount = 0;
      when(() => mockGateway.sendTurn(any())).thenAnswer((invocation) async {
        final req =
            invocation.positionalArguments.first as TutorChatRequestDto;
        capturedTurnIds.add(req.clientTurnId);
        callCount++;
        if (callCount == 1) {
          throw const TutorGatewayException(
            code: 'upstream_invalid',
            statusCode: 502,
            messageVi: 'AI trả về dữ liệu không hợp lệ. Vui lòng thử lại.',
          );
        }
        return const TutorChatResponseDto(
          replyJa: '元気ですか。',
          reading: 'げんきですか。',
          translationVi: 'Bạn có khỏe không?',
          corrections: [
            TutorCorrectionDto(
              wrong: 'わたしがいきます',
              right: 'わたしはいきます',
              explanationVi: 'Dùng は thay cho が.',
            ),
          ],
        );
      });

      await tester.pumpWidget(
        _wrapApp(
          TutorScreen(
            userId: 'u1',
            lessonData: lessonData,
            tutorRepository: tutorRepo,
            tutorGateway: mockGateway,
          ),
          displaySettings,
        ),
      );
      await tester.pumpAndSettle();

      // Mode chip shows Tự do for lesson without kaiwa
      expect(find.text('Tự do'), findsOneWidget);

      // Send free-form text -> fails with 502
      await tester.enterText(find.byType(TextField), 'こんにちは');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      expect(
        find.text('AI trả về dữ liệu không hợp lệ. Vui lòng thử lại.'),
        findsOneWidget,
      );
      expect(find.text('Thử lại'), findsOneWidget);

      // Tap retry -> succeeds with same client_turn_id
      await tester.tap(find.text('Thử lại'));
      await tester.pumpAndSettle();

      expect(capturedTurnIds, hasLength(2));
      expect(capturedTurnIds[0], capturedTurnIds[1]);
      expect(find.text('Tutor (AI)'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is FuriganaText && w.text == '元気ですか。',
        ),
        findsOneWidget,
      );
      expect(find.text('げんきですか。'), findsOneWidget);
      expect(find.text('Bạn có khỏe không?'), findsOneWidget);
      expect(find.byType(CorrectionCard), findsOneWidget);
    });

    testWidgets(
        'hides CorrectionCard when corrections is empty and handles 401 relogin',
        (tester) async {
      await _seedLesson(
        db,
        id: 'ja_n5_01',
        language: 'ja',
        level: 'N5',
        title: 'Bài 1',
        withKaiwa: false,
      );
      final lessonData = (await curriculumRepo.getLessonDetail('ja_n5_01'))!;
      JapaneseTtsService.instance.speakerOverride = (_) async {};

      var callCount = 0;
      when(() => mockGateway.sendTurn(any())).thenAnswer((_) async {
        callCount++;
        if (callCount == 1) {
          return const TutorChatResponseDto(
            replyJa: 'いいですね！',
            reading: 'いいですね！',
            translationVi: 'Tuyệt vời!',
            corrections: [],
          );
        }
        throw const TutorGatewayException(
          code: 'unauthorized',
          statusCode: 401,
          messageVi: 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
        );
      });

      await tester.pumpWidget(
        _wrapApp(
          TutorScreen(
            userId: 'u1',
            lessonData: lessonData,
            tutorRepository: tutorRepo,
            tutorGateway: mockGateway,
          ),
          displaySettings,
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'おはよう');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Tutor (AI)'), findsOneWidget);
      expect(find.byType(CorrectionCard), findsNothing);

      // Next turn triggers 401
      await tester.enterText(find.byType(TextField), 'すみません');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại để hỏi AI.',
        ),
        findsOneWidget,
      );
      expect(find.text('Thử lại'), findsNothing);
    });

    test('offline mode (null gateway) still allows lookup/script without crash',
        () async {
      await _seedLesson(
        db,
        id: 'ja_n5_01',
        language: 'ja',
        level: 'N5',
        title: 'Bài 1',
      );
      final lessonData = (await curriculumRepo.getLessonDetail('ja_n5_01'))!;
      // No TTS override -> JapaneseTtsService returns false cleanly in test VM
      final controller = TutorController(
        userId: 'u1',
        lessonData: lessonData,
        tutorRepository: tutorRepo,
        tutorGateway: null,
      );
      addTearDown(controller.dispose);

      await controller.loadOrStart();
      expect(controller.ttsNotice, isNotNull);

      await controller.sendText('学生 nghĩa là gì');
      expect(controller.turns.last.source, 'lookup');

      await controller.sendText('これはテストです');
      expect(controller.turns.last.source, 'error');
      expect(controller.canRetry(controller.turns.last.id), isTrue);
    });

    test('speakTurn clears ttsNotice and notifies listeners when TTS succeeds',
        () async {
      await _seedLesson(
        db,
        id: 'ja_n5_01',
        language: 'ja',
        level: 'N5',
        title: 'Bài 1',
      );
      final lessonData = (await curriculumRepo.getLessonDetail('ja_n5_01'))!;

      final controller = TutorController(
        userId: 'u1',
        lessonData: lessonData,
        tutorRepository: tutorRepo,
        tutorGateway: null,
      );
      addTearDown(controller.dispose);

      await controller.loadOrStart();
      expect(controller.ttsNotice, isNotNull);

      var notifiedWithClearedNotice = false;
      controller.addListener(() {
        if (controller.ttsNotice == null) {
          notifiedWithClearedNotice = true;
        }
      });

      JapaneseTtsService.instance.genderSpeakerOverride = (_, _) async {};
      await controller.speakTurn(controller.turns.first);
      expect(controller.ttsNotice, isNull);
      expect(notifiedWithClearedNotice, isTrue);
    });

    test('disposed controller skips TTS playback after async loadOrStart',
        () async {
      await _seedLesson(
        db,
        id: 'ja_n5_01',
        language: 'ja',
        level: 'N5',
        title: 'Bài 1',
      );
      final lessonData = (await curriculumRepo.getLessonDetail('ja_n5_01'))!;

      var spokenCount = 0;
      JapaneseTtsService.instance.genderSpeakerOverride = (_, _) async {
        spokenCount++;
      };

      final controller = TutorController(
        userId: 'u1',
        lessonData: lessonData,
        tutorRepository: tutorRepo,
        tutorGateway: null,
      );

      final loadFuture = controller.loadOrStart();
      controller.dispose();
      await loadFuture;

      expect(spokenCount, 0);
    });
  });
}
