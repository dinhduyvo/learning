import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Offline Japanese Text-to-Speech helper with test override support.
class JapaneseTtsService {
  JapaneseTtsService._();

  static final JapaneseTtsService instance = JapaneseTtsService._();

  FlutterTts? _tts;
  bool _initialized = false;

  /// Optional test hook to intercept spoken Japanese text without platform TTS.
  @visibleForTesting
  Future<void> Function(String text)? speakerOverride;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    _tts = FlutterTts();
    await _tts!.setLanguage('ja-JP');
    await _tts!.setSpeechRate(0.45);
    await _tts!.setPitch(1.0);
    await _tts!.setVolume(1.0);
    _initialized = true;
  }

  /// Speaks [text] in Japanese (`ja-JP`). No-ops if [text] is blank.
  Future<void> speak(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    if (speakerOverride != null) {
      await speakerOverride!(trimmed);
      return;
    }

    try {
      await _ensureInitialized();
      await _tts?.stop();
      await _tts?.speak(trimmed);
    } catch (_) {
      // Ignore platform channel errors in unsupported environments/tests.
    }
  }
}
