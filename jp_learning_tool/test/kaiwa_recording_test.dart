import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jp_learning_tool/core/audio/japanese_tts_service.dart';
import 'package:jp_learning_tool/core/audio/kaiwa_recorder_service.dart';
import 'package:jp_learning_tool/core/db/app_database.dart';
import 'package:jp_learning_tool/core/theme/app_theme.dart';
import 'package:jp_learning_tool/features/curriculum/widgets/kaiwa_sheet.dart';
import 'package:material_ui/material_ui.dart';

List<KaiwaLine> _sampleLines() => const [
      KaiwaLine(
        id: 'k1',
        lessonId: 'n5_01',
        lineOrder: 1,
        speakerName: 'ミン',
        speakerGender: 'male',
        textJp: 'はじめまして。',
        reading: 'はじめまして。',
        meaningVi: 'Rất vui được gặp bạn.',
      ),
      KaiwaLine(
        id: 'k2',
        lessonId: 'n5_01',
        lineOrder: 2,
        speakerName: 'さくら',
        speakerGender: 'female',
        textJp: 'こんにちは。',
        reading: 'こんにちは。',
        meaningVi: 'Xin chào.',
      ),
      KaiwaLine(
        id: 'k3',
        lessonId: 'n5_01',
        lineOrder: 3,
        speakerName: 'ミン',
        speakerGender: 'male',
        textJp: 'お元気ですか。',
        reading: 'おげんきですか。',
        meaningVi: 'Bạn có khỏe không?',
      ),
      KaiwaLine(
        id: 'k4',
        lessonId: 'n5_01',
        lineOrder: 4,
        speakerName: 'さくら',
        speakerGender: 'female',
        textJp: 'はい、元気です。',
        reading: 'はい、げんきです。',
        meaningVi: 'Vâng, tôi khỏe.',
      ),
    ];

Widget _buildTestApp(Widget child) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(body: child),
  );
}

void _resetAudioHooks() {
  final tts = JapaneseTtsService.instance;
  tts.genderSpeakerOverride = null;
  tts.languageSpeakerOverride = null;
  tts.speakerOverride = null;

  final rec = KaiwaRecorderService.instance;
  rec.hasPermissionOverride = null;
  rec.startRecordingOverride = null;
  rec.stopRecordingOverride = null;
  rec.playOverride = null;
  rec.stopPlaybackOverride = null;
}

