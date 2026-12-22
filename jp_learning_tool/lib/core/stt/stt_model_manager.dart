// ignore_for_file: prefer_initializing_formals

import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../db/app_database.dart';

const _defaultSttModelVersion = String.fromEnvironment(
  'STT_MODEL_VERSION',
  defaultValue: 'sense-voice-zh-en-ja-ko-yue-int8-2024-07-17',
);

const _defaultSttModelUrl = String.fromEnvironment(
  'STT_MODEL_URL',
  defaultValue:
      'https://github.com/k2-fsa/sherpa-onnx/releases/download/asr-models/sherpa-onnx-sense-voice-zh-en-ja-ko-yue-int8-2024-07-17.tar.bz2',
);

const _defaultSttModelSha256 = String.fromEnvironment(
  'STT_MODEL_SHA256',
  defaultValue: '',
);

/// Specification for the downloadable on-device SenseVoice STT model archive.
class SttModelSpec {
  final String version;
  final String url;
  final String sha256;

  const SttModelSpec({
    this.version = _defaultSttModelVersion,
    this.url = _defaultSttModelUrl,
    this.sha256 = _defaultSttModelSha256,
  });
}

enum SttModelStatus {
  notDownloaded,
  downloading,
  ready,
  error,
}

/// Resolved file paths for an installed SenseVoice model on disk.
class SttModelPaths {
  final String directoryPath;
  final String modelFilePath;
  final String tokensFilePath;

  const SttModelPaths({
    required this.directoryPath,
    required this.modelFilePath,
    required this.tokensFilePath,
  });
}

class SttModelException implements Exception {
  final String message;

  const SttModelException(this.message);

  @override
  String toString() => 'SttModelException: $message';
}

/// Manages downloading, SHA-256 verification, atomic extraction, metadata
/// persistence (`AppMetadata.stt_model_version`), and deletion of the on-device
/// SenseVoice STT model (REQ-12, REQ-13, INV-3).
class SttModelManager extends ChangeNotifier {
  static const metadataVersionKey = 'stt_model_version';

  final AppDatabase? _db;
  final SttModelSpec spec;
  final http.Client _httpClient;
  final bool _ownsHttpClient;
  final Future<Directory> Function() _supportDirProvider;

  SttModelStatus _status = SttModelStatus.notDownloaded;
  double _progress = 0.0;
  String? _errorMessage;
  SttModelPaths? _modelPaths;
  Future<bool>? _inFlightDownload;
  bool _disposed = false;

  SttModelManager({
    AppDatabase? db,
    this.spec = const SttModelSpec(),
    http.Client? httpClient,
    Future<Directory> Function()? supportDirProvider,
  })  : _db = db,
        _httpClient = httpClient ?? http.Client(),
        _ownsHttpClient = httpClient == null,
        _supportDirProvider =
            supportDirProvider ?? getApplicationSupportDirectory;

  SttModelStatus get status => _status;
  double get progress => _progress;
  String? get errorMessage => _errorMessage;
  SttModelPaths? get modelPaths => _modelPaths;
  bool get isReady =>
      _status == SttModelStatus.ready && _modelPaths != null;

  /// Checks local storage and `AppMetadata` to restore ready state if the
  /// current [spec.version] is already installed.
  Future<void> initialize() async {
    if (_inFlightDownload != null || _status == SttModelStatus.downloading) {
      return;
    }
    try {
      final versionDir = await _versionDirectory();
      final resolved = await _resolveInstalledPaths(versionDir);
      if (_inFlightDownload != null || _status == SttModelStatus.downloading) {
        return;
      }
      if (resolved != null) {
        await _writeMetadataVersion(spec.version);
        if (_inFlightDownload != null ||
            _status == SttModelStatus.downloading) {
          return;
        }
        _modelPaths = resolved;
        _status = SttModelStatus.ready;
        _progress = 1.0;
        _errorMessage = null;
      } else {
        _modelPaths = null;
        _status = SttModelStatus.notDownloaded;
        _progress = 0.0;
      }
    } catch (_) {
      if (_inFlightDownload != null || _status == SttModelStatus.downloading) {
        return;
      }
      _modelPaths = null;
      _status = SttModelStatus.notDownloaded;
      _progress = 0.0;
    }
    _safeNotify();
  }

