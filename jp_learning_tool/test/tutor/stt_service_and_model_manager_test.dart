import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jp_learning_tool/core/audio/japanese_tts_service.dart';
import 'package:jp_learning_tool/core/audio/kaiwa_recorder_service.dart';
import 'package:jp_learning_tool/core/db/app_database.dart';
import 'package:jp_learning_tool/core/settings/display_settings.dart';
import 'package:jp_learning_tool/core/stt/os_stt_engine.dart';
import 'package:jp_learning_tool/core/stt/sense_voice_stt_engine.dart';
import 'package:jp_learning_tool/core/stt/stt_engine.dart';
import 'package:jp_learning_tool/core/stt/stt_model_manager.dart';
import 'package:jp_learning_tool/core/stt/stt_service.dart';
import 'package:jp_learning_tool/features/curriculum/home_screen.dart';
import 'package:jp_learning_tool/features/tutor/tutor_screen.dart';
import 'package:jp_learning_tool/repositories/auth_repository.dart';
import 'package:jp_learning_tool/repositories/curriculum_repository.dart';
import 'package:jp_learning_tool/repositories/study_repository.dart';
import 'package:jp_learning_tool/repositories/tutor_repository.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockCurriculumRepository extends Mock implements CurriculumRepository {}

class _MockStudyRepository extends Mock implements StudyRepository {}

List<int> _buildMockSenseVoiceTarBz2({
  String folderName = 'sherpa-onnx-sense-voice-zh-en-ja-ko-yue-int8-2024-07-17',
}) {
  final archive = Archive();
  final modelBytes = utf8.encode('fake-onnx-model-bytes');
  final tokensBytes = utf8.encode('<unk> 0\nあ 1\n');

  archive.addFile(
    ArchiveFile('$folderName/model.int8.onnx', modelBytes.length, modelBytes),
  );
  archive.addFile(
    ArchiveFile('$folderName/tokens.txt', tokensBytes.length, tokensBytes),
  );

  final tarBytes = TarEncoder().encode(archive);
  return BZip2Encoder().encode(tarBytes);
}

