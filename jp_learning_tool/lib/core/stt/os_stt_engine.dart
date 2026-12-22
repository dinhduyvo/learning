import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'stt_engine.dart';

/// Fallback OS Speech-to-Text engine using `speech_to_text` (`ja-JP`).
class OsSttEngine implements SttEngine {
  final SpeechToText Function() _speechFactory;

  SpeechToText? _speech;
  bool _initialized = false;
  bool _available = false;
  bool _isListening = false;
  String _lastTranscript = '';
  Completer<void>? _finalResultCompleter;

  /// Optional test hook to override `SpeechToText.initialize()`.
  @visibleForTesting
  Future<bool> Function()? initializeOverride;

  /// Optional test hook to intercept `SpeechToText.listen()`.
  @visibleForTesting
  Future<void> Function(
    void Function(String text, bool isFinal) onResult,
  )? startListenOverride;

  /// Optional test hook to intercept `SpeechToText.stop()`.
  @visibleForTesting
  Future<String?> Function()? stopListenOverride;

  /// Optional test hook to intercept `SpeechToText.cancel()`.
  @visibleForTesting
  Future<void> Function()? cancelListenOverride;

  OsSttEngine({SpeechToText Function()? speechFactory})
      : _speechFactory = speechFactory ?? SpeechToText.new;

  @override
  String get engineId => 'stt_os';

  @override
  Future<bool> get isReady async {
    if (initializeOverride != null) {
      return await initializeOverride!();
    }
    return _initialized ? _available : true;
  }

  Future<bool> _ensureInitialized() async {
    if (initializeOverride != null) {
      try {
        _available = await initializeOverride!();
        _initialized = true;
        return _available;
      } catch (_) {
        _available = false;
        return false;
      }
    }

    if (_initialized && _available) return true;
    try {
      _speech ??= _speechFactory();
      _available = await _speech!.initialize(
        onError: (_) {
          final completer = _finalResultCompleter;
          if (completer != null && !completer.isCompleted) {
            completer.complete();
          }
        },
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            final completer = _finalResultCompleter;
            if (completer != null && !completer.isCompleted) {
              completer.complete();
            }
          }
        },
      );
      _initialized = true;
      return _available;
    } catch (_) {
      _available = false;
      return false;
    }
  }

  @override
  Future<void> start() async {
    final ok = await _ensureInitialized();
    if (!ok) {
      throw const SttEngineException(
        code: 'unavailable',
        messageVi:
            'Nhận dạng giọng nói hệ thống không khả dụng hoặc chưa được cấp quyền.',
      );
    }

    _lastTranscript = '';
    _finalResultCompleter = Completer<void>();
    _isListening = true;

    try {
      if (startListenOverride != null) {
        await startListenOverride!((text, isFinal) {
          _lastTranscript = text;
          if (isFinal) {
            final completer = _finalResultCompleter;
            if (completer != null && !completer.isCompleted) {
              completer.complete();
            }
          }
        });
        return;
      }

      await _speech!.listen(
        listenOptions: SpeechListenOptions(
          localeId: 'ja-JP',
          listenMode: ListenMode.confirmation,
          partialResults: true,
        ),
        onResult: (result) {
          _lastTranscript = result.recognizedWords;
          if (result.finalResult) {
            final completer = _finalResultCompleter;
            if (completer != null && !completer.isCompleted) {
              completer.complete();
            }
          }
        },
      );
    } catch (_) {
      _isListening = false;
      throw const SttEngineException(
        code: 'capture_failed',
        messageVi: 'Không thể khởi động nhận dạng giọng nói hệ thống.',
      );
    }
  }

  @override
  Future<SttResult> stop() async {
    if (!_isListening) {
      throw const SttEngineException(
        code: 'not_listening',
        messageVi: 'Chưa bắt đầu thu âm.',
      );
    }
    _isListening = false;

    if (stopListenOverride != null) {
      final overridden = await stopListenOverride!();
      final text = (overridden ?? _lastTranscript).trim();
      return SttResult(text: text, engine: engineId);
    }

    try {
      await _speech?.stop();
      final completer = _finalResultCompleter;
      if (completer != null && !completer.isCompleted) {
        await completer.future.timeout(
          const Duration(milliseconds: 400),
          onTimeout: () {},
        );
      }
    } catch (_) {
      // Return whatever transcript was already received.
    }

    return SttResult(
      text: _lastTranscript.trim(),
      engine: engineId,
    );
  }

  @override
  Future<void> cancel() async {
    _isListening = false;
    _lastTranscript = '';
    final completer = _finalResultCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
    _finalResultCompleter = null;

    if (cancelListenOverride != null) {
      await cancelListenOverride!();
      return;
    }

    try {
      await _speech?.cancel();
    } catch (_) {}
  }

  @override
  Future<void> dispose() async {
    await cancel();
  }
}