  /// Ensures the model is downloaded, verified, and extracted.
  /// Returns `true` if ready, or `false` on failure (without throwing).
  Future<bool> ensureDownloaded() {
    if (isReady) return Future.value(true);
    final existing = _inFlightDownload;
    if (existing != null) return existing;

    final future = _performDownload();
    _inFlightDownload = future;
    return future.whenComplete(() {
      if (identical(_inFlightDownload, future)) {
        _inFlightDownload = null;
      }
    });
  }

  Future<bool> _performDownload() async {
    _status = SttModelStatus.downloading;
    _progress = 0.0;
    _errorMessage = null;
    _safeNotify();

    final modelsRoot = await _modelsRootDirectory();
    await modelsRoot.create(recursive: true);

    final partFile = File(p.join(modelsRoot.path, '${spec.version}.tar.bz2.part'));
    final stagingDir = Directory(p.join(modelsRoot.path, '${spec.version}.staging'));
    final finalDir = Directory(p.join(modelsRoot.path, spec.version));

    try {
      // If files already exist on disk, reuse them without re-downloading.
      final alreadyInstalled = await _resolveInstalledPaths(finalDir);
      if (alreadyInstalled != null) {
        await _writeMetadataVersion(spec.version);
        _modelPaths = alreadyInstalled;
        _status = SttModelStatus.ready;
        _progress = 1.0;
        _safeNotify();
        return true;
      }

      if (await partFile.exists()) {
        await partFile.delete();
      }
      if (await stagingDir.exists()) {
        await stagingDir.delete(recursive: true);
      }

      final request = http.Request('GET', Uri.parse(spec.url));
      final response = await _httpClient.send(request);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw SttModelException(
          'Không thể tải model nhận giọng nói (HTTP ${response.statusCode}).',
        );
      }

      final totalBytes = response.contentLength ?? -1;
      var receivedBytes = 0;

      final digestSink = _DigestSink();
      final shaInput = sha256.startChunkedConversion(digestSink);
      final fileSink = partFile.openWrite();

      try {
        await for (final chunk in response.stream) {
          fileSink.add(chunk);
          shaInput.add(chunk);
          receivedBytes += chunk.length;
          if (totalBytes > 0) {
            final nextProgress = (receivedBytes / totalBytes).clamp(0.0, 0.99);
            if ((nextProgress - _progress).abs() >= 0.01) {
              _progress = nextProgress;
              _safeNotify();
            }
          }
        }
        await fileSink.flush();
      } finally {
        await fileSink.close();
      }
      shaInput.close();

      final actualSha = digestSink.digest.toString().toLowerCase();
      final expectedSha = spec.sha256.trim().toLowerCase();
      if (expectedSha.isNotEmpty && actualSha != expectedSha) {
        throw const SttModelException(
          'Tệp model không khớp mã kiểm tra SHA-256.',
        );
      }

      await stagingDir.create(recursive: true);
      final archivePath = partFile.path;
      final stagingPath = stagingDir.path;
      await Isolate.run(() async {
        await extractFileToDisk(archivePath, stagingPath);
      });

      final extractedPaths = await _resolveInstalledPaths(stagingDir);
      if (extractedPaths == null) {
        throw const SttModelException(
          'Gói model giải nén thiếu tệp model hoặc tokens.txt.',
        );
      }

      // Move extracted model folder atomically into finalDir.
      if (await finalDir.exists()) {
        await finalDir.delete(recursive: true);
      }
      final extractedRootDir = Directory(extractedPaths.directoryPath);
      await extractedRootDir.rename(finalDir.path);

      if (await stagingDir.exists()) {
        await stagingDir.delete(recursive: true);
      }
      if (await partFile.exists()) {
        await partFile.delete();
      }

      final finalPaths = await _resolveInstalledPaths(finalDir);
      if (finalPaths == null) {
        throw const SttModelException(
          'Không tìm thấy tệp model sau khi cài đặt.',
        );
      }

      await _writeMetadataVersion(spec.version);
      _modelPaths = finalPaths;
      _status = SttModelStatus.ready;
      _progress = 1.0;
      _errorMessage = null;
      _safeNotify();
      return true;
    } catch (e) {
      await _cleanupTempArtifacts(partFile: partFile, stagingDir: stagingDir);
      _modelPaths = null;
      _status = SttModelStatus.error;
      _progress = 0.0;
      _errorMessage = e is SttModelException
          ? e.message
          : 'Không thể tải model nhận giọng nói. Đang dùng nhận dạng hệ thống.';
      _safeNotify();
      return false;
    }
  }

  /// Deletes all downloaded STT model files and removes `AppMetadata.stt_model_version`.
  Future<void> deleteModel() async {
    try {
      final root = await _modelsRootDirectory();
      if (await root.exists()) {
        await root.delete(recursive: true);
      }
    } catch (_) {
      // Ignore file-system cleanup errors.
    }

    await _deleteMetadataVersion();
    _modelPaths = null;
    _status = SttModelStatus.notDownloaded;
    _progress = 0.0;
    _errorMessage = null;
    _safeNotify();
  }

  Future<Directory> _modelsRootDirectory() async {
    final supportDir = await _supportDirProvider();
    return Directory(p.join(supportDir.path, 'stt_models'));
  }

  Future<Directory> _versionDirectory() async {
    final root = await _modelsRootDirectory();
    return Directory(p.join(root.path, spec.version));
  }

  Future<SttModelPaths?> _resolveInstalledPaths(Directory baseDir) async {
    if (!await baseDir.exists()) return null;

    String? modelPath;
    String? tokensPath;
    String? foundDir;

    await for (final entity in baseDir.list(recursive: true, followLinks: false)) {
      if (entity is! File) continue;
      final name = p.basename(entity.path);
      if (name == 'model.int8.onnx' ||
          (name == 'model.onnx' && modelPath == null)) {
        modelPath = entity.path;
        foundDir = p.dirname(entity.path);
      } else if (name == 'tokens.txt') {
        tokensPath = entity.path;
      }
    }

    if (modelPath == null || tokensPath == null || foundDir == null) {
      return null;
    }
    return SttModelPaths(
      directoryPath: foundDir,
      modelFilePath: modelPath,
      tokensFilePath: tokensPath,
    );
  }

  Future<void> _cleanupTempArtifacts({
    required File partFile,
    required Directory stagingDir,
  }) async {
    try {
      if (await partFile.exists()) {
        await partFile.delete();
      }
    } catch (_) {}
    try {
      if (await stagingDir.exists()) {
        await stagingDir.delete(recursive: true);
      }
    } catch (_) {}
  }

  Future<void> _writeMetadataVersion(String version) async {
    final db = _db;
    if (db == null) return;
    await db.into(db.appMetadata).insertOnConflictUpdate(
          AppMetadataCompanion.insert(
            key: metadataVersionKey,
            value: version,
          ),
        );
  }

  Future<void> _deleteMetadataVersion() async {
    final db = _db;
    if (db == null) return;
    await (db.delete(db.appMetadata)
          ..where((t) => t.key.equals(metadataVersionKey)))
        .go();
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    if (_ownsHttpClient) {
      _httpClient.close();
    }
    super.dispose();
  }
}

class _DigestSink implements Sink<Digest> {
  Digest? _digest;

  Digest get digest => _digest!;

  @override
  void add(Digest data) {
    _digest = data;
  }

  @override
  void close() {}
}