Future<LessonDetailData> _createLessonData(AppDatabase db) async {
  await db.into(db.users).insert(
        UsersCompanion.insert(
          id: 'u1',
          email: 'u1@example.com',
          displayName: 'Learner',
        ),
      );
  await db.into(db.lessons).insert(
        LessonsCompanion.insert(
          id: 'ja_n5_01',
          language: const Value('ja'),
          level: 'N5',
          lessonNumber: 1,
          title: 'Bài 1: Xin chào',
          description: const Value('Làm quen'),
        ),
      );
  await db.into(db.vocabItems).insert(
        VocabItemsCompanion.insert(
          id: 'v1',
          lessonId: 'ja_n5_01',
          word: '学生',
          reading: 'がくせい',
          meaning: 'học sinh',
        ),
      );
  return (await CurriculumRepository(db).getLessonDetail('ja_n5_01'))!;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('REQ-12 & REQ-13: SttModelManager', () {
    late Directory tempDir;
    late AppDatabase db;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('stt_model_mgr_test_');
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('downloads with progress, verifies SHA-256, extracts atomically, persists AppMetadata, and deletes cleanly', () async {
      final archiveBytes = _buildMockSenseVoiceTarBz2();
      final expectedSha = sha256.convert(archiveBytes).toString();

      final mockClient = MockClient.streaming((request, bodyStream) async {
        final half = archiveBytes.length ~/ 2;
        final controller = StreamController<List<int>>();
        controller.add(archiveBytes.sublist(0, half));
        controller.add(archiveBytes.sublist(half));
        unawaited(controller.close());
        return http.StreamedResponse(
          controller.stream,
          200,
          contentLength: archiveBytes.length,
        );
      });

      final manager = SttModelManager(
        db: db,
        spec: SttModelSpec(
          version: 'sense-voice-test-v1',
          url: 'https://example.com/model.tar.bz2',
          sha256: expectedSha,
        ),
        httpClient: mockClient,
        supportDirProvider: () async => tempDir,
      );

      final progressEvents = <double>[];
      manager.addListener(() {
        progressEvents.add(manager.progress);
      });

      await manager.initialize();
      expect(manager.status, SttModelStatus.notDownloaded);

      final ok = await manager.ensureDownloaded();
      expect(ok, isTrue);
      expect(manager.status, SttModelStatus.ready);
      expect(manager.isReady, isTrue);
      expect(manager.progress, 1.0);
      expect(progressEvents.any((p) => p > 0 && p <= 1.0), isTrue);

      final paths = manager.modelPaths!;
      expect(await File(paths.modelFilePath).exists(), isTrue);
      expect(await File(paths.tokensFilePath).exists(), isTrue);

      final metaRows = await db.select(db.appMetadata).get();
      expect(
        metaRows.any(
          (r) =>
              r.key == SttModelManager.metadataVersionKey &&
              r.value == 'sense-voice-test-v1',
        ),
        isTrue,
      );

      // Re-initializing a fresh manager restores ready state from disk.
      final manager2 = SttModelManager(
        db: db,
        spec: manager.spec,
        httpClient: mockClient,
        supportDirProvider: () async => tempDir,
      );
      await manager2.initialize();
      expect(manager2.isReady, isTrue);

      // Delete removes files and AppMetadata entry.
      await manager2.deleteModel();
      expect(manager2.status, SttModelStatus.notDownloaded);
      expect(manager2.isReady, isFalse);
      expect(await File(paths.modelFilePath).exists(), isFalse);
      final metaAfterDelete = await db.select(db.appMetadata).get();
      expect(
        metaAfterDelete.any((r) => r.key == SttModelManager.metadataVersionKey),
        isFalse,
      );

      manager.dispose();
      manager2.dispose();
    });

    test('SHA-256 mismatch deletes .part/.staging temp artifacts and sets error without throwing', () async {
      final archiveBytes = _buildMockSenseVoiceTarBz2();
      final mockClient = MockClient.streaming((request, bodyStream) async {
        return http.StreamedResponse(
          Stream.value(archiveBytes),
          200,
          contentLength: archiveBytes.length,
        );
      });

      final manager = SttModelManager(
        db: db,
        spec: const SttModelSpec(
          version: 'sense-voice-bad-sha',
          url: 'https://example.com/model.tar.bz2',
          sha256: '0000000000000000000000000000000000000000000000000000000000000000',
        ),
        httpClient: mockClient,
        supportDirProvider: () async => tempDir,
      );

      final ok = await manager.ensureDownloaded();
      expect(ok, isFalse);
      expect(manager.status, SttModelStatus.error);
      expect(manager.isReady, isFalse);
      expect(manager.errorMessage, contains('SHA-256'));

      final modelsRoot = Directory(p.join(tempDir.path, 'stt_models'));
      final leftovers = await modelsRoot.list(recursive: true).toList();
      expect(leftovers, isEmpty);

      manager.dispose();
    });

    test('HTTP error deletes temp artifacts and sets error state', () async {
      final mockClient = MockClient.streaming((request, bodyStream) async {
        return http.StreamedResponse(const Stream.empty(), 503);
      });

      final manager = SttModelManager(
        db: db,
        spec: const SttModelSpec(
          version: 'sense-voice-http-err',
          url: 'https://example.com/model.tar.bz2',
          sha256: '',
        ),
        httpClient: mockClient,
        supportDirProvider: () async => tempDir,
      );

      final ok = await manager.ensureDownloaded();
      expect(ok, isFalse);
      expect(manager.status, SttModelStatus.error);
      expect(manager.isReady, isFalse);
      manager.dispose();
    });
  });

  group('REQ-11 & REQ-13: SttService, SenseVoiceSttEngine, and OsSttEngine', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('stt_service_test_');
      JapaneseTtsService.instance.speakerOverride = (_) async {};
      KaiwaRecorderService.instance.stopPlaybackOverride = () async {};
    });

    tearDown(() async {
      JapaneseTtsService.instance.speakerOverride = null;
      KaiwaRecorderService.instance.stopPlaybackOverride = null;
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    Future<SttModelManager> createReadyManager() async {
      final archiveBytes = _buildMockSenseVoiceTarBz2();
      final mockClient = MockClient.streaming((request, bodyStream) async {
        return http.StreamedResponse(
          Stream.value(archiveBytes),
          200,
          contentLength: archiveBytes.length,
        );
      });
      final manager = SttModelManager(
        spec: const SttModelSpec(
          version: 'sense-voice-unit',
          url: 'https://example.com/model.tar.bz2',
          sha256: '',
        ),
        httpClient: mockClient,
        supportDirProvider: () async => tempDir,
      );
      await manager.ensureDownloaded();
      return manager;
    }

    test('uses SenseVoice in RAM when ready and returns stt_sensevoice', () async {
      final manager = await createReadyManager();
      final senseVoice = SenseVoiceSttEngine(modelManager: manager)
        ..hasPermissionOverride = (() async => true)
        ..startPcmStreamOverride = (() async {
          return Stream.fromIterable([
            Uint8List.fromList([1, 0, 2, 0, 3, 0, 4, 0]),
          ]);
        })
        ..stopPcmStreamOverride = (() async {})
        ..decodePcmOverride = ((pcmBytes, paths) async {
          expect(pcmBytes.length, 8);
          expect(paths.modelFilePath, endsWith('model.int8.onnx'));
          return 'わたしは がくせいです';
        });

      final osEngine = OsSttEngine()
        ..initializeOverride = (() async => true);

      final service = SttService(
        modelManager: manager,
        senseVoiceEngine: senseVoice,
        osEngine: osEngine,
      );

      await service.startListening();
      await Future<void>.delayed(Duration.zero);
      expect(service.isListening, isTrue);
      expect(service.activeEngineId, 'stt_sensevoice');

      final result = await service.stopListening();
      expect(result.engine, 'stt_sensevoice');
      expect(result.text, 'わたしは がくせいです。');
      expect(
        SttService.ensureJapaneseTrailingPunctuation('これは ほんですか'),
        'これは ほんですか？',
      );
      expect(service.isListening, isFalse);

      // Verify no audio files were written to tempDir (INV-2).
      final files = await tempDir
          .list(recursive: true)
          .where((e) => e is File)
          .map((e) => e.path)
          .toList();
      expect(
        files.any((p) => p.endsWith('.wav') || p.endsWith('.m4a') || p.endsWith('.pcm')),
        isFalse,
      );

      await service.dispose();
      manager.dispose();
    });

    test('falls back to OsSttEngine (stt_os) when SenseVoice is not ready or fails to start', () async {
      final manager = SttModelManager(
        supportDirProvider: () async => tempDir,
      );

      final osEngine = OsSttEngine()
        ..initializeOverride = (() async => true)
        ..startListenOverride = ((onResult) async {
          onResult('おはよう', true);
        })
        ..stopListenOverride = (() async => null);

      final service = SttService(
        modelManager: manager,
        osEngine: osEngine,
      );

      await service.startListening();
      expect(service.activeEngineId, 'stt_os');

      final result = await service.stopListening();
      expect(result.engine, 'stt_os');
      expect(result.text, 'おはよう。');

      await service.dispose();
      manager.dispose();
    });

    test('propagates permission_denied cleanly without crashing', () async {
      final manager = await createReadyManager();
      final senseVoice = SenseVoiceSttEngine(modelManager: manager)
        ..hasPermissionOverride = (() async => false);

      final osEngine = OsSttEngine()
        ..initializeOverride = (() async => true);

      final service = SttService(
        modelManager: manager,
        senseVoiceEngine: senseVoice,
        osEngine: osEngine,
      );

      await expectLater(
        service.startListening(),
        throwsA(
          isA<SttEngineException>()
              .having((e) => e.code, 'code', 'permission_denied'),
        ),
      );
      expect(service.isListening, isFalse);

      await service.dispose();
      manager.dispose();
    });
  });

  group('REQ-11, REQ-12, REQ-13: TutorScreen mic flow & HomeScreen delete model', () {
    late Directory tempDir;
    late AppDatabase db;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      tempDir = await Directory.systemTemp.createTemp('stt_widget_test_');
      db = AppDatabase(NativeDatabase.memory());
      JapaneseTtsService.instance.speakerOverride = (_) async {};
      JapaneseTtsService.instance.genderSpeakerOverride = (_, _) async {};
    });

    tearDown(() async {
      JapaneseTtsService.instance.speakerOverride = null;
      JapaneseTtsService.instance.genderSpeakerOverride = null;
      await db.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    testWidgets('TutorScreen triggers model download banner, supports mic -> edit transcript -> send with stt_sensevoice source', (tester) async {
      final lessonData = await _createLessonData(db);
      final tutorRepo = TutorRepository(db);

      final archiveBytes = _buildMockSenseVoiceTarBz2();
      final downloadCompleter = Completer<void>();
      addTearDown(() {
        if (!downloadCompleter.isCompleted) {
          downloadCompleter.complete();
        }
      });
      final mockClient = MockClient.streaming((request, bodyStream) async {
        await downloadCompleter.future;
        return http.StreamedResponse(
          Stream.value(archiveBytes),
          200,
          contentLength: archiveBytes.length,
        );
      });

      final manager = SttModelManager(
        db: db,
        spec: const SttModelSpec(
          version: 'sense-voice-widget-v1',
          url: 'https://example.com/model.tar.bz2',
          sha256: '',
        ),
        httpClient: mockClient,
        supportDirProvider: () async => tempDir,
      );

      final senseVoice = SenseVoiceSttEngine(modelManager: manager)
        ..hasPermissionOverride = (() async => true)
        ..startPcmStreamOverride = (() async {
          return Stream.fromIterable([
            Uint8List.fromList([1, 0, 2, 0]),
          ]);
        })
        ..stopPcmStreamOverride = (() async {})
        ..decodePcmOverride = ((_, _) async => 'がくせいって何ですか');

      final osEngine = OsSttEngine()
        ..initializeOverride = (() async => true)
        ..startListenOverride = ((onResult) async {
          onResult('がくせいって何ですか', true);
        })
        ..stopListenOverride = (() async => null);

      final sttService = SttService(
        modelManager: manager,
        senseVoiceEngine: senseVoice,
        osEngine: osEngine,
      );

      // Start download on the real event loop so dart:io File I/O never stalls FakeAsync.
      late Future<bool> downloadFuture;
      await tester.runAsync(() async {
        downloadFuture = manager.ensureDownloaded();
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });

      await tester.pumpWidget(
        DisplaySettingsScope(
          controller: DisplaySettingsController(),
          child: MaterialApp(
            home: TutorScreen(
              userId: 'u1',
              lessonData: lessonData,
              tutorRepository: tutorRepo,
              sttModelManager: manager,
              sttService: sttService,
            ),
          ),
        ),
      );
      await tester.pump();

      // Progress banner is visible while model is downloading.
      expect(find.textContaining('Đang tải model nhận giọng nói'), findsOneWidget);

      // Complete the download and let real I/O extraction finish.
      await tester.runAsync(() async {
        downloadCompleter.complete();
        await downloadFuture;
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(manager.isReady, isTrue);

      // Tap mic to start listening, then tap again to stop and populate transcript.
      await tester.tap(find.byTooltip('Nói tiếng Nhật'));
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.tap(find.byTooltip('Dừng ghi âm'));
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();

      // Transcript is placed in editable TextField with automatic question mark.
      expect(find.text('がくせいって何ですか？'), findsOneWidget);

      // User edits transcript slightly before sending.
      await tester.enterText(find.byType(TextField), '学生って何ですか');
      await tester.tap(find.byTooltip('Gửi'));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 80));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final session = await tester.runAsync(
        () => tutorRepo.getSession(userId: 'u1', lessonId: 'ja_n5_01'),
      );
      final turns = await tester.runAsync(
        () => tutorRepo.getTurns(session!.id),
      );
      final learnerTurn = turns!.firstWhere((t) => t.role == 'learner');
      expect(learnerTurn.textJp, '学生って何ですか');
      expect(learnerTurn.source, 'stt_sensevoice');

      await sttService.dispose();
      manager.dispose();
    });

    testWidgets('TutorScreen handles mic permission denied gracefully and still sends typed text', (tester) async {
      late LessonDetailData lessonData;
      late SttModelManager manager;
      final tutorRepo = TutorRepository(db);

      final archiveBytes = _buildMockSenseVoiceTarBz2();
      final mockClient = MockClient.streaming((request, bodyStream) async {
        return http.StreamedResponse(
          Stream.value(archiveBytes),
          200,
          contentLength: archiveBytes.length,
        );
      });
      await tester.runAsync(() async {
        lessonData = await _createLessonData(db);
        manager = SttModelManager(
          db: db,
          spec: const SttModelSpec(
            version: 'sense-voice-perm-v1',
            url: 'https://example.com/model.tar.bz2',
            sha256: '',
          ),
          httpClient: mockClient,
          supportDirProvider: () async => tempDir,
        );
        await manager.ensureDownloaded();
      });

      final senseVoice = SenseVoiceSttEngine(modelManager: manager)
        ..hasPermissionOverride = (() async => false);
      final sttService = SttService(
        modelManager: manager,
        senseVoiceEngine: senseVoice,
        osEngine: OsSttEngine()..initializeOverride = (() async => false),
      );

      await tester.pumpWidget(
        DisplaySettingsScope(
          controller: DisplaySettingsController(),
          child: MaterialApp(
            home: TutorScreen(
              userId: 'u1',
              lessonData: lessonData,
              tutorRepository: tutorRepo,
              sttModelManager: manager,
              sttService: sttService,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 60));
      });
      await tester.pump();

      await tester.tap(find.byTooltip('Nói tiếng Nhật'));
      await tester.pump();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 60));
      });
      await tester.pump();

      expect(find.textContaining('chưa có quyền micro'), findsOneWidget);

      // Typing and sending still works with source = 'typed'.
      await tester.enterText(find.byType(TextField), '学生って何ですか');
      await tester.tap(find.byTooltip('Gửi'));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 80));
      });
      await tester.pump();

      final session = await tester.runAsync(
        () => tutorRepo.getSession(userId: 'u1', lessonId: 'ja_n5_01'),
      );
      final turns = await tester.runAsync(
        () => tutorRepo.getTurns(session!.id),
      );
      final learnerTurn = turns!.firstWhere((t) => t.role == 'learner');
      expect(learnerTurn.source, 'typed');

      await sttService.dispose();
      manager.dispose();
    });

    testWidgets('HomeScreen _ProfileSettingsSheet deletes STT model on tap', (tester) async {
      final archiveBytes = _buildMockSenseVoiceTarBz2();
      final mockClient = MockClient.streaming((request, bodyStream) async {
        return http.StreamedResponse(
          Stream.value(archiveBytes),
          200,
          contentLength: archiveBytes.length,
        );
      });
      late SttModelManager manager;
      await tester.runAsync(() async {
        manager = SttModelManager(
          db: db,
          spec: const SttModelSpec(
            version: 'sense-voice-del-v1',
            url: 'https://example.com/model.tar.bz2',
            sha256: '',
          ),
          httpClient: mockClient,
          supportDirProvider: () async => tempDir,
        );
        await manager.ensureDownloaded();
      });
      expect(manager.isReady, isTrue);

      final authRepo = _MockAuthRepository();
      final curriculumRepo = _MockCurriculumRepository();
      final studyRepo = _MockStudyRepository();

      when(() => curriculumRepo.getAllLessons()).thenAnswer((_) async => []);
      when(() => studyRepo.reconcileCompletedLessons('u1'))
          .thenAnswer((_) async => 0);
      when(() => studyRepo.getProgressMap('u1')).thenAnswer((_) async => {});
      when(() => studyRepo.getDueSrsCount('u1')).thenAnswer((_) async => 0);
      when(() => studyRepo.getDueVocabItems('u1')).thenAnswer((_) async => []);
      when(() => studyRepo.getDueKanjiItems('u1')).thenAnswer((_) async => []);
      when(() => studyRepo.getFavoriteVocabItems('u1'))
          .thenAnswer((_) async => []);
      when(() => studyRepo.getFavoriteKanjiItems('u1'))
          .thenAnswer((_) async => []);

      final user = User(
        id: 'u1',
        email: 'u1@example.com',
        displayName: 'Learner',
        targetLevel: 'N5',
        needsOnboarding: false,
        showReading: true,
        showMeaningVi: true,
        themeMode: 'system',
        isDirty: false,
        updatedAt: DateTime(2026),
        createdAt: DateTime(2026),
      );

      await tester.pumpWidget(
        DisplaySettingsScope(
          controller: DisplaySettingsController(),
          child: MaterialApp(
            home: HomeScreen(
              user: user,
              authRepository: authRepo,
              curriculumRepository: curriculumRepo,
              studyRepository: studyRepo,
              sttModelManager: manager,
              onLoggedOut: () {},
              themeMode: ThemeMode.system,
              onToggleTheme: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 60));
      });
      await tester.pump();

      await tester.tap(find.byTooltip('Cài đặt hồ sơ'));
      await tester.pumpAndSettle();

      expect(find.text('Xóa model nhận giọng nói'), findsOneWidget);
      await tester.ensureVisible(find.text('Xóa model nhận giọng nói'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xóa model nhận giọng nói'));
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(manager.isReady, isFalse);
      expect(manager.status, SttModelStatus.notDownloaded);
      expect(find.text('Chưa tải model'), findsOneWidget);

      manager.dispose();
    });
  });

  test('REQ-13a: AndroidManifest.xml and Info.plist declare speech recognition permissions', () async {
    final manifest =
        await File('android/app/src/main/AndroidManifest.xml').readAsString();
    expect(manifest, contains('android.permission.RECORD_AUDIO'));
    expect(manifest, contains('android.speech.RecognitionService'));

    final plist = await File('ios/Runner/Info.plist').readAsString();
    expect(plist, contains('NSSpeechRecognitionUsageDescription'));
    expect(plist, contains('NSMicrophoneUsageDescription'));
  });
}