void main() {
  tearDown(() async {
    await KaiwaRecorderService.instance.cleanupSession();
    _resetAudioHooks();
  });

  group('KaiwaRecorderService unit tests', () {
    test('REC-05: cleanupSession deletes session files and ignores missing ones',
        () async {
      final tempDir = await Directory.systemTemp.createTemp('kaiwa_rec_test_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final file1 = File('${tempDir.path}/turn_1.m4a');
      await file1.writeAsBytes([1, 2, 3, 4]);
      final missingPath = '${tempDir.path}/does_not_exist.m4a';

      expect(await file1.exists(), isTrue);

      await KaiwaRecorderService.instance.cleanupSession([
        file1.path,
        missingPath,
      ]);

      expect(await file1.exists(), isFalse);
    });
  });

  group('KaiwaSheet Roleplay voice recording & playback', () {
    testWidgets(
        'REC-01 & REC-02: Manual record, stop, re-record, and auto-finalize on turn advance',
        (tester) async {
      JapaneseTtsService.instance.genderSpeakerOverride =
          (text, gender) async {};

      var recCount = 0;
      KaiwaRecorderService.instance.hasPermissionOverride = () async => true;
      KaiwaRecorderService.instance.startRecordingOverride =
          (path) async => true;
      KaiwaRecorderService.instance.stopRecordingOverride = () async {
        recCount++;
        return '/tmp/fake_turn_$recCount.m4a';
      };

      await tester.pumpWidget(
        _buildTestApp(
          KaiwaSheet(
            lessonTitle: 'Bài 1',
            lines: _sampleLines(),
            initialMode: KaiwaMode.roleplay,
          ),
        ),
      );
      await tester.pump();

      // Select さくら so Turn 1 (ミン) is machine, Turn 2 (さくら) is user.
      await tester.tap(find.text('さくら (Nữ)'));
      await tester.pump();

      await tester.tap(find.text('Bắt đầu nhập vai'));
      await tester.pumpAndSettle();

      expect(find.text('Đến lượt bạn'), findsOneWidget);
      expect(find.text('Ghi âm'), findsOneWidget);

      // REC-01: Start recording on Turn 2
      await tester.tap(find.text('Ghi âm'));
      await tester.pump();

      expect(find.text('Đang ghi âm...'), findsOneWidget);
      expect(find.text('Dừng'), findsOneWidget);

      // REC-02: Stop recording manually -> attaches recording & shows play + Ghi lại
      await tester.tap(find.text('Dừng'));
      await tester.pump();

      expect(find.text('Đang ghi âm...'), findsNothing);
      expect(find.text('Ghi lại'), findsOneWidget);
      expect(find.byTooltip('Nghe lại lượt của bạn'), findsOneWidget);

      // Advance Turn 2 -> Turn 3 (machine) -> Turn 4 (user)
      await tester.tap(find.text('Đã đọc / Tiếp tục'));
      await tester.pumpAndSettle();

      expect(find.text('Đến lượt bạn'), findsOneWidget);
      expect(find.text('Ghi âm'), findsOneWidget);

      // REC-02: Start recording on Turn 4 and tap Đã đọc / Tiếp tục while recording
      await tester.tap(find.text('Ghi âm'));
      await tester.pump();
      expect(find.text('Đang ghi âm...'), findsOneWidget);

      await tester.tap(find.text('Đã đọc / Tiếp tục'));
      await tester.pumpAndSettle();

      // Should finalize recording and reach completion card
      expect(find.text('Hoàn thành hội thoại!'), findsOneWidget);
      expect(recCount, 2);
    });

    testWidgets(
        'REC-02: Empty/failed stopRecording does not attach playback button but still advances turn',
        (tester) async {
      JapaneseTtsService.instance.genderSpeakerOverride =
          (text, gender) async {};
      KaiwaRecorderService.instance.hasPermissionOverride = () async => true;
      KaiwaRecorderService.instance.startRecordingOverride =
          (path) async => true;
      KaiwaRecorderService.instance.stopRecordingOverride = () async => null;

      await tester.pumpWidget(
        _buildTestApp(
          KaiwaSheet(
            lessonTitle: 'Bài 1',
            lines: _sampleLines(),
            initialMode: KaiwaMode.roleplay,
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('さくら (Nữ)'));
      await tester.pump();
      await tester.tap(find.text('Bắt đầu nhập vai'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ghi âm'));
      await tester.pump();
      await tester.tap(find.text('Dừng'));
      await tester.pump();

      // No recording attached -> still shows Ghi âm, no play button
      expect(find.text('Ghi âm'), findsOneWidget);
      expect(find.byTooltip('Nghe lại lượt của bạn'), findsNothing);

      // Turn still advances normally
      await tester.tap(find.text('Đã đọc / Tiếp tục'));
      await tester.pumpAndSettle();
      expect(find.text('Đến lượt bạn'), findsOneWidget);
    });

    testWidgets(
        'REC-03: Per-turn playback, playback error SnackBar, and full-dialogue replay on completion',
        (tester) async {
      final events = <String>[];
      JapaneseTtsService.instance.genderSpeakerOverride =
          (text, gender) async {
        events.add('tts:$text');
      };

      var recIndex = 0;
      KaiwaRecorderService.instance.hasPermissionOverride = () async => true;
      KaiwaRecorderService.instance.startRecordingOverride =
          (path) async => true;
      KaiwaRecorderService.instance.stopRecordingOverride = () async {
        recIndex++;
        return '/tmp/user_turn_$recIndex.m4a';
      };

      Completer<bool>? playGate;
      var isPlayOverrideActive = false;
      var failNextPlay = false;
      KaiwaRecorderService.instance.playOverride = (path) async {
        events.add('play:$path');
        if (failNextPlay) {
          failNextPlay = false;
          return false;
        }
        final gate = playGate;
        if (gate != null) {
          isPlayOverrideActive = true;
          try {
            return await gate.future;
          } finally {
            isPlayOverrideActive = false;
          }
        }
        return true;
      };
      KaiwaRecorderService.instance.stopPlaybackOverride = () async {
        final gate = playGate;
        if (isPlayOverrideActive && gate != null && !gate.isCompleted) {
          gate.complete(false);
        }
      };

      await tester.pumpWidget(
        _buildTestApp(
          KaiwaSheet(
            lessonTitle: 'Bài 1',
            lines: _sampleLines(),
            initialMode: KaiwaMode.roleplay,
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('さくら (Nữ)'));
      await tester.pump();
      await tester.tap(find.text('Bắt đầu nhập vai'));
      await tester.pumpAndSettle();

      // Record Turn 2
      await tester.tap(find.text('Ghi âm'));
      await tester.pump();
      await tester.tap(find.text('Dừng'));
      await tester.pump();

      // Play Turn 2 recording & verify stop button while playing
      playGate = Completer<bool>();
      await tester.tap(find.byTooltip('Nghe lại lượt của bạn'));
      await tester.pump();
      expect(find.byTooltip('Dừng phát'), findsOneWidget);

      playGate.complete(true);
      playGate = null;
      await tester.pumpAndSettle();
      expect(find.byTooltip('Nghe lại lượt của bạn'), findsOneWidget);

      // Playback failure shows SnackBar
      failNextPlay = true;
      await tester.tap(find.byTooltip('Nghe lại lượt của bạn'));
      await tester.pumpAndSettle();
      expect(find.text('Không thể phát lại bản ghi âm.'), findsOneWidget);

      // Dismiss SnackBar before tapping bottom button
      ScaffoldMessenger.of(tester.element(find.byType(KaiwaSheet)))
          .hideCurrentSnackBar();
      await tester.pumpAndSettle();

      // Advance Turn 2 -> Turn 3 -> Turn 4 (record Turn 4) -> Completion
      await tester.tap(find.text('Đã đọc / Tiếp tục'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ghi âm'));
      await tester.pump();
      await tester.tap(find.text('Đã đọc / Tiếp tục'));
      await tester.pumpAndSettle();

      expect(find.text('Hoàn thành hội thoại!'), findsOneWidget);
      expect(find.text('Nghe lại hội thoại'), findsOneWidget);
      // Dialogue list remains visible on completion with per-turn playback buttons
      expect(find.byTooltip('Nghe lại lượt của bạn'), findsNWidgets(2));

      // Full-dialogue replay alternates TTS & user recordings
      events.clear();
      await tester.tap(find.text('Nghe lại hội thoại'));
      await tester.pumpAndSettle();

      expect(events, [
        'tts:はじめまして。',
        'play:/tmp/user_turn_1.m4a',
        'tts:お元気ですか。',
        'play:/tmp/user_turn_2.m4a',
      ]);
    });

    testWidgets(
        'REC-04: Permission denied or start failure notifies user without blocking Roleplay',
        (tester) async {
      JapaneseTtsService.instance.genderSpeakerOverride =
          (text, gender) async {};
      KaiwaRecorderService.instance.hasPermissionOverride = () async => false;

      await tester.pumpWidget(
        _buildTestApp(
          KaiwaSheet(
            lessonTitle: 'Bài 1',
            lines: _sampleLines(),
            initialMode: KaiwaMode.roleplay,
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('さくら (Nữ)'));
      await tester.pump();
      await tester.tap(find.text('Bắt đầu nhập vai'));
      await tester.pumpAndSettle();

      // Tap Ghi âm with denied permission
      await tester.tap(find.text('Ghi âm'));
      await tester.pumpAndSettle();

      expect(
        find.text('Không có quyền micro. Bạn vẫn có thể tiếp tục hội thoại.'),
        findsOneWidget,
      );
      expect(find.text('Đang ghi âm...'), findsNothing);

      ScaffoldMessenger.of(tester.element(find.byType(KaiwaSheet)))
          .hideCurrentSnackBar();
      await tester.pumpAndSettle();

      // Roleplay still advances normally
      await tester.tap(find.text('Đã đọc / Tiếp tục'));
      await tester.pumpAndSettle();
      expect(find.text('Đến lượt bạn'), findsOneWidget);

      // Now grant permission but fail startRecording
      KaiwaRecorderService.instance.hasPermissionOverride = () async => true;
      KaiwaRecorderService.instance.startRecordingOverride =
          (path) async => false;

      await tester.tap(find.text('Ghi âm'));
      await tester.pumpAndSettle();
      expect(
        find.text(
            'Không thể bắt đầu ghi âm. Bạn vẫn có thể tiếp tục hội thoại.'),
        findsOneWidget,
      );

      ScaffoldMessenger.of(tester.element(find.byType(KaiwaSheet)))
          .hideCurrentSnackBar();
      await tester.pumpAndSettle();

      // Still completes roleplay cleanly
      await tester.tap(find.text('Đã đọc / Tiếp tục'));
      await tester.pumpAndSettle();
      expect(find.text('Hoàn thành hội thoại!'), findsOneWidget);
    });

    testWidgets(
        'REC-05: Resetting roleplay or switching mode stops active recording/playback',
        (tester) async {
      JapaneseTtsService.instance.genderSpeakerOverride =
          (text, gender) async {};

      var stopRecordingCalls = 0;
      var stopPlaybackCalls = 0;
      KaiwaRecorderService.instance.hasPermissionOverride = () async => true;
      KaiwaRecorderService.instance.startRecordingOverride =
          (path) async => true;
      KaiwaRecorderService.instance.stopRecordingOverride = () async {
        stopRecordingCalls++;
        return '/tmp/interrupted.m4a';
      };
      KaiwaRecorderService.instance.stopPlaybackOverride = () async {
        stopPlaybackCalls++;
      };

      await tester.pumpWidget(
        _buildTestApp(
          KaiwaSheet(
            lessonTitle: 'Bài 1',
            lines: _sampleLines(),
            initialMode: KaiwaMode.roleplay,
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('さくら (Nữ)'));
      await tester.pump();
      await tester.tap(find.text('Bắt đầu nhập vai'));
      await tester.pumpAndSettle();

      // Start recording and tap Làm lại
      await tester.tap(find.text('Ghi âm'));
      await tester.pump();
      expect(find.text('Đang ghi âm...'), findsOneWidget);

      await tester.tap(find.text('Làm lại'));
      await tester.pumpAndSettle();

      expect(stopRecordingCalls, 1);
      expect(stopPlaybackCalls, greaterThanOrEqualTo(1));
      expect(find.text('Bắt đầu nhập vai'), findsOneWidget);

      // Start again, start recording, then switch to Study mode
      await tester.tap(find.text('Bắt đầu nhập vai'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ghi âm'));
      await tester.pump();

      await tester.tap(find.text('Học hội thoại'));
      await tester.pumpAndSettle();

      expect(stopRecordingCalls, 2);
      expect(find.text('Nghe tất cả'), findsOneWidget);
    });
  });
}
