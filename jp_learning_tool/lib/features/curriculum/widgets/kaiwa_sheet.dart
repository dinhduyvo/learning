import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/audio/japanese_tts_service.dart';
import '../../../core/audio/kaiwa_recorder_service.dart';
import '../../../core/db/app_database.dart';
import '../../../core/settings/display_settings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/furigana_text.dart';
import '../../../core/widgets/study_sheet_header.dart';

enum KaiwaMode { study, roleplay }

class KaiwaCharacter {
  final String name;
  final String gender;

  const KaiwaCharacter({required this.name, required this.gender});
}

class KaiwaSheet extends StatefulWidget {
  final String lessonTitle;
  final List<KaiwaLine> lines;
  final KaiwaMode initialMode;
  final Map<String, String> readings;
  final bool isKaiwaDone;
  final FutureOr<void> Function(bool)? onToggleKaiwaDone;
  final String languageCode;

  const KaiwaSheet({
    super.key,
    required this.lessonTitle,
    required this.lines,
    this.initialMode = KaiwaMode.study,
    this.readings = const {},
    this.isKaiwaDone = false,
    this.onToggleKaiwaDone,
    this.languageCode = 'ja-JP',
  });

  @override
  State<KaiwaSheet> createState() => _KaiwaSheetState();
}

class _KaiwaSheetState extends State<KaiwaSheet> {
  late KaiwaMode _mode;
  late bool _isKaiwaDone;
  bool _isSavingKaiwaDone = false;

  // Study mode state
  bool _isPlayingAll = false;
  int? _activeStudyIndex;
  int _playbackToken = 0;

  // Roleplay mode state
  late final List<KaiwaCharacter> _characters;
  late String _selectedCharacter;
  bool _roleplayStarted = false;
  bool _roleplayFinished = false;
  int _roleplayIndex = 0;
  bool _isMachineSpeaking = false;
  bool _showRoleplayHint = true;
  bool _isRecordingTurn = false;
  bool _isRecordingBusy = false;
  int _recordingToken = 0;
  Future<void>? _stopRecordingFuture;
  bool _isReplayingDialogue = false;
  int? _activeReplayIndex;
  final Map<int, String> _recordedPaths = <int, String>{};
  late final List<GlobalKey> _roleplayLineKeys;

  bool get _hasRecordedProgress => _roleplayStarted && !_roleplayFinished;

