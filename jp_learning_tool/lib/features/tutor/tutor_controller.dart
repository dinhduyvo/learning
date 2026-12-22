// ignore_for_file: prefer_initializing_formals

import 'dart:collection';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../core/audio/japanese_tts_service.dart';
import '../../core/db/app_database.dart';
import '../../repositories/curriculum_repository.dart';
import '../../repositories/tutor_repository.dart';
import 'data/tutor_gateway.dart';
import 'logic/lesson_context_builder.dart';
import 'logic/tutor_router.dart';
import 'logic/tutor_summary_builder.dart';

class _PendingRetry {
  final String clientTurnId;
  final String utterance;
  final AiRouteDecision decision;
  final List<TutorTurn> historySnapshot;

  const _PendingRetry({
    required this.clientTurnId,
    required this.utterance,
    required this.decision,
    required this.historySnapshot,
  });
}

/// Manages state, local routing, AI gateway calls, TTS, and Drift persistence
/// for a single lesson's AI Tutor session (REQ-09, REQ-09a, REQ-10, REQ-10a).
class TutorController extends ChangeNotifier {
  final String userId;
  final LessonDetailData lessonData;
  final TutorRepository _tutorRepository;
  final TutorGateway? _tutorGateway;
  final TutorRouter _router;
  final LessonContextBuilder _contextBuilder;
  final TutorSummaryBuilder _summaryBuilder;
  final JapaneseTtsService _tts;
  final Uuid _uuid;

  TutorSession? _session;
  List<TutorTurn> _turns = const [];
  bool _isLoading = false;
  bool _isSending = false;
  String? _ttsNotice;
  bool _requiresRelogin = false;
  bool _disposed = false;

  final Map<String, _PendingRetry> _retryableErrors = <String, _PendingRetry>{};

  TutorController({
    required this.userId,
    required this.lessonData,
    required TutorRepository tutorRepository,
    TutorGateway? tutorGateway,
    TutorRouter router = const TutorRouter(),
    LessonContextBuilder contextBuilder = const LessonContextBuilder(),
    TutorSummaryBuilder summaryBuilder = const TutorSummaryBuilder(),
    JapaneseTtsService? ttsService,
    Uuid? uuid,
  })  : _tutorRepository = tutorRepository,
        _tutorGateway = tutorGateway,
        _router = router,
        _contextBuilder = contextBuilder,
        _summaryBuilder = summaryBuilder,
        _tts = ttsService ?? JapaneseTtsService.instance,
        _uuid = uuid ?? const Uuid();

  TutorSession? get session => _session;
  UnmodifiableListView<TutorTurn> get turns => UnmodifiableListView(_turns);
  bool get isLoading => _isLoading;
  bool get isSending => _isSending;
  String? get ttsNotice => _ttsNotice;
  bool get requiresRelogin => _requiresRelogin;

  String get learnerSpeaker =>
      _session?.learnerSpeaker ?? _resolveDefaultLearnerSpeaker();

  KaiwaLine? get pendingLearnerLine {
    final s = _session;
    if (s == null || lessonData.kaiwa.isEmpty) return null;
    for (final line in lessonData.kaiwa) {
      if (line.lineOrder >= s.scenarioCursor &&
          line.speakerName == s.learnerSpeaker) {
        return line;
      }
    }
    return null;
  }

  bool get isFreeMode => pendingLearnerLine == null;

  bool canRetry(String turnId) => _retryableErrors.containsKey(turnId);

  void clearTtsNotice() {
    if (_ttsNotice == null) return;
    _ttsNotice = null;
    _safeNotify();
  }

