import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Offline Japanese Text-to-Speech helper with gender voice/pitch & test override support.
class JapaneseTtsService {
  JapaneseTtsService._();

  static final JapaneseTtsService instance = JapaneseTtsService._();

  FlutterTts? _tts;
  bool _initialized = false;
  Map<String, String>? _maleVoice;
  Map<String, String>? _femaleVoice;
  Map<String, String>? _defaultVoice;

  /// Optional test hook to intercept spoken Japanese text without platform TTS.
  @visibleForTesting
  Future<void> Function(String text)? speakerOverride;

  /// Optional test hook to intercept gender-aware speech without platform TTS.
  @visibleForTesting
  Future<void> Function(String text, String gender)? genderSpeakerOverride;

  static const _maleTokens = [
    'male',
    'otoko',
    'ichiro',
    'keita',
    'takumi',
    'daichi',
    'hattori',
    'kentaro',
  ];

  static const _femaleTokens = [
    'female',
    'onna',
    'haruka',
    'ayumi',
    'nanami',
    'kyoko',
    'sayaka',
    'o-ren',
  ];

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    _tts = FlutterTts();
    await _tts!.setLanguage('ja-JP');
    await _tts!.setSpeechRate(0.45);
    await _tts!.setPitch(1.0);
    await _tts!.setVolume(1.0);
    try {
      await _tts!.awaitSpeakCompletion(true);
    } catch (_) {
      // Ignore if platform does not support awaitSpeakCompletion.
    }
    await _loadJapaneseVoices();
    _initialized = true;
  }

  Future<void> _loadJapaneseVoices() async {
    try {
      final rawVoices = await _tts?.getVoices;
      if (rawVoices is! List) return;
      final voices = <Map<String, String>>[];
      for (final item in rawVoices) {
        if (item is Map) {
          voices.add(
            item.map((k, v) => MapEntry(k.toString(), v?.toString() ?? '')),
          );
        }
      }
      final selection = selectJapaneseVoices(voices);
      _maleVoice = selection.male;
      _femaleVoice = selection.female;
      _defaultVoice = selection.fallback;
    } catch (_) {
      // Swallow platform voice-query errors cleanly.
    }
  }

  /// Resolves distinct male/female `ja` voices from platform voice metadata.
  @visibleForTesting
  static ({
    Map<String, String>? male,
    Map<String, String>? female,
    Map<String, String>? fallback,
  }) selectJapaneseVoices(List<Map<String, String>> voices) {
    final jaVoices = voices.where((v) {
      final locale = (v['locale'] ?? '').toLowerCase();
      return locale.startsWith('ja');
    }).toList();

    if (jaVoices.isEmpty) {
      return (male: null, female: null, fallback: null);
    }

    Map<String, String>? male;
    Map<String, String>? female;

    for (final v in jaVoices) {
      final name = (v['name'] ?? '').toLowerCase();
      final genderAttr = (v['gender'] ?? '').toLowerCase();

      final isFemale = genderAttr == 'female' ||
          _femaleTokens.any((token) => name.contains(token));
      final isMale = !isFemale &&
          (genderAttr == 'male' ||
              _maleTokens.any((token) => name.contains(token)));

      if (isFemale && female == null) {
        female = v;
      } else if (isMale && male == null) {
        male = v;
      }
    }

    return (male: male, female: female, fallback: jaVoices.first);
  }

  /// Returns the pitch to use when distinct male/female voices are unavailable.
  @visibleForTesting
  static double pitchForGender(String gender) {
    return gender.toLowerCase() == 'male' ? 0.88 : 1.12;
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
      if (_defaultVoice != null) {
        await _tts?.setVoice(_defaultVoice!);
      } else {
        await _tts?.setLanguage('ja-JP');
      }
      await _tts?.setPitch(1.0);
      await _tts?.speak(trimmed);
    } catch (_) {
      // Ignore platform channel errors in unsupported environments/tests.
    }
  }

  /// Speaks [text] with gender-matched `ja-JP` voice or pitch fallback.
  Future<void> speakWithGender(String text, {required String gender}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    if (genderSpeakerOverride != null) {
      await genderSpeakerOverride!(trimmed, gender);
      return;
    }
    if (speakerOverride != null) {
      await speakerOverride!(trimmed);
      return;
    }

    try {
      await _ensureInitialized();
      await _tts?.stop();

      final hasDistinctVoices = _maleVoice != null && _femaleVoice != null;
      if (hasDistinctVoices) {
        final voice =
            gender.toLowerCase() == 'male' ? _maleVoice! : _femaleVoice!;
        await _tts?.setVoice(voice);
        await _tts?.setPitch(1.0);
      } else {
        await _tts?.setLanguage('ja-JP');
        await _tts?.setPitch(pitchForGender(gender));
      }

      await _tts?.speak(trimmed);
    } catch (_) {
      // Ignore platform channel errors in unsupported environments/tests.
    }
  }

  /// Stops any active TTS playback immediately.
  Future<void> stop() async {
    try {
      await _tts?.stop();
    } catch (_) {
      // Ignore platform channel errors in unsupported environments/tests.
    }
  }
}
