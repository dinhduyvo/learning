import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'japanese_tts_service.dart';

/// Session-scoped voice recording & playback helper for Kaiwa Roleplay mode.
class KaiwaRecorderService {
  KaiwaRecorderService._();

  static final KaiwaRecorderService instance = KaiwaRecorderService._();

  AudioRecorder? _recorder;
  AudioPlayer? _player;
  StreamSubscription<void>? _completeSub;
  Completer<bool>? _playCompleter;

  bool _isRecording = false;
  bool _isPlaying = false;
  String? _activeRecordingPath;
  final Set<String> _sessionFiles = <String>{};

  bool get isRecording => _isRecording;
  bool get isPlaying => _isPlaying;

  /// Optional test hook to override microphone permission checks.
  @visibleForTesting
  Future<bool> Function()? hasPermissionOverride;

  /// Optional test hook to intercept recording start without platform channels.
  @visibleForTesting
  Future<bool> Function(String path)? startRecordingOverride;

  /// Optional test hook to intercept recording stop and return the recorded path.
  @visibleForTesting
  Future<String?> Function()? stopRecordingOverride;

  /// Optional test hook to intercept audio playback without platform channels.
  @visibleForTesting
  Future<bool> Function(String path)? playOverride;

  /// Optional test hook to intercept stopping audio playback.
  @visibleForTesting
  Future<void> Function()? stopPlaybackOverride;

  AudioRecorder _ensureRecorder() => _recorder ??= AudioRecorder();

  AudioPlayer _ensurePlayer() {
    if (_player == null) {
      _player = AudioPlayer();
      _completeSub = _player!.onPlayerComplete.listen((_) {
        _isPlaying = false;
        final completer = _playCompleter;
        _playCompleter = null;
        if (completer != null && !completer.isCompleted) {
          completer.complete(true);
        }
      });
    }
    return _player!;
  }

  /// Checks whether microphone permission is granted.
  Future<bool> hasPermission() async {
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

  /// Starts recording user audio for [lineOrder] into a temporary file.
  /// Returns `true` if recording started successfully.
  Future<bool> startRecording(int lineOrder) async {
    await JapaneseTtsService.instance.stop();
    await stopPlayback();

    if (_isRecording) {
      await stopRecording();
    }

    if (startRecordingOverride != null) {
      final path =
          'kaiwa_rec_${lineOrder}_${DateTime.now().millisecondsSinceEpoch}.m4a';
      try {
        final ok = await startRecordingOverride!(path);
        if (ok) {
          _activeRecordingPath = path;
          _isRecording = true;
        }
        return ok;
      } catch (_) {
        _activeRecordingPath = null;
        _isRecording = false;
        return false;
      }
    }

    try {
      final dir = await getTemporaryDirectory();
      final path = p.join(
        dir.path,
        'kaiwa_rec_${lineOrder}_${DateTime.now().millisecondsSinceEpoch}.m4a',
      );
      await _ensureRecorder().start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: path,
      );
      _activeRecordingPath = path;
      _isRecording = true;
      return true;
    } catch (_) {
      _activeRecordingPath = null;
      _isRecording = false;
      return false;
    }
  }

  /// Stops the active recording and returns the recorded file path,
  /// or `null` if no valid non-empty recording was captured.
  Future<String?> stopRecording() async {
    if (!_isRecording) return null;
    _isRecording = false;
    final pendingPath = _activeRecordingPath;
    _activeRecordingPath = null;

    if (stopRecordingOverride != null) {
      try {
        final path = await stopRecordingOverride!();
        if (path == null || path.trim().isEmpty) {
          return null;
        }
        _sessionFiles.add(path);
        return path;
      } catch (_) {
        return null;
      }
    }

    try {
      final stoppedPath = await _ensureRecorder().stop() ?? pendingPath;
      if (stoppedPath == null || stoppedPath.trim().isEmpty) {
        return null;
      }
      final file = File(stoppedPath);
      if (!await file.exists() || await file.length() <= 0) {
        await deleteFile(stoppedPath);
        return null;
      }
      _sessionFiles.add(stoppedPath);
      return stoppedPath;
    } catch (_) {
      if (pendingPath != null) {
        await deleteFile(pendingPath);
      }
      return null;
    }
  }

  /// Plays back the recorded audio at [path] and awaits completion or stop.
  /// Returns `true` if playback completed normally, `false` on error or stop.
  Future<bool> play(String path) async {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return false;

    await JapaneseTtsService.instance.stop();
    if (_isRecording) {
      await stopRecording();
    }
    await stopPlayback();

    _isPlaying = true;
    if (playOverride != null) {
      try {
        return await playOverride!(trimmed);
      } catch (_) {
        return false;
      } finally {
        _isPlaying = false;
      }
    }

    try {
      final file = File(trimmed);
      if (!await file.exists()) {
        _isPlaying = false;
        return false;
      }
      final player = _ensurePlayer();
      final completer = Completer<bool>();
      _playCompleter = completer;
      await player.play(DeviceFileSource(trimmed));
      return await completer.future;
    } catch (_) {
      _isPlaying = false;
      final completer = _playCompleter;
      _playCompleter = null;
      if (completer != null && !completer.isCompleted) {
        completer.complete(false);
      }
      return false;
    }
  }

  /// Stops any active audio playback immediately.
  Future<void> stopPlayback() async {
    _isPlaying = false;
    final completer = _playCompleter;
    _playCompleter = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete(false);
    }

    if (stopPlaybackOverride != null) {
      try {
        await stopPlaybackOverride!();
      } catch (_) {
        // Ignore test hook errors.
      }
      return;
    }

    try {
      await _player?.stop();
    } catch (_) {
      // Ignore platform channel errors in unsupported environments/tests.
    }
  }

  /// Deletes a single temporary recording file, swallowing any errors.
  Future<void> deleteFile(String path) async {
    _sessionFiles.remove(path);
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Swallow file-delete errors cleanly.
    }
  }

  /// Stops any active recording/playback and deletes all session temp files.
  Future<void> cleanupSession([Iterable<String> extraPaths = const []]) async {
    if (_isRecording) {
      await stopRecording();
    }
    await stopPlayback();

    final toDelete = <String>{..._sessionFiles, ...extraPaths};
    _sessionFiles.clear();
    for (final path in toDelete) {
      await deleteFile(path);
    }
  }

  /// Releases underlying native recorder/player resources.
  @visibleForTesting
  Future<void> disposeResources() async {
    await cleanupSession();
    await _completeSub?.cancel();
    _completeSub = null;
    try {
      await _player?.dispose();
    } catch (_) {}
    _player = null;
    try {
      await _recorder?.dispose();
    } catch (_) {}
    _recorder = null;
  }
}