  Future<void> loadOrStart() async {
    if (_isLoading) return;
    _isLoading = true;
    _ttsNotice = null;
    _requiresRelogin = false;
    _safeNotify();

    try {
      final defaultSpeaker = _resolveDefaultLearnerSpeaker();
      final session = await _tutorRepository.getOrCreateSession(
        userId: userId,
        lessonId: lessonData.lesson.id,
        learnerSpeaker: defaultSpeaker,
      );
      var turns = await _tutorRepository.getTurns(session.id);

      if (turns.isEmpty && lessonData.kaiwa.isNotEmpty) {
        final openingLine = _findOpeningPartnerLine(
          kaiwa: lessonData.kaiwa,
          learnerSpeaker: session.learnerSpeaker,
          scenarioCursor: session.scenarioCursor,
        );
        if (openingLine != null) {
          final appended = await _tutorRepository.appendTurn(
            sessionId: session.id,
            role: 'tutor',
            source: 'script',
            textJp: openingLine.textJp,
            reading: openingLine.reading,
            translationVi: openingLine.meaningVi,
          );
          turns = [appended];
          _session = session;
          _turns = turns;
          _isLoading = false;
          _safeNotify();
          await _speakWithGender(
            openingLine.textJp,
            gender: openingLine.speakerGender,
          );
          return;
        }
      }

      _session = session;
      _turns = turns;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<void> sendText(
    String rawText, {
    String source = 'typed',
  }) async {
    final trimmed = rawText.trim();
    final currentSession = _session;
    if (trimmed.isEmpty || _isSending || currentSession == null) return;

    _isSending = true;
    _ttsNotice = null;
    _requiresRelogin = false;
    _safeNotify();

    final totalStopwatch = Stopwatch()..start();
    try {
      await _tts.stop();

      final historyBeforeTurn = List<TutorTurn>.from(_turns);
      final learnerTurn = await _tutorRepository.appendTurn(
        sessionId: currentSession.id,
        role: 'learner',
        source: source,
        textJp: trimmed,
      );
      _turns = [..._turns, learnerTurn];
      _safeNotify();

      final routerStopwatch = Stopwatch()..start();
      final decision = _router.route(
        utterance: trimmed,
        lessonData: lessonData,
        learnerSpeaker: currentSession.learnerSpeaker,
        scenarioCursor: currentSession.scenarioCursor,
      );
      routerStopwatch.stop();
      final routerMs = routerStopwatch.elapsedMilliseconds;

      switch (decision) {
        case LookupRouteDecision():
          final tutorTurn = await _tutorRepository.appendTurn(
            sessionId: currentSession.id,
            role: 'tutor',
            source: 'lookup',
            textJp: decision.replyJp,
            reading: decision.reading,
            translationVi: decision.translationVi,
          );
          _turns = [..._turns, tutorTurn];
          await _refreshSummary(
            sessionId: currentSession.id,
            scenarioCursor: currentSession.scenarioCursor,
          );
          _safeNotify();
          _logTelemetry(
            route: 'lookup',
            routerMs: routerMs,
            totalToTtsMs: totalStopwatch.elapsedMilliseconds,
          );
          await _speak(decision.replyJp);

        case ScriptRouteDecision():
          final tutorTurn = await _tutorRepository.appendTurn(
            sessionId: currentSession.id,
            role: 'tutor',
            source: 'script',
            textJp: decision.replyJp,
            reading: decision.reading,
            translationVi: decision.translationVi,
          );
          _turns = [..._turns, tutorTurn];
          await _refreshSummary(
            sessionId: currentSession.id,
            scenarioCursor: decision.nextCursor,
          );
          _safeNotify();
          _logTelemetry(
            route: 'script',
            routerMs: routerMs,
            totalToTtsMs: totalStopwatch.elapsedMilliseconds,
          );
          final partnerGender = decision.partnerNextLine?.speakerGender ??
              _resolvePartnerGender();
          await _speakWithGender(decision.replyJp, gender: partnerGender);

        case AiRouteDecision():
          final clientTurnId = _uuid.v4();
          await _executeAiTurn(
            session: currentSession,
            clientTurnId: clientTurnId,
            utterance: trimmed,
            decision: decision,
            historyBeforeTurn: historyBeforeTurn,
            routerMs: routerMs,
            totalStopwatch: totalStopwatch,
          );
      }
    } finally {
      _isSending = false;
      _safeNotify();
    }
  }

  Future<void> retryTurn(String errorTurnId) async {
    final pending = _retryableErrors[errorTurnId];
    final currentSession = _session;
    if (pending == null || _isSending || currentSession == null) return;

    _isSending = true;
    _ttsNotice = null;
    _requiresRelogin = false;
    _safeNotify();

    final totalStopwatch = Stopwatch()..start();
    try {
      await _tts.stop();
      final succeeded = await _executeAiTurn(
        session: currentSession,
        clientTurnId: pending.clientTurnId,
        utterance: pending.utterance,
        decision: pending.decision,
        historyBeforeTurn: pending.historySnapshot,
        routerMs: 0,
        totalStopwatch: totalStopwatch,
      );
      if (succeeded) {
        _retryableErrors.remove(errorTurnId);
      }
    } finally {
      _isSending = false;
      _safeNotify();
    }
  }

  Future<void> resetConversation() async {
    final currentSession = _session;
    if (currentSession == null || _isSending || _isLoading) return;

    _isLoading = true;
    _ttsNotice = null;
    _requiresRelogin = false;
    _retryableErrors.clear();
    _safeNotify();

    try {
      await _tts.stop();
      await _tutorRepository.resetSession(currentSession.id);
      final refreshed = await _tutorRepository.getSession(
        userId: userId,
        lessonId: lessonData.lesson.id,
      );
      _session = refreshed;
      _turns = const [];

      if (refreshed != null && lessonData.kaiwa.isNotEmpty) {
        final openingLine = _findOpeningPartnerLine(
          kaiwa: lessonData.kaiwa,
          learnerSpeaker: refreshed.learnerSpeaker,
          scenarioCursor: refreshed.scenarioCursor,
        );
        if (openingLine != null) {
          final appended = await _tutorRepository.appendTurn(
            sessionId: refreshed.id,
            role: 'tutor',
            source: 'script',
            textJp: openingLine.textJp,
            reading: openingLine.reading,
            translationVi: openingLine.meaningVi,
          );
          _turns = [appended];
          _isLoading = false;
          _safeNotify();
          await _speakWithGender(
            openingLine.textJp,
            gender: openingLine.speakerGender,
          );
          return;
        }
      }
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<void> speakTurn(TutorTurn turn) async {
    if (turn.textJp.trim().isEmpty) return;
    if (_ttsNotice != null) {
      _ttsNotice = null;
      _safeNotify();
    }
    if (turn.source == 'script') {
      await _speakWithGender(turn.textJp, gender: _resolvePartnerGender());
    } else {
      await _speak(turn.textJp);
    }
  }

  static List<TutorCorrectionDto> parseCorrections(String correctionsJson) {
    if (correctionsJson.isEmpty || correctionsJson == '[]') {
      return const [];
    }
    try {
      final decoded = jsonDecode(correctionsJson);
      if (decoded is! List) return const [];
      final result = <TutorCorrectionDto>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          result.add(TutorCorrectionDto.fromJson(item));
        }
      }
      return result;
    } catch (_) {
      return const [];
    }
  }

  Future<bool> _executeAiTurn({
    required TutorSession session,
    required String clientTurnId,
    required String utterance,
    required AiRouteDecision decision,
    required List<TutorTurn> historyBeforeTurn,
    required int routerMs,
    required Stopwatch totalStopwatch,
  }) async {
    final gateway = _tutorGateway;
    if (gateway == null) {
      await _recordErrorTurn(
        session: session,
        clientTurnId: clientTurnId,
        utterance: utterance,
        decision: decision,
        historySnapshot: historyBeforeTurn,
        messageVi:
            'Chưa kết nối dịch vụ AI. Câu tra cứu và kịch bản vẫn hoạt động bình thường.',
        errorCode: 'network_error',
      );
      return false;
    }

    final request = _contextBuilder.buildRequest(
      clientTurnId: clientTurnId,
      lessonData: lessonData,
      utterance: utterance,
      historyTurns: historyBeforeTurn,
      summary: session.summary,
      situationVi: lessonData.lesson.description.isNotEmpty
          ? lessonData.lesson.description
          : null,
      expectedLine: decision.expectedLine,
      partnerNextLine: decision.partnerNextLine?.textJp,
    );

    final gatewayStopwatch = Stopwatch()..start();
    try {
      final response = await gateway.sendTurn(request);
      gatewayStopwatch.stop();

      final correctionsJson = jsonEncode(
        response.corrections.map((c) => c.toJson()).toList(growable: false),
      );
      final tutorTurn = await _tutorRepository.appendTurn(
        sessionId: session.id,
        role: 'tutor',
        source: 'ai',
        textJp: response.replyJa,
        reading: response.reading,
        translationVi: response.translationVi,
        correctionsJson: correctionsJson,
        inputTokens: response.usage?.inputTokens,
        outputTokens: response.usage?.outputTokens,
      );
      _turns = [..._turns, tutorTurn];
      await _refreshSummary(
        sessionId: session.id,
        scenarioCursor: session.scenarioCursor,
      );
      _safeNotify();

      _logTelemetry(
        route: 'ai',
        routerMs: routerMs,
        gatewayMs: gatewayStopwatch.elapsedMilliseconds,
        totalToTtsMs: totalStopwatch.elapsedMilliseconds,
        inputTokens: response.usage?.inputTokens,
        outputTokens: response.usage?.outputTokens,
      );
      await _speak(response.replyJa);
      return true;
    } on TutorGatewayException catch (e) {
      gatewayStopwatch.stop();
      if (e.code == 'unauthorized' || e.statusCode == 401) {
        _requiresRelogin = true;
      }
      await _recordErrorTurn(
        session: session,
        clientTurnId: clientTurnId,
        utterance: utterance,
        decision: decision,
        historySnapshot: historyBeforeTurn,
        messageVi: e.messageVi,
        errorCode: e.code,
      );
      return false;
    } catch (e) {
      gatewayStopwatch.stop();
      await _recordErrorTurn(
        session: session,
        clientTurnId: clientTurnId,
        utterance: utterance,
        decision: decision,
        historySnapshot: historyBeforeTurn,
        messageVi: 'Lỗi kết nối tới dịch vụ AI. Vui lòng thử lại.',
        errorCode: 'network_error',
      );
      return false;
    }
  }

  Future<void> _recordErrorTurn({
    required TutorSession session,
    required String clientTurnId,
    required String utterance,
    required AiRouteDecision decision,
    required List<TutorTurn> historySnapshot,
    required String messageVi,
    required String errorCode,
  }) async {
    final errorTurn = await _tutorRepository.appendTurn(
      sessionId: session.id,
      role: 'tutor',
      source: 'error',
      textJp: messageVi,
      translationVi: errorCode,
    );
    if (errorCode != 'unauthorized' && errorCode != 'invalid_request') {
      _retryableErrors[errorTurn.id] = _PendingRetry(
        clientTurnId: clientTurnId,
        utterance: utterance,
        decision: decision,
        historySnapshot: historySnapshot,
      );
    }
    _turns = [..._turns, errorTurn];
    _safeNotify();
  }

  Future<void> _refreshSummary({
    required String sessionId,
    required int scenarioCursor,
  }) async {
    final newSummary = _summaryBuilder.build(
      scenarioCursor: scenarioCursor,
      totalKaiwaLines: lessonData.kaiwa.length,
      turns: _turns,
      lessonVocab: lessonData.vocab,
    );
    await _tutorRepository.updateSessionState(
      sessionId: sessionId,
      scenarioCursor: scenarioCursor,
      summary: newSummary,
    );
    final updated = await _tutorRepository.getSession(
      userId: userId,
      lessonId: lessonData.lesson.id,
    );
    if (updated != null) {
      _session = updated;
    }
  }

  Future<void> _speak(String text) async {
    if (_disposed) return;
    final ok = await _tts.speak(text, languageCode: 'ja-JP');
    if (!ok) {
      _ttsNotice =
          'Không thể phát âm thanh. Vui lòng kiểm tra gói giọng đọc TTS tiếng Nhật trên thiết bị.';
      _safeNotify();
    }
  }

  Future<void> _speakWithGender(
    String text, {
    required String gender,
  }) async {
    if (_disposed) return;
    final ok = await _tts.speakWithGender(
      text,
      gender: gender,
      languageCode: 'ja-JP',
    );
    if (!ok) {
      _ttsNotice =
          'Không thể phát âm thanh. Vui lòng kiểm tra gói giọng đọc TTS tiếng Nhật trên thiết bị.';
      _safeNotify();
    }
  }

  String _resolveDefaultLearnerSpeaker() {
    if (lessonData.kaiwa.isEmpty) return 'Learner';
    final speakers = <String>[];
    for (final line in lessonData.kaiwa) {
      if (!speakers.contains(line.speakerName)) {
        speakers.add(line.speakerName);
      }
      if (speakers.length >= 2) {
        return speakers[1];
      }
    }
    return speakers.first;
  }

  String _resolvePartnerGender() {
    final learner = learnerSpeaker;
    for (final line in lessonData.kaiwa) {
      if (line.speakerName != learner && line.speakerGender.isNotEmpty) {
        return line.speakerGender;
      }
    }
    return 'female';
  }

  KaiwaLine? _findOpeningPartnerLine({
    required List<KaiwaLine> kaiwa,
    required String learnerSpeaker,
    required int scenarioCursor,
  }) {
    for (final line in kaiwa) {
      if (line.lineOrder >= scenarioCursor &&
          line.speakerName != learnerSpeaker) {
        return line;
      }
      if (line.lineOrder >= scenarioCursor &&
          line.speakerName == learnerSpeaker) {
        return null;
      }
    }
    return null;
  }

  void _logTelemetry({
    required String route,
    required int routerMs,
    int? gatewayMs,
    required int totalToTtsMs,
    int? inputTokens,
    int? outputTokens,
  }) {
    final gwPart = gatewayMs != null ? ' gatewayMs=$gatewayMs' : '';
    final tokPart = (inputTokens != null || outputTokens != null)
        ? ' tokens=${inputTokens ?? 0}/${outputTokens ?? 0}'
        : '';
    debugPrint(
      '[TutorTelemetry] route=$route routerMs=$routerMs$gwPart totalToTtsMs=$totalToTtsMs$tokPart',
    );
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _tts.stop();
    super.dispose();
  }
}
