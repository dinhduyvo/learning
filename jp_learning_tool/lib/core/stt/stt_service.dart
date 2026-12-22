import '../audio/japanese_tts_service.dart';
import '../audio/kaiwa_recorder_service.dart';
import 'os_stt_engine.dart';
import 'sense_voice_stt_engine.dart';
import 'stt_engine.dart';
import 'stt_model_manager.dart';

/// Coordinates on-device STT (`SenseVoiceSttEngine`) and OS fallback
/// (`OsSttEngine`), ensuring TTS/playback is stopped before listening (REQ-11, REQ-13).
class SttService {
  final SttEngine _senseVoiceEngine;
  final SttEngine _osEngine;
  final JapaneseTtsService _ttsService;
  final KaiwaRecorderService _kaiwaRecorderService;

  SttEngine? _activeEngine;
  bool _isListening = false;

  SttService({
    required SttModelManager modelManager,
    SttEngine? senseVoiceEngine,
    SttEngine? osEngine,
    JapaneseTtsService? ttsService,
    KaiwaRecorderService? kaiwaRecorderService,
  })  : _senseVoiceEngine =
            senseVoiceEngine ?? SenseVoiceSttEngine(modelManager: modelManager),
        _osEngine = osEngine ?? OsSttEngine(),
        _ttsService = ttsService ?? JapaneseTtsService.instance,
        _kaiwaRecorderService =
            kaiwaRecorderService ?? KaiwaRecorderService.instance;

  bool get isListening => _isListening;
  String? get activeEngineId => _activeEngine?.engineId;

  /// Stops active TTS/playback and starts listening with SenseVoice when ready,
  /// automatically falling back to OS STT if SenseVoice is not ready or fails
  /// to start (REQ-11, REQ-13).
  Future<void> startListening() async {
    await _ttsService.stop();
    await _kaiwaRecorderService.stopPlayback();

    if (_isListening) {
      await cancelListening();
    }

    final senseVoiceReady = await _senseVoiceEngine.isReady;

    if (senseVoiceReady) {
      try {
        await _senseVoiceEngine.start();
        _activeEngine = _senseVoiceEngine;
        _isListening = true;
        return;
      } on SttEngineException catch (e) {
        if (e.code == 'permission_denied') {
          rethrow;
        }
        // Fall through to OS STT fallback on SenseVoice start failure.
      } catch (_) {
        // Fall through to OS STT fallback.
      }
    }

    await _osEngine.start();
    _activeEngine = _osEngine;
    _isListening = true;
  }

  /// Stops the active recognition session and returns [SttResult].
  Future<SttResult> stopListening() async {
    final engine = _activeEngine;
    _activeEngine = null;
    _isListening = false;

    if (engine == null) {
      throw const SttEngineException(
        code: 'not_listening',
        messageVi: 'Chưa bắt đầu thu âm.',
      );
    }

    return await engine.stop();
  }

  Future<void> cancelListening() async {
    final engine = _activeEngine;
    _activeEngine = null;
    _isListening = false;
    if (engine != null) {
      await engine.cancel();
    }
  }

  Future<void> dispose() async {
    await cancelListening();
    await _senseVoiceEngine.dispose();
    await _osEngine.dispose();
  }
}