  Future<void> _confirmExit() async {
    final confirmed = await showStudyExitDialog(context);
    if (confirmed && mounted) {
      await _cleanupSessionAudio();
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _isKaiwaDone = widget.isKaiwaDone;
    final seen = <String>{};
    final chars = <KaiwaCharacter>[];
    for (final line in widget.lines) {
      if (seen.add(line.speakerName)) {
        chars.add(
          KaiwaCharacter(name: line.speakerName, gender: line.speakerGender),
        );
      }
    }
    _characters = chars;
    _selectedCharacter = chars.isNotEmpty ? chars.first.name : '';
    _roleplayLineKeys = List.generate(widget.lines.length, (_) => GlobalKey());
  }

  void _scrollToRoleplayLine(int index) {
    if (index < 0 || index >= _roleplayLineKeys.length) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _roleplayLineKeys[index].currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          alignment: 0.3,
        );
      }
    });
  }

  @override
  void dispose() {
    _playbackToken++;
    _recordingToken++;
    JapaneseTtsService.instance.stop();
    KaiwaRecorderService.instance.cleanupSession(_recordedPaths.values.toList());
    _recordedPaths.clear();
    super.dispose();
  }

  Future<void> _cleanupSessionAudio() async {
    _playbackToken++;
    _recordingToken++;
    final paths = _recordedPaths.values.toList();
    _recordedPaths.clear();
    await JapaneseTtsService.instance.stop();
    await KaiwaRecorderService.instance.cleanupSession(paths);
  }

  Future<void> _stopPlayback() async {
    _playbackToken++;
    await JapaneseTtsService.instance.stop();
    await KaiwaRecorderService.instance.stopPlayback();
    if (!mounted) return;
    setState(() {
      _isPlayingAll = false;
      _activeStudyIndex = null;
      _isMachineSpeaking = false;
      _isReplayingDialogue = false;
      _activeReplayIndex = null;
    });
  }

  void _showTtsError() {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(
        content: Text(
          'Không thể phát âm thanh. Vui lòng kiểm tra gói giọng đọc TTS trên thiết bị.',
        ),
      ),
    );
  }

  void _showRecordingNotice(String message) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _handleToggleKaiwaDone() async {
    if (_isSavingKaiwaDone) return;
    final prev = _isKaiwaDone;
    final next = !prev;
    setState(() {
      _isSavingKaiwaDone = true;
      _isKaiwaDone = next;
    });
    try {
      await widget.onToggleKaiwaDone?.call(next);
    } catch (_) {
      if (mounted) {
        setState(() => _isKaiwaDone = prev);
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text(
              'Không thể cập nhật trạng thái hội thoại. Vui lòng thử lại.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSavingKaiwaDone = false);
      }
    }
  }

  Future<void> _playSingleLine(int index) async {
    final token = ++_playbackToken;
    await KaiwaRecorderService.instance.stopPlayback();
    final line = widget.lines[index];
    setState(() {
      _isPlayingAll = false;
      _activeStudyIndex = index;
    });

    bool ok = false;
    try {
      ok = await JapaneseTtsService.instance.speakWithGender(
        line.textJp,
        gender: line.speakerGender,
        languageCode: widget.languageCode,
      );
    } catch (_) {
      ok = false;
    }

    if (!mounted || token != _playbackToken) return;
    if (!ok) {
      _showTtsError();
    }
    setState(() {
      if (_activeStudyIndex == index) {
        _activeStudyIndex = null;
      }
    });
  }

  Future<void> _playAllLines() async {
    if (widget.lines.isEmpty) return;
    final token = ++_playbackToken;
    await KaiwaRecorderService.instance.stopPlayback();
    setState(() {
      _isPlayingAll = true;
      _activeStudyIndex = 0;
    });

    for (var i = 0; i < widget.lines.length; i++) {
      if (!mounted || token != _playbackToken) return;
      setState(() => _activeStudyIndex = i);

      final line = widget.lines[i];
      bool ok = false;
      try {
        ok = await JapaneseTtsService.instance.speakWithGender(
          line.textJp,
          gender: line.speakerGender,
          languageCode: widget.languageCode,
        );
      } catch (_) {
        ok = false;
      }
      if (!mounted || token != _playbackToken) return;
      if (!ok) {
        setState(() {
          _isPlayingAll = false;
          _activeStudyIndex = null;
        });
        _showTtsError();
        return;
      }
    }

    if (!mounted || token != _playbackToken) return;
    setState(() {
      _isPlayingAll = false;
      _activeStudyIndex = null;
    });
  }

  void _switchMode(KaiwaMode nextMode) {
    if (_mode == nextMode) return;
    _cleanupSessionAudio();
    setState(() {
      _mode = nextMode;
      _isPlayingAll = false;
      _activeStudyIndex = null;
      _isMachineSpeaking = false;
      _isRecordingTurn = false;
      _isReplayingDialogue = false;
      _activeReplayIndex = null;
      if (nextMode == KaiwaMode.study) {
        _roleplayStarted = false;
        _roleplayFinished = false;
        _roleplayIndex = 0;
      }
    });
  }

  Future<void> _startRoleplay() async {
    if (widget.lines.isEmpty) return;
    final cleanupFuture = _cleanupSessionAudio();
    final token = _playbackToken;
    await cleanupFuture;
    if (!mounted || token != _playbackToken) return;
    setState(() {
      _roleplayStarted = true;
      _roleplayFinished = false;
      _roleplayIndex = 0;
      _isMachineSpeaking = false;
      _isRecordingTurn = false;
      _isReplayingDialogue = false;
      _activeReplayIndex = null;
    });
    if (!mounted || !_roleplayStarted || token != _playbackToken) return;
    await _processCurrentRoleplayTurn();
  }

  void _resetRoleplay() {
    _cleanupSessionAudio();
    setState(() {
      _roleplayStarted = false;
      _roleplayFinished = false;
      _roleplayIndex = 0;
      _isMachineSpeaking = false;
      _isRecordingTurn = false;
      _isReplayingDialogue = false;
      _activeReplayIndex = null;
    });
  }

  Future<void> _processCurrentRoleplayTurn() async {
    if (!mounted || !_roleplayStarted || _roleplayFinished) return;
    if (_roleplayIndex >= widget.lines.length) {
      setState(() {
        _roleplayFinished = true;
        _isMachineSpeaking = false;
      });
      return;
    }

    final currentLine = widget.lines[_roleplayIndex];
    _scrollToRoleplayLine(_roleplayIndex);
    if (currentLine.speakerName == _selectedCharacter) {
      // User's turn: pause and wait for manual tap-to-advance.
      setState(() => _isMachineSpeaking = false);
      return;
    }

    // Machine turn: speak with character's gender, then auto-advance.
    final token = ++_playbackToken;
    await KaiwaRecorderService.instance.stopPlayback();
    if (!mounted || token != _playbackToken || !_roleplayStarted) return;
    setState(() {
      _isMachineSpeaking = true;
      _activeReplayIndex = null;
    });

    bool ok = false;
    try {
      ok = await JapaneseTtsService.instance.speakWithGender(
        currentLine.textJp,
        gender: currentLine.speakerGender,
        languageCode: widget.languageCode,
      );
    } catch (_) {
      ok = false;
    }

    if (!mounted || token != _playbackToken || !_roleplayStarted) return;
    if (!ok) {
      setState(() => _isMachineSpeaking = false);
      _showTtsError();
      return;
    }
    _advanceRoleplayTurn();
  }

  Future<void> _startTurnRecording() async {
    if (_isRecordingBusy || _isRecordingTurn || _stopRecordingFuture != null) {
      return;
    }
    if (_mode != KaiwaMode.roleplay ||
        !_roleplayStarted ||
        _roleplayFinished) {
      return;
    }
    final turnIndex = _roleplayIndex;
    final currentLine = widget.lines[turnIndex];
    final token = ++_recordingToken;
    _isRecordingBusy = true;
    try {
      final hasPerm = await KaiwaRecorderService.instance.hasPermission();
      if (!mounted ||
          token != _recordingToken ||
          _mode != KaiwaMode.roleplay ||
          !_roleplayStarted ||
          _roleplayFinished ||
          _roleplayIndex != turnIndex) {
        return;
      }
      if (!hasPerm) {
        _showRecordingNotice(
          'Không có quyền micro. Bạn vẫn có thể tiếp tục hội thoại.',
        );
        return;
      }

      _playbackToken++;
      setState(() {
        _isReplayingDialogue = false;
        _activeReplayIndex = null;
      });
      final started = await KaiwaRecorderService.instance.startRecording(
        currentLine.lineOrder,
      );
      if (!mounted ||
          token != _recordingToken ||
          _mode != KaiwaMode.roleplay ||
          !_roleplayStarted ||
          _roleplayFinished ||
          _roleplayIndex != turnIndex) {
        if (started) {
          final strayPath =
              await KaiwaRecorderService.instance.stopRecording();
          if (strayPath != null) {
            await KaiwaRecorderService.instance.deleteFile(strayPath);
          }
        }
        return;
      }
      if (!started) {
        _showRecordingNotice(
          'Không thể bắt đầu ghi âm. Bạn vẫn có thể tiếp tục hội thoại.',
        );
        return;
      }
      setState(() => _isRecordingTurn = true);
    } finally {
      _isRecordingBusy = false;
    }
  }

  Future<void> _stopTurnRecording() async {
    final inFlightStop = _stopRecordingFuture;
    if (inFlightStop != null) {
      await inFlightStop;
      return;
    }
    if (!_isRecordingTurn) return;

    final currentLine = widget.lines[_roleplayIndex];
    final future = () async {
      _isRecordingBusy = true;
      try {
        final path = await KaiwaRecorderService.instance.stopRecording();
        if (!mounted) return;
        setState(() {
          _isRecordingTurn = false;
          if (path != null) {
            final previous = _recordedPaths[currentLine.lineOrder];
            if (previous != null && previous != path) {
              KaiwaRecorderService.instance.deleteFile(previous);
            }
            _recordedPaths[currentLine.lineOrder] = path;
          }
        });
      } finally {
        _isRecordingBusy = false;
        _stopRecordingFuture = null;
      }
    }();
    _stopRecordingFuture = future;
    await future;
  }

  Future<void> _toggleRecordedLinePlayback(int index) async {
    if (_isRecordingTurn) return;
    if (_activeReplayIndex == index && !_isReplayingDialogue) {
      await _stopPlayback();
      return;
    }
    final line = widget.lines[index];
    final path = _recordedPaths[line.lineOrder];
    if (path == null) return;

    final token = ++_playbackToken;
    setState(() {
      _isReplayingDialogue = false;
      _activeReplayIndex = index;
    });
    _scrollToRoleplayLine(index);

    final ok = await KaiwaRecorderService.instance.play(path);
    if (!mounted || token != _playbackToken) return;
    setState(() {
      if (_activeReplayIndex == index) {
        _activeReplayIndex = null;
      }
    });
    if (!ok) {
      _showRecordingNotice('Không thể phát lại bản ghi âm.');
    }
  }

  Future<void> _replayFullDialogue() async {
    if (widget.lines.isEmpty) return;
    final token = ++_playbackToken;
    setState(() {
      _isReplayingDialogue = true;
      _activeReplayIndex = 0;
    });

    for (var i = 0; i < widget.lines.length; i++) {
      if (!mounted || token != _playbackToken) return;
      setState(() => _activeReplayIndex = i);
      _scrollToRoleplayLine(i);

      final line = widget.lines[i];
      final isUserLine = line.speakerName == _selectedCharacter;
      if (isUserLine) {
        final path = _recordedPaths[line.lineOrder];
        if (path == null) continue;
        final ok = await KaiwaRecorderService.instance.play(path);
        if (!mounted || token != _playbackToken) return;
        if (!ok) {
          setState(() {
            _isReplayingDialogue = false;
            _activeReplayIndex = null;
          });
          _showRecordingNotice('Không thể phát lại bản ghi âm.');
          return;
        }
      } else {
        bool ok = false;
        try {
          ok = await JapaneseTtsService.instance.speakWithGender(
            line.textJp,
            gender: line.speakerGender,
            languageCode: widget.languageCode,
          );
        } catch (_) {
          ok = false;
        }
        if (!mounted || token != _playbackToken) return;
        if (!ok) {
          setState(() {
            _isReplayingDialogue = false;
            _activeReplayIndex = null;
          });
          _showTtsError();
          return;
        }
      }
    }

    if (!mounted || token != _playbackToken) return;
    setState(() {
      _isReplayingDialogue = false;
      _activeReplayIndex = null;
    });
  }

  Future<void> _advanceRoleplayTurn() async {
    if (!mounted || !_roleplayStarted) return;
    _recordingToken++;
    if (_isRecordingTurn || _stopRecordingFuture != null) {
      await _stopTurnRecording();
      if (!mounted || !_roleplayStarted) return;
    }
    if (_activeReplayIndex != null) {
      await _stopPlayback();
      if (!mounted || !_roleplayStarted) return;
    }
    final nextIndex = _roleplayIndex + 1;
    if (nextIndex >= widget.lines.length) {
      setState(() {
        _roleplayFinished = true;
        _isMachineSpeaking = false;
      });
      return;
    }
    setState(() {
      _roleplayIndex = nextIndex;
      _isMachineSpeaking = false;
    });
    _processCurrentRoleplayTurn();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return PopScope(
      canPop: !_hasRecordedProgress,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) {
          await _confirmExit();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StudySheetHeader(
                title: 'Luyện hội thoại Kaiwa',
                subtitle: widget.lessonTitle,
                showDivider: false,
                isFullScreen: true,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Mode switcher
                      SegmentedButton<KaiwaMode>(
                        segments: const [
                          ButtonSegment(
                            value: KaiwaMode.study,
                            icon: Icon(Icons.menu_book_rounded, size: 18),
                            label: Text('Học hội thoại'),
                          ),
                          ButtonSegment(
                            value: KaiwaMode.roleplay,
                            icon: Icon(Icons.record_voice_over_rounded, size: 18),
                            label: Text('Nhập vai'),
                          ),
                        ],
                        selected: {_mode},
                        onSelectionChanged: (selection) =>
                            _switchMode(selection.first),
                      ),
                      if (widget.onToggleKaiwaDone != null) ...[
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerRight,
                          child: OutlinedButton.icon(
                            onPressed: _isSavingKaiwaDone
                                ? null
                                : _handleToggleKaiwaDone,
                            style: _isKaiwaDone
                                ? OutlinedButton.styleFrom(
                                    minimumSize: const Size(48, 48),
                                    backgroundColor: (isDark
                                            ? AppPalette.matchaSoft
                                            : AppPalette.matcha)
                                        .withValues(
                                            alpha: isDark ? 0.14 : 0.08),
                                    foregroundColor: isDark
                                        ? AppPalette.matchaSoft
                                        : AppPalette.matcha,
                                    side: BorderSide(
                                      color: isDark
                                          ? AppPalette.matchaSoft
                                          : AppPalette.matcha,
                                    ),
                                  )
                                : OutlinedButton.styleFrom(
                                    minimumSize: const Size(48, 48),
                                  ),
                            icon: Icon(
                              _isKaiwaDone
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 18,
                            ),
                            label: const Text('Đã xong'),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),

                      // Body
                      if (widget.lines.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.forum_outlined,
                                size: 44,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Chưa có hội thoại cho bài học này',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 16),
                              FilledButton(
                                onPressed: () => Navigator.of(context).pop(),
                                child: const Text('Đóng'),
                              ),
                            ],
                          ),
                        )
                      else
                        Expanded(
                          child: _mode == KaiwaMode.study
                              ? _buildStudyBody(context)
                              : _buildRoleplayBody(context),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStudyBody(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: _isPlayingAll ? _stopPlayback : _playAllLines,
                icon: Icon(
                  _isPlayingAll
                      ? Icons.stop_rounded
                      : Icons.play_arrow_rounded,
                ),
                label: Text(_isPlayingAll ? 'Dừng phát' : 'Nghe tất cả'),
              ),
            ),
            if (!_isPlayingAll && _activeStudyIndex != null) ...[
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: _stopPlayback,
                icon: const Icon(Icons.stop_rounded, size: 18),
                label: const Text('Dừng'),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ListView.separated(
            itemCount: widget.lines.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, index) {
              final line = widget.lines[index];
              final isActive = _activeStudyIndex == index;
              return _KaiwaLineTile(
                line: line,
                readings: widget.readings,
                isEnglish: widget.languageCode.toLowerCase().startsWith('en'),
                isActive: isActive,
                onTap: () => _playSingleLine(index),
                trailing: IconButton(
                  tooltip: 'Nghe câu này',
                  icon: Icon(
                    isActive
                        ? Icons.graphic_eq_rounded
                        : Icons.volume_up_rounded,
                    color: colors.primary,
                  ),
                  onPressed: () => _playSingleLine(index),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildRoleplayBody(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    if (!_roleplayStarted) {
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Chọn nhân vật bạn muốn đóng vai:',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _characters.map((char) {
                final isSelected = char.name == _selectedCharacter;
                final isMale = char.gender.toLowerCase() == 'male';
                final accent = isMale
                    ? AppPalette.indigoFor(theme.brightness)
                    : AppPalette.sakuraFor(theme.brightness);
                final selectedFg = AppPalette.onAccent(accent);

                return ChoiceChip(
                  selected: isSelected,
                  avatar: Icon(
                    isMale ? Icons.face_rounded : Icons.face_3_rounded,
                    size: 18,
                    color: isSelected ? selectedFg : accent,
                  ),
                  label: Text('${char.name} (${isMale ? 'Nam' : 'Nữ'})'),
                  selectedColor: accent,
                  checkmarkColor: selectedFg,
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isSelected ? selectedFg : colors.onSurface,
                  ),
                  onSelected: (_) =>
                      setState(() => _selectedCharacter = char.name),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppPalette.slateTealFor(theme.brightness)
                    .withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colors.outline),
              ),
              child: Text(
                'Máy sẽ tự động đọc lời thoại của các nhân vật khác. Khi đến lượt của bạn, hãy tự đọc to câu thoại rồi chạm "Đã đọc / Tiếp tục".',
                style: theme.textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _startRoleplay,
              icon: const Icon(Icons.play_circle_filled_rounded),
              label: const Text('Bắt đầu nhập vai'),
            ),
          ],
        ),
      );
    }

    final currentLine = widget.lines[_roleplayIndex];
    final isUserTurn = !_roleplayFinished &&
        currentLine.speakerName == _selectedCharacter;
    final visibleCount =
        _roleplayFinished ? widget.lines.length : _roleplayIndex + 1;
    final activeReplayLine = (_activeReplayIndex != null &&
            _activeReplayIndex! >= 0 &&
            _activeReplayIndex! < widget.lines.length)
        ? widget.lines[_activeReplayIndex!]
        : null;
    final completionAccent = AppPalette.matchaFor(theme.brightness);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Progress + reset row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppPalette.slateTealFor(theme.brightness)
                      .withValues(alpha: isDark ? 0.08 : 0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _roleplayFinished
                      ? 'Hoàn thành • ${widget.lines.length} / ${widget.lines.length} • Vai: $_selectedCharacter'
                      : 'Lượt ${_roleplayIndex + 1} / ${widget.lines.length} • Vai: $_selectedCharacter',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppPalette.slateTealFor(theme.brightness),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
              ),
              onPressed: _resetRoleplay,
              icon: const Icon(Icons.restart_alt_rounded, size: 18),
              label: const Text('Làm lại'),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Dialogue list (kept visible on completion so user can review & replay)
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var index = 0; index < visibleCount; index++) ...[
                  if (index > 0) const SizedBox(height: 10),
                  Builder(
                    builder: (_) {
                      final line = widget.lines[index];
                      final isCurrent = !_roleplayFinished && index == _roleplayIndex;
                      final isUserLine = line.speakerName == _selectedCharacter;
                      final hideText = !_roleplayFinished &&
                          isCurrent &&
                          isUserLine &&
                          !_showRoleplayHint;
                      final hasRecording =
                          isUserLine && _recordedPaths.containsKey(line.lineOrder);
                      final isPlayingRecorded =
                          _activeReplayIndex == index && !_isReplayingDialogue;
                      final isReplayActive =
                          _isReplayingDialogue && _activeReplayIndex == index;

                      return KeyedSubtree(
                        key: _roleplayLineKeys[index],
                        child: _KaiwaLineTile(
                          line: line,
                          readings: widget.readings,
                          isEnglish:
                              widget.languageCode.toLowerCase().startsWith('en'),
                          isActive:
                              isCurrent || isPlayingRecorded || isReplayActive,
                          hideContent: hideText,
                          badgeSuffix: isUserLine ? ' (Bạn)' : '',
                          trailing: hasRecording
                              ? IconButton(
                                  tooltip: isPlayingRecorded
                                      ? 'Dừng phát'
                                      : 'Nghe lại lượt của bạn',
                                  style: IconButton.styleFrom(
                                    minimumSize: const Size(48, 48),
                                  ),
                                  icon: Icon(
                                    isPlayingRecorded
                                        ? Icons.stop_rounded
                                        : Icons.play_arrow_rounded,
                                    color: colors.primary,
                                  ),
                                  onPressed: () =>
                                      _toggleRecordedLinePlayback(index),
                                )
                              : null,
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Bottom turn / completion action area
        if (_roleplayFinished)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: completionAccent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: completionAccent.withValues(alpha: 0.35),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.celebration_rounded,
                      size: 20,
                      color: completionAccent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Hoàn thành hội thoại!',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: completionAccent,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_isReplayingDialogue && activeReplayLine != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Đang phát lượt ${_activeReplayIndex! + 1}/${widget.lines.length}: ${activeReplayLine.speakerName}',
                    style: theme.textTheme.bodySmall,
                  ),
                ] else if (_recordedPaths.isEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Chưa có bản ghi âm nào (nghe lại sẽ phát giọng máy).',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                  ),
                  onPressed: _isReplayingDialogue
                      ? _stopPlayback
                      : _replayFullDialogue,
                  icon: Icon(
                    _isReplayingDialogue
                        ? Icons.stop_rounded
                        : Icons.play_circle_outline_rounded,
                  ),
                  label: Text(
                    _isReplayingDialogue ? 'Dừng phát' : 'Nghe lại hội thoại',
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: _resetRoleplay,
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Đổi vai', maxLines: 1),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: _startRoleplay,
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Nhập vai lại', maxLines: 1),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
        else if (isUserTurn)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.primary.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.mic_none_rounded,
                        size: 20, color: colors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Đến lượt bạn',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: () =>
                          setState(() => _showRoleplayHint = !_showRoleplayHint),
                      icon: Icon(
                        _showRoleplayHint
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 18,
                      ),
                      label: Text(_showRoleplayHint ? 'Ẩn gợi ý' : 'Hiện gợi ý'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_isRecordingTurn) ...[
                  Row(
                    children: [
                      Icon(
                        Icons.fiber_manual_record_rounded,
                        size: 14,
                        color: colors.error,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Đang ghi âm...',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.error,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                Row(
                  children: [
                    Flexible(
                      flex: 2,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          foregroundColor:
                              _isRecordingTurn ? colors.error : colors.primary,
                          side: BorderSide(
                            color: _isRecordingTurn
                                ? colors.error
                                : colors.primary,
                          ),
                        ),
                        onPressed: _isRecordingTurn
                            ? _stopTurnRecording
                            : _startTurnRecording,
                        icon: Icon(
                          _isRecordingTurn
                              ? Icons.stop_rounded
                              : Icons.mic_rounded,
                        ),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _isRecordingTurn
                                ? 'Dừng'
                                : (_recordedPaths
                                        .containsKey(currentLine.lineOrder)
                                    ? 'Ghi lại'
                                    : 'Ghi âm'),
                            maxLines: 1,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 3,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        onPressed: _advanceRoleplayTurn,
                        icon: const Icon(Icons.check_rounded),
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Đã đọc / Tiếp tục', maxLines: 1),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.secondary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.outline),
            ),
            child: Row(
              children: [
                Icon(
                  _isMachineSpeaking
                      ? Icons.graphic_eq_rounded
                      : Icons.volume_up_rounded,
                  color: colors.secondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Đang phát lời thoại của ${currentLine.speakerName}...',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _KaiwaLineTile extends StatelessWidget {
  final KaiwaLine line;
  final Map<String, String> readings;
  final bool isEnglish;
  final bool isActive;
  final bool hideContent;
  final String badgeSuffix;
  final VoidCallback? onTap;
  final Widget? trailing;

  const _KaiwaLineTile({
    required this.line,
    this.readings = const {},
    this.isEnglish = false,
    required this.isActive,
    this.hideContent = false,
    this.badgeSuffix = '',
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final settings = DisplaySettingsScope.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isMale = line.speakerGender.toLowerCase() == 'male';
    final speakerColor = isMale
        ? (isDark ? AppPalette.indigoSoft : AppPalette.indigo)
        : (isDark ? AppPalette.sakuraSoft : AppPalette.sakura);

    return Semantics(
      button: onTap != null,
      label:
          '${line.speakerName}$badgeSuffix: ${hideContent ? 'Ẩn lời thoại' : line.textJp}',
      child: Material(
        color: isActive
            ? colors.primary.withValues(alpha: 0.09)
            : theme.cardTheme.color ?? colors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isActive ? colors.primary : colors.outline,
              width: isActive ? 1.6 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: speakerColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${line.speakerName}$badgeSuffix',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: speakerColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (hideContent)
                      Text(
                        isEnglish
                            ? 'Hãy tự nói câu thoại của bạn bằng tiếng Anh...'
                            : 'Hãy tự nói câu thoại của bạn bằng tiếng Nhật...',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontStyle: FontStyle.italic,
                          color: theme.textTheme.bodySmall?.color,
                        ),
                      )
                    else ...[
                      if (isEnglish)
                        Text(
                          line.textJp,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      else
                        FuriganaText(
                          text: line.textJp,
                          readings: readings,
                          fullReading: line.reading,
                          showFurigana: settings.showReading,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      if (settings.showMeaningVi) ...[
                        const SizedBox(height: 4),
                        Text(
                          line.meaningVi,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 6),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    ),
    );
  }
}
