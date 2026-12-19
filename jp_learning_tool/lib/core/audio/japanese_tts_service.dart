import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Offline Japanese Text-to-Speech helper with gender voice/pitch & test override support.
class JapaneseTtsService {
  JapaneseTtsService._();

  static final JapaneseTtsService instance = JapaneseTtsService._();

  FlutterTts? _tts;
  bool _initialized = false;
  bool _voicesLoaded = false;
  bool _hasAnyVoice = false;
  Map<String, String>? _maleVoice;
  Map<String, String>? _femaleVoice;
  Map<String, String>? _defaultVoice;
  Map<String, String>? _enMaleVoice;
  Map<String, String>? _enFemaleVoice;
  Map<String, String>? _enDefaultVoice;

  /// Optional test hook to intercept spoken text with its language code.
  @visibleForTesting
  Future<void> Function(String text, String languageCode)?
      languageSpeakerOverride;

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
    await _loadVoices();
    _initialized = true;
  }

  Future<void> _loadVoices() async {
    try {
      final rawVoices = await _tts?.getVoices;
      if (rawVoices is! List) return;
      _voicesLoaded = true;
      _hasAnyVoice = rawVoices.isNotEmpty;
      final voices = <Map<String, String>>[];
      for (final item in rawVoices) {
        if (item is Map) {
          voices.add(
            item.map((k, v) => MapEntry(k.toString(), v?.toString() ?? '')),
          );
        }
      }
      final jaSelection = selectVoicesForLanguage(voices, 'ja');
      _maleVoice = jaSelection.male;
      _femaleVoice = jaSelection.female;
      _defaultVoice = jaSelection.fallback;

      final enSelection = selectVoicesForLanguage(voices, 'en');
      _enMaleVoice = enSelection.male;
      _enFemaleVoice = enSelection.female;
      _enDefaultVoice = enSelection.fallback;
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
  }) selectJapaneseVoices(List<Map<String, String>> voices) =>
      selectVoicesForLanguage(voices, 'ja');

  /// Resolves distinct male/female voices matching [languagePrefix] (e.g. `'ja'`, `'en'`).
  @visibleForTesting
  static ({
    Map<String, String>? male,
    Map<String, String>? female,
    Map<String, String>? fallback,
  }) selectVoicesForLanguage(
    List<Map<String, String>> voices,
    String languagePrefix,
  ) {
    final prefix = languagePrefix.toLowerCase();
    final matchedVoices = voices.where((v) {
      final locale = (v['locale'] ?? '').toLowerCase();
      return locale.startsWith(prefix);
    }).toList();

    if (matchedVoices.isEmpty) {
      return (male: null, female: null, fallback: null);
    }

    Map<String, String>? male;
    Map<String, String>? female;

    for (final v in matchedVoices) {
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

    return (male: male, female: female, fallback: matchedVoices.first);
  }

  /// Returns the pitch to use when distinct male/female voices are unavailable.
  @visibleForTesting
  static double pitchForGender(String gender) {
    return gender.toLowerCase() == 'male' ? 0.88 : 1.12;
  }

  /// Speaks [text] in [languageCode] (defaults to `'ja-JP'`).
  /// Returns `true` if speech succeeded, or `false` if [text] is blank,
  /// voice pack is missing, or platform TTS failed.
  Future<bool> speak(String text, {String languageCode = 'ja-JP'}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;

    if (languageSpeakerOverride != null) {
      await languageSpeakerOverride!(trimmed, languageCode);
      return true;
    }
    if (speakerOverride != null) {
      await speakerOverride!(trimmed);
      return true;
    }

    try {
      await _ensureInitialized();
      await _tts?.stop();
      final isEnglish = languageCode.toLowerCase().startsWith('en');
      final defaultVoice = isEnglish ? _enDefaultVoice : _defaultVoice;
      if (defaultVoice != null) {
        await _tts?.setVoice(defaultVoice);
      } else {
        if (!await _isLanguageSupported(languageCode)) {
          return false;
        }
        await _tts?.setLanguage(languageCode);
      }
      await _tts?.setPitch(1.0);
      final result = await _tts?.speak(trimmed);
      return result != 0 && result != false;
    } catch (_) {
      return false;
    }
  }

  /// Speaks [text] with gender-matched voice or pitch fallback for [languageCode].
  /// Returns `true` if speech succeeded, or `false` if [text] is blank,
  /// voice pack is missing, or platform TTS failed.
  Future<bool> speakWithGender(
    String text, {
    required String gender,
    String languageCode = 'ja-JP',
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;

    if (genderSpeakerOverride != null) {
      await genderSpeakerOverride!(trimmed, gender);
      return true;
    }
    if (languageSpeakerOverride != null) {
      await languageSpeakerOverride!(trimmed, languageCode);
      return true;
    }
    if (speakerOverride != null) {
      await speakerOverride!(trimmed);
      return true;
    }

    try {
      await _ensureInitialized();
      await _tts?.stop();

      final isEnglish = languageCode.toLowerCase().startsWith('en');
      final maleVoice = isEnglish ? _enMaleVoice : _maleVoice;
      final femaleVoice = isEnglish ? _enFemaleVoice : _femaleVoice;
      final defaultVoice = isEnglish ? _enDefaultVoice : _defaultVoice;

      if (maleVoice != null && femaleVoice != null) {
        final voice =
            gender.toLowerCase() == 'male' ? maleVoice : femaleVoice;
        await _tts?.setVoice(voice);
        await _tts?.setPitch(1.0);
      } else {
        if (defaultVoice != null) {
          await _tts?.setVoice(defaultVoice);
        } else {
          if (!await _isLanguageSupported(languageCode)) {
            return false;
          }
          await _tts?.setLanguage(languageCode);
        }
        await _tts?.setPitch(pitchForGender(gender));
      }

      final result = await _tts?.speak(trimmed);
      return result != 0 && result != false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _isLanguageSupported(String languageCode) async {
    try {
      final available = await _tts?.isLanguageAvailable(languageCode);
      if (available == false || available == 0) {
        return false;
      }
    } catch (_) {
      // Ignore if platform does not support isLanguageAvailable.
    }
    if (_voicesLoaded && _hasAnyVoice) {
      // Voices were returned by the platform, yet no voice matched this language.
      return false;
    }
    return true;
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
