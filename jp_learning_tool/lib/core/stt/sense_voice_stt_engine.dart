// ignore_for_file: prefer_initializing_formals

import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:record/record.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa_onnx;

import 'stt_engine.dart';
import 'stt_model_manager.dart';

/// On-device Japanese STT using `sherpa_onnx` SenseVoice int8.
///
/// Captures PCM16 16 kHz mono exclusively in RAM (`BytesBuilder`) and decodes
/// inside a background [Isolate] — never writes audio files or sends audio
/// over the network (INV-2, REQ-11).
class SenseVoiceSttEngine implements SttEngine {
  static const int sampleRateHz = 16000;

  final SttModelManager _modelManager;
  final AudioRecorder Function() _recorderFactory;

  AudioRecorder? _recorder;
  StreamSubscription<Uint8List>? _audioSub;
  final BytesBuilder _pcmBuffer = BytesBuilder(copy: false);
  bool _isCapturing = false;

  /// Optional test hook to override microphone permission check.
  @visibleForTesting
  Future<bool> Function()? hasPermissionOverride;

  /// Optional test hook to supply an in-memory PCM16 stream.
  @visibleForTesting
  Future<Stream<Uint8List>> Function()? startPcmStreamOverride;

  /// Optional test hook to intercept stopping the audio stream.
  @visibleForTesting
  Future<void> Function()? stopPcmStreamOverride;

  /// Optional test hook to override `sherpa_onnx` FFI decoding in tests.
  @visibleForTesting
  Future<String> Function(Uint8List pcm16Bytes, SttModelPaths modelPaths)?
      decodePcmOverride;

  SenseVoiceSttEngine({
    required SttModelManager modelManager,
    AudioRecorder Function()? recorderFactory,
  })  : _modelManager = modelManager,
        _recorderFactory = recorderFactory ?? AudioRecorder.new;

  @override
  String get engineId => 'stt_sensevoice';

  @override
  Future<bool> get isReady async {
    return _modelManager.isReady && _modelManager.modelPaths != null;
  }

  AudioRecorder _ensureRecorder() => _recorder ??= _recorderFactory();

  @override
  Future<void> start() async {
    final paths = _modelManager.modelPaths;
    if (!_modelManager.isReady || paths == null) {
      throw const SttEngineException(
        code: 'not_ready',
        messageVi: 'Model nhận giọng nói chưa sẵn sàng.',
      );
    }

    final permitted = await _checkPermission();
    if (!permitted) {
      throw const SttEngineException(
        code: 'permission_denied',
        messageVi:
            'Ứng dụng chưa có quyền micro. Bạn vẫn có thể gõ câu trả lời trực tiếp.',
      );
    }

    await cancel();
    _pcmBuffer.clear();

    try {
      final stream = startPcmStreamOverride != null
          ? await startPcmStreamOverride!()
          : await _ensureRecorder().startStream(
              const RecordConfig(
                encoder: AudioEncoder.pcm16bits,
                sampleRate: sampleRateHz,
                numChannels: 1,
              ),
            );

      _isCapturing = true;
      _audioSub = stream.listen(
        (chunk) {
          if (_isCapturing && chunk.isNotEmpty) {
            _pcmBuffer.add(chunk);
          }
        },
        onError: (_) {
          // Handled on stop if buffer is empty.
        },
      );
    } catch (_) {
      _isCapturing = false;
      _pcmBuffer.clear();
      throw const SttEngineException(
        code: 'capture_failed',
        messageVi: 'Không thể khởi động micro.',
      );
    }
  }

  @override
  Future<SttResult> stop() async {
    if (!_isCapturing) {
      throw const SttEngineException(
        code: 'not_listening',
        messageVi: 'Chưa bắt đầu thu âm.',
      );
    }

    _isCapturing = false;
    await _audioSub?.cancel();
    _audioSub = null;

    try {
      if (stopPcmStreamOverride != null) {
        await stopPcmStreamOverride!();
      } else {
        await _recorder?.stop();
      }
    } catch (_) {
      // Ignore stop errors if we already captured PCM chunks.
    }

    final pcmBytes = _pcmBuffer.takeBytes();
    final paths = _modelManager.modelPaths;
    if (pcmBytes.lengthInBytes < 2 || paths == null) {
      throw const SttEngineException(
        code: 'capture_failed',
        messageVi: 'Không thu được âm thanh. Vui lòng thử lại.',
      );
    }

    try {
      final text = decodePcmOverride != null
          ? await decodePcmOverride!(pcmBytes, paths)
          : await Isolate.run(
              () => _decodeInIsolate(
                pcmBytes: pcmBytes,
                modelPath: paths.modelFilePath,
                tokensPath: paths.tokensFilePath,
              ),
            );

      return SttResult(
        text: text.trim(),
        engine: engineId,
      );
    } catch (e) {
      if (e is SttEngineException) rethrow;
      throw const SttEngineException(
        code: 'decode_failed',
        messageVi: 'Không thể giải mã giọng nói trên máy.',
      );
    }
  }

  @override
  Future<void> cancel() async {
    _isCapturing = false;
    await _audioSub?.cancel();
    _audioSub = null;
    _pcmBuffer.clear();
    try {
      if (stopPcmStreamOverride != null) {
        await stopPcmStreamOverride!();
      } else {
        await _recorder?.stop();
      }
    } catch (_) {
      // Ignore cleanup errors.
    }
  }

  @override
  Future<void> dispose() async {
    await cancel();
    try {
      await _recorder?.dispose();
    } catch (_) {}
    _recorder = null;
  }

  Future<bool> _checkPermission() async {
    if (hasPermissionOverride != null) {
      try {
        return await hasPermissionOverride!();
      } catch (_) {
        return false;
      }
    }
    try {
      return await _ensureRecorder().hasPermission();
    } catch (_) {
      return false;
    }
  }

  static String _decodeInIsolate({
    required Uint8List pcmBytes,
    required String modelPath,
    required String tokensPath,
  }) {
    sherpa_onnx.initBindings();

    final byteData = ByteData.sublistView(pcmBytes);
    final sampleCount = pcmBytes.lengthInBytes ~/ 2;
    final samples = Float32List(sampleCount);
    for (var i = 0; i < sampleCount; i++) {
      samples[i] = byteData.getInt16(i * 2, Endian.little) / 32768.0;
    }

    final config = sherpa_onnx.OfflineRecognizerConfig(
      model: sherpa_onnx.OfflineModelConfig(
        senseVoice: sherpa_onnx.OfflineSenseVoiceModelConfig(
          model: modelPath,
          language: 'ja',
          useInverseTextNormalization: true,
        ),
        tokens: tokensPath,
        numThreads: 2,
        debug: false,
      ),
    );

    final recognizer = sherpa_onnx.OfflineRecognizer(config);
    final stream = recognizer.createStream();
    try {
      stream.acceptWaveform(
        samples: samples,
        sampleRate: sampleRateHz,
      );
      recognizer.decode(stream);
      final result = recognizer.getResult(stream);
      return result.text;
    } finally {
      stream.free();
      recognizer.free();
    }
  }
}
