/// Normalized recognition result returned by an on-device or OS [SttEngine].
class SttResult {
  final String text;

  /// Source identifier persisted to `TutorTurns.source`:
  /// `'stt_sensevoice'` or `'stt_os'`.
  final String engine;

  const SttResult({
    required this.text,
    required this.engine,
  });
}

class SttEngineException implements Exception {
  final String code;
  final String messageVi;

  const SttEngineException({
    required this.code,
    required this.messageVi,
  });

  @override
  String toString() => 'SttEngineException($code): $messageVi';
}

/// Pluggable Speech-to-Text engine contract (REQ-11, OQ-1).
abstract interface class SttEngine {
  String get engineId;

  Future<bool> get isReady;

  Future<void> start();

  Future<SttResult> stop();

  Future<void> cancel();

  Future<void> dispose();
}
