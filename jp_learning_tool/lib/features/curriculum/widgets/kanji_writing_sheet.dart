import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/kanji/kanji_stroke_service.dart';
import '../../../core/settings/display_settings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/srs_action_bar.dart';
import '../../../core/widgets/study_completion_card.dart';
import '../../../core/widgets/study_sheet_header.dart';
import '../../../repositories/study_repository.dart';

/// Modal bottom sheet for offline freehand Kanji writing practice with SM-2 SRS.
class KanjiWritingSheet extends StatefulWidget {
  final String userId;
  final String title;
  final List<KanjiItem> kanji;
  final StudyRepository studyRepository;
  final int initialIndex;
  final Set<String> masteredIds;
  final bool includeMasteredByDefault;
  final Future<void> Function(String itemId, bool isDone)? onToggleMastered;

  const KanjiWritingSheet({
    super.key,
    required this.userId,
    required this.title,
    required this.kanji,
    required this.studyRepository,
    this.initialIndex = 0,
    this.masteredIds = const {},
    this.includeMasteredByDefault = false,
    this.onToggleMastered,
  });

  @override
  State<KanjiWritingSheet> createState() => _KanjiWritingSheetState();
}

class _KanjiWritingSheetState extends State<KanjiWritingSheet> {
  int _currentIndex = 0;
  final List<List<Offset>> _strokes = [];
  final List<double> _strokeAccuracies = [];
  int _mistakeCount = 0;
  bool _usedHint = false;
  int? _lastScore;
  bool _showHint = false;
  bool _isRevealed = false;
  bool _showAnswerOverlay = true;
  bool _isAccurateComplete = false;
  bool _isFinished = false;
  bool _isSubmitting = false;
  bool _isLoadingStrokes = false;
  String? _strokeLoadError;
  String? _strokeFeedback;
  String? _errorMessage;
  int _reviewedCount = 0;
  late Set<String> _masteredIds;
  late List<KanjiItem> _activeKanji;
  bool _includeMastered = false;

  int get _masteredInSourceCount => widget.masteredIds.isEmpty
      ? 0
      : widget.kanji.where((k) => _masteredIds.contains(k.id)).length;

  @override
  void initState() {
    super.initState();
    _masteredIds = Set<String>.from(widget.masteredIds);
    _includeMastered = widget.includeMasteredByDefault;
    final targetId = widget.kanji.isNotEmpty
        ? widget.kanji[widget.initialIndex.clamp(0, widget.kanji.length - 1)].id
        : null;
    _rebuildActiveList(resetProgress: false);
    if (targetId != null && _activeKanji.isNotEmpty) {
      final activeIdx = _activeKanji.indexWhere((k) => k.id == targetId);
      _currentIndex = activeIdx >= 0 ? activeIdx : 0;
    }
    if (!KanjiStrokeService.instance.isLoaded) {
      _loadStrokes();
    }
  }

  @override
  void didUpdateWidget(covariant KanjiWritingSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.kanji != oldWidget.kanji ||
        widget.masteredIds != oldWidget.masteredIds) {
      _masteredIds = Set<String>.from(widget.masteredIds);
      _rebuildActiveList();
    }
  }

  void _rebuildActiveList({bool resetProgress = true}) {
    _activeKanji = _includeMastered || widget.masteredIds.isEmpty
        ? List<KanjiItem>.from(widget.kanji)
        : widget.kanji.where((k) => !_masteredIds.contains(k.id)).toList();
    if (resetProgress) {
      _currentIndex = 0;
      _isFinished = false;
      _reviewedCount = 0;
      _resetCanvasState();
    }
  }

  Future<void> _loadStrokes() async {
    setState(() {
      _isLoadingStrokes = true;
      _strokeLoadError = null;
    });
    try {
      await KanjiStrokeService.instance.ensureLoaded();
      if (!mounted) return;
      setState(() => _isLoadingStrokes = false);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingStrokes = false;
        _strokeLoadError = 'Không thể tải dữ liệu nét viết Kanji.';
      });
    }
  }

  List<List<Offset>>? get _currentReferenceStrokes {
    if (_activeKanji.isEmpty) return null;
    return KanjiStrokeService.instance
        .getStrokes(_activeKanji[_currentIndex].character);
  }

  void _startStroke(Offset normalizedPoint) {
    if (_isRevealed) return;
    setState(() {
      _strokeFeedback = null;
      _strokes.add([normalizedPoint]);
    });
  }

  void _appendStrokePoint(Offset normalizedPoint) {
    if (_isRevealed || _strokes.isEmpty) return;
    setState(() {
      _strokes.last.add(normalizedPoint);
    });
  }

  void _endStroke() {
    if (_isRevealed || _strokes.isEmpty) return;
    final refStrokes = _currentReferenceStrokes;
    if (refStrokes == null || refStrokes.isEmpty) return;

    final strokeIdx = _strokes.length - 1;
    if (strokeIdx >= refStrokes.length) return;

    final result = KanjiStrokeService.evaluateStroke(
      userStroke: _strokes[strokeIdx],
      referenceStroke: refStrokes[strokeIdx],
    );

    setState(() {
      if (!result.isMatch) {
        _strokes.removeLast();
        _mistakeCount++;
        _strokeFeedback =
            'Nét ${strokeIdx + 1}: ${result.feedback ?? 'Chưa chính xác, hãy thử lại.'}';
      } else {
        _strokeAccuracies.add(result.accuracy ?? 1.0);
        _strokeFeedback = null;
        if (_strokes.length >= refStrokes.length) {
          _isRevealed = true;
          _isAccurateComplete = true;
          if (_strokeAccuracies.isNotEmpty) {
            final avgAccuracy =
                _strokeAccuracies.reduce((a, b) => a + b) /
                _strokeAccuracies.length;
            final effectiveHint = _usedHint || _showHint;
            final raw = avgAccuracy * 10.0 -
                _mistakeCount * 0.5 -
                (effectiveHint ? 1.5 : 0.0);
            _lastScore = raw.round().clamp(1, 10);
          } else {
            _lastScore = null;
          }
        }
      }
    });
  }

  void _cancelCurrentStroke() {
    if (_isRevealed || _strokes.isEmpty) return;
    setState(() {
      _strokes.removeLast();
      _strokeFeedback = null;
    });
  }

  void _undoStroke() {
    if (_strokes.isEmpty) return;
    setState(() {
      _strokes.removeLast();
      if (_strokeAccuracies.length > _strokes.length) {
        _strokeAccuracies.removeLast();
      }
      _strokeFeedback = null;
    });
  }

  void _clearCanvas() {
    if (_strokes.isEmpty && _strokeFeedback == null) return;
    setState(() {
      _strokes.clear();
      _strokeAccuracies.clear();
      _strokeFeedback = null;
    });
  }

  void _revealAnswer() {
    setState(() {
      _isRevealed = true;
      _showAnswerOverlay = true;
      _isAccurateComplete = false;
      _lastScore = null;
      _strokeFeedback = null;
      _errorMessage = null;
    });
  }

  void _resetCanvasState() {
    _strokes.clear();
    _strokeAccuracies.clear();
    _mistakeCount = 0;
    _usedHint = _showHint;
    _lastScore = null;
    _isRevealed = false;
    _showAnswerOverlay = true;
    _isAccurateComplete = false;
    _strokeFeedback = null;
    _errorMessage = null;
  }

  void _retryCurrentKanji() {
    if (_isSubmitting) return;
    setState(_resetCanvasState);
  }

  void _goToKanji(int index) {
    if (_isSubmitting || index < 0 || index >= _activeKanji.length) return;
    setState(() {
      _currentIndex = index;
      _resetCanvasState();
    });
  }

  Future<void> _rateCard(int quality) async {
    if (_isSubmitting || _activeKanji.isEmpty) return;
    final item = _activeKanji[_currentIndex];

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final isMastered = quality >= 3;
    try {
      await widget.studyRepository.recordSrsReview(
        userId: widget.userId,
        itemType: 'kanji',
        itemId: item.id,
        quality: quality,
      );
      await widget.onToggleMastered?.call(item.id, isMastered);
    } catch (e) {
      if (!mounted) return;
      const msg = 'Không thể lưu kết quả ôn tập. Vui lòng thử lại.';
      setState(() {
        _isSubmitting = false;
        _errorMessage = msg;
      });
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text(msg)),
      );
      return;
    }

    if (!mounted) return;
    if (isMastered) {
      _masteredIds.add(item.id);
    } else {
      _masteredIds.remove(item.id);
    }
    _reviewedCount++;
    if (_currentIndex + 1 >= _activeKanji.length) {
      setState(() {
        _isSubmitting = false;
        _isFinished = true;
      });
    } else {
      setState(() {
        _currentIndex++;
        _resetCanvasState();
        _isSubmitting = false;
      });
    }
  }

  void _restart() {
    setState(() {
      _rebuildActiveList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final masteredInSource = _masteredInSourceCount;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StudySheetHeader(
              title: 'Luyện viết Kanji (SRS)',
              subtitle: widget.title,
              showDivider: false,
              isFullScreen: true,
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, viewportConstraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (widget.kanji.isNotEmpty &&
                            masteredInSource > 0) ...[
                          Align(
                            alignment: Alignment.centerLeft,
                            child: FilterChip(
                              selected: _includeMastered,
                              onSelected: _isSubmitting
                                  ? null
                                  : (selected) {
                                      setState(() {
                                        _includeMastered = selected;
                                        _rebuildActiveList();
                                      });
                                    },
                              label: Text(
                                'Bao gồm từ đã thuộc ($masteredInSource)',
                              ),
                              avatar: Icon(
                                _includeMastered
                                    ? Icons.visibility_rounded
                                    : Icons.filter_list_rounded,
                                size: 18,
                              ),
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                        if (widget.kanji.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 32),
                            child: Text(
                              'Không có chữ Kanji nào để luyện tập.',
                              style: theme.textTheme.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                          )
                        else if (_activeKanji.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: colors.outline),
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 44,
                                  color: AppPalette.matchaFor(theme.brightness),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Bạn đã thuộc tất cả chữ Kanji trong bài này!',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Bật tùy chọn bên dưới nếu bạn muốn luyện viết lại cả các chữ đã thuộc.',
                                  style: theme.textTheme.bodySmall,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 16),
                                FilledButton.icon(
                                  onPressed: () {
                                    setState(() {
                                      _includeMastered = true;
                                      _rebuildActiveList();
                                    });
                                  },
                                  icon: const Icon(
                                    Icons.visibility_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Bao gồm từ đã thuộc'),
                                ),
                              ],
                            ),
                          )
                        else if (_isFinished)
                          StudyCompletionCard(
                            title: 'Hoàn thành phiên ôn viết!',
                            subtitle:
                                'Bạn đã ghi nhận $_reviewedCount chữ Kanji vào lịch ôn tập SRS.',
                            onRestart: _restart,
                            onDone: () => Navigator.of(context).pop(),
                          )
                        else ...[
                          // Progress indicator + quick navigation
                          Row(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: (_currentIndex + 1) /
                                        _activeKanji.length,
                                    minHeight: 6,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (_activeKanji.length > 1)
                                IconButton(
                                  onPressed: _currentIndex > 0 && !_isSubmitting
                                      ? () => _goToKanji(_currentIndex - 1)
                                      : null,
                                  tooltip: 'Chữ trước',
                                  icon: const Icon(Icons.chevron_left_rounded),
                                  constraints: const BoxConstraints(
                                    minWidth: 48,
                                    minHeight: 48,
                                  ),
                                ),
                              Text(
                                '${_currentIndex + 1} / ${_activeKanji.length}',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (_activeKanji.length > 1)
                                IconButton(
                                  onPressed: _currentIndex + 1 <
                                              _activeKanji.length &&
                                          !_isSubmitting
                                      ? () => _goToKanji(_currentIndex + 1)
                                      : null,
                                  tooltip: 'Chữ tiếp theo',
                                  icon: const Icon(Icons.chevron_right_rounded),
                                  constraints: const BoxConstraints(
                                    minWidth: 48,
                                    minHeight: 48,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          // Prompt Card (includes inline stroke progress to avoid layout jump)
                          _KanjiPromptCard(
                            kanji: _activeKanji[_currentIndex],
                            activeStrokeIndex: !_isRevealed &&
                                    _currentReferenceStrokes != null
                                ? _strokes.length + 1
                                : null,
                            totalReferenceStrokes:
                                _currentReferenceStrokes?.length,
                          ),
                          const SizedBox(height: 12),

                          // Loading / error state for stroke data
                          if (_isLoadingStrokes)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.surfaceContainerHighest
                                      .withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.downloading_rounded,
                                      size: 18,
                                      color: colors.primary,
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        'Đang tải dữ liệu nét viết...',
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else if (_strokeLoadError != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: colors.errorContainer
                                      .withValues(alpha: 0.35),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      _strokeLoadError!,
                                      style: theme.textTheme.bodyMedium,
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 10),
                                    FilledButton.icon(
                                      onPressed: _loadStrokes,
                                      icon: const Icon(
                                        Icons.refresh_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('Thử lại'),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                          // Drawing Canvas
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final screenHeight =
                                  MediaQuery.sizeOf(context).height;
                              final targetSize =
                                  (screenHeight * 0.40).clamp(260.0, 300.0);
                              final canvasSize =
                                  math.min(constraints.maxWidth, targetSize)
                                      .toDouble();

                              return Center(
                                child: _GenkouyoushiCanvas(
                                  size: canvasSize,
                                  character:
                                      _activeKanji[_currentIndex].character,
                                  strokes: _strokes,
                                  referenceStrokes: _currentReferenceStrokes,
                                  showHint: _showHint,
                                  showAnswerOverlay:
                                      _isRevealed && _showAnswerOverlay,
                                  enabled: !_isRevealed,
                                  onStrokeStart: _startStroke,
                                  onStrokeUpdate: _appendStrokePoint,
                                  onStrokeEnd: _endStroke,
                                  onStrokeCancel: _cancelCurrentStroke,
                                ),
                              );
                            },
                          ),

                          if (_strokeFeedback != null && !_isRevealed) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: (isDark
                                        ? AppPalette.amberSoft
                                        : AppPalette.amber)
                                    .withValues(alpha: isDark ? 0.14 : 0.08),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: (isDark
                                          ? AppPalette.amberSoft
                                          : AppPalette.amber)
                                      .withValues(alpha: 0.45),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    size: 18,
                                    color: isDark
                                        ? AppPalette.amberSoft
                                        : AppPalette.amber,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _strokeFeedback!,
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: isDark
                                            ? AppPalette.amberSoft
                                            : AppPalette.amber,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          if (_isRevealed) ...[
                            const SizedBox(height: 10),
                            Center(
                              child: OutlinedButton.icon(
                                onPressed: () => setState(
                                  () =>
                                      _showAnswerOverlay = !_showAnswerOverlay,
                                ),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(48, 44),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                                icon: Icon(
                                  _showAnswerOverlay
                                      ? Icons.layers_clear_outlined
                                      : Icons.layers_outlined,
                                  size: 18,
                                ),
                                label: Text(
                                  _showAnswerOverlay
                                      ? 'Ẩn đáp án đối chiếu'
                                      : 'Hiện đáp án đối chiếu',
                                ),
                              ),
                            ),
                            if (_isAccurateComplete) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: (isDark
                                          ? AppPalette.matchaSoft
                                          : AppPalette.matcha)
                                      .withValues(alpha: isDark ? 0.14 : 0.08),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: (isDark
                                            ? AppPalette.matchaSoft
                                            : AppPalette.matcha)
                                        .withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.check_circle_rounded,
                                      size: 18,
                                      color: isDark
                                          ? AppPalette.matchaSoft
                                          : AppPalette.matcha,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        'Chính xác! Đã viết đúng nét và thứ tự.',
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          color: isDark
                                              ? AppPalette.matchaSoft
                                              : AppPalette.matcha,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    if (_lastScore != null) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: (isDark
                                                  ? AppPalette.matchaSoft
                                                  : AppPalette.matcha)
                                              .withValues(alpha: 0.18),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          'Điểm: $_lastScore/10',
                                          style: theme.textTheme.labelMedium
                                              ?.copyWith(
                                            color: isDark
                                                ? AppPalette.matchaSoft
                                                : AppPalette.matcha,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                            if (_errorMessage != null) ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: colors.error.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: colors.error.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Text(
                                  _errorMessage!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.error,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ],
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
            if (widget.kanji.isNotEmpty &&
                _activeKanji.isNotEmpty &&
                !_isFinished)
              Container(
                decoration: BoxDecoration(
                  color: theme.scaffoldBackgroundColor,
                  border: Border(
                    top: BorderSide(
                      color: colors.outline.withValues(alpha: 0.35),
                    ),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                child: !_isRevealed
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(48, 46),
                                ),
                                onPressed:
                                    _strokes.isNotEmpty ? _undoStroke : null,
                                icon: const Icon(Icons.undo_rounded, size: 18),
                                label: const Text('Hoàn tác'),
                              ),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(48, 46),
                                ),
                                onPressed:
                                    _strokes.isNotEmpty ? _clearCanvas : null,
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                ),
                                label: const Text('Xóa'),
                              ),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(48, 46),
                                  backgroundColor: _showHint
                                      ? colors.primaryContainer
                                          .withValues(alpha: 0.55)
                                      : null,
                                  side: _showHint
                                      ? BorderSide(color: colors.primary)
                                      : null,
                                ),
                                onPressed: () => setState(() {
                                  _showHint = !_showHint;
                                  if (_showHint) {
                                    _usedHint = true;
                                  }
                                }),
                                icon: Icon(
                                  _showHint
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  size: 18,
                                ),
                                label: Text(_showHint ? 'Ẩn gợi ý' : 'Gợi ý'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                            ),
                            onPressed: _revealAnswer,
                            icon: const Icon(Icons.visibility_rounded),
                            label: const Text('Xem đáp án'),
                          ),
                        ],
                      )
                    : SrsActionBar(
                        actions: [
                          SrsActionOption(
                            label: 'Chưa thuộc',
                            color: colors.error,
                            onTap: _isSubmitting ? null : () => _rateCard(1),
                          ),
                          SrsActionOption(
                            label: 'Viết lại',
                            color: colors.primary,
                            onTap: _isSubmitting ? null : _retryCurrentKanji,
                          ),
                          SrsActionOption(
                            label: 'Đã thuộc',
                            color: AppPalette.matchaFor(theme.brightness),
                            onTap: _isSubmitting ? null : () => _rateCard(5),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
    );
  }
}

class _KanjiPromptCard extends StatelessWidget {
  final KanjiItem kanji;
  final int? activeStrokeIndex;
  final int? totalReferenceStrokes;

  const _KanjiPromptCard({
    required this.kanji,
    this.activeStrokeIndex,
    this.totalReferenceStrokes,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final settings = DisplaySettingsScope.of(context);
    final hasReadings =
        settings.showReading &&
        (kanji.onyomi.isNotEmpty || kanji.kunyomi.isNotEmpty);
    final bothHidden = !settings.showMeaningVi && !hasReadings;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: settings.showMeaningVi
                      ? Text(
                          kanji.meaning,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: colors.primary,
                          ),
                        )
                      : bothHidden
                          ? Text(
                              'Đang ẩn nghĩa & phiên âm',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontStyle: FontStyle.italic,
                              ),
                            )
                          : const SizedBox.shrink(),
                ),
                if (activeStrokeIndex != null &&
                    totalReferenceStrokes != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Nét $activeStrokeIndex/$totalReferenceStrokes',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: colors.outline.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${kanji.strokes} nét',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (hasReadings) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  if (kanji.onyomi.isNotEmpty)
                    Text(
                      'On: ${kanji.onyomi}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (kanji.kunyomi.isNotEmpty)
                    Text(
                      'Kun: ${kanji.kunyomi}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GenkouyoushiCanvas extends StatefulWidget {
  final double size;
  final String character;
  final List<List<Offset>> strokes;
  final List<List<Offset>>? referenceStrokes;
  final bool showHint;
  final bool showAnswerOverlay;
  final bool enabled;
  final ValueChanged<Offset> onStrokeStart;
  final ValueChanged<Offset> onStrokeUpdate;
  final VoidCallback onStrokeEnd;
  final VoidCallback onStrokeCancel;

  const _GenkouyoushiCanvas({
    required this.size,
    required this.character,
    required this.strokes,
    required this.referenceStrokes,
    required this.showHint,
    this.showAnswerOverlay = false,
    required this.enabled,
    required this.onStrokeStart,
    required this.onStrokeUpdate,
    required this.onStrokeEnd,
    required this.onStrokeCancel,
  });

  @override
  State<_GenkouyoushiCanvas> createState() => _GenkouyoushiCanvasState();
}

class _GenkouyoushiCanvasState extends State<_GenkouyoushiCanvas> {
  static const _stylusPalmRejectWindow = Duration(milliseconds: 800);

  int? _activePointerId;
  PointerDeviceKind? _activePointerKind;
  DateTime? _lastStylusTime;

  @override
  void didUpdateWidget(covariant _GenkouyoushiCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((!widget.enabled && oldWidget.enabled) ||
        widget.character != oldWidget.character) {
      _activePointerId = null;
      _activePointerKind = null;
    }
  }

  bool _isStylus(PointerDeviceKind kind) {
    return kind == PointerDeviceKind.stylus ||
        kind == PointerDeviceKind.invertedStylus;
  }

  Offset _normalize(Offset localPosition, Size boxSize) {
    final dx = (localPosition.dx / boxSize.width).clamp(0.0, 1.0);
    final dy = (localPosition.dy / boxSize.height).clamp(0.0, 1.0);
    return Offset(dx, dy);
  }

  void _handlePointerHover(PointerHoverEvent event) {
    if (_isStylus(event.kind)) {
      _lastStylusTime = DateTime.now();
    }
  }

  void _handlePointerDown(PointerDownEvent event, Size boxSize) {
    if (!widget.enabled) return;

    final isStylus = _isStylus(event.kind);
    if (isStylus) {
      _lastStylusTime = DateTime.now();
      // If a palm/touch started a stroke right before the stylus touched down,
      // discard the palm stroke so the stylus takes over cleanly.
      if (_activePointerId != null &&
          _activePointerKind == PointerDeviceKind.touch) {
        _activePointerId = null;
        _activePointerKind = null;
        widget.onStrokeCancel();
      }
    } else if (_lastStylusTime != null &&
        DateTime.now().difference(_lastStylusTime!) < _stylusPalmRejectWindow) {
      return;
    }

    if (_activePointerId != null) return;

    _activePointerId = event.pointer;
    _activePointerKind = event.kind;
    widget.onStrokeStart(_normalize(event.localPosition, boxSize));
  }

  void _handlePointerMove(PointerMoveEvent event, Size boxSize) {
    if (!widget.enabled || event.pointer != _activePointerId || !event.down) {
      return;
    }
    if (_isStylus(event.kind)) {
      _lastStylusTime = DateTime.now();
    }
    widget.onStrokeUpdate(_normalize(event.localPosition, boxSize));
  }

  void _handlePointerUp(PointerUpEvent event) {
    if (event.pointer != _activePointerId) return;
    _activePointerId = null;
    _activePointerKind = null;
    if (widget.enabled) {
      widget.onStrokeEnd();
    }
  }

  void _handlePointerCancel(PointerCancelEvent event) {
    if (event.pointer != _activePointerId) return;
    _activePointerId = null;
    _activePointerKind = null;
    if (widget.enabled) {
      widget.onStrokeCancel();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = isDark ? AppPalette.darkSurfaceMuted : AppPalette.lightSurface;

    return Semantics(
      label: 'Bảng tập viết Kanji ${widget.character}',
      hint: 'Vẽ nét chữ vào khung',
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AspectRatio(
        aspectRatio: 1,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Container(
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: colors.primary.withValues(alpha: 0.35),
                width: 1.5,
              ),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final boxSize =
                    Size(constraints.maxWidth, constraints.maxHeight);
                return RawGestureDetector(
                  behavior: HitTestBehavior.opaque,
                  gestures: {
                    if (widget.enabled)
                      EagerGestureRecognizer:
                          GestureRecognizerFactoryWithHandlers<
                              EagerGestureRecognizer>(
                        () => EagerGestureRecognizer(),
                        (instance) {},
                      ),
                  },
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerHover:
                        widget.enabled ? _handlePointerHover : null,
                    onPointerDown: widget.enabled
                        ? (event) => _handlePointerDown(event, boxSize)
                        : null,
                    onPointerMove: widget.enabled
                        ? (event) => _handlePointerMove(event, boxSize)
                        : null,
                    onPointerUp: widget.enabled ? _handlePointerUp : null,
                    onPointerCancel:
                        widget.enabled ? _handlePointerCancel : null,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Layer 1: Genkouyoushi grid
                        CustomPaint(
                          painter: _GenkouyoushiGridPainter(
                            gridColor: colors.outline.withValues(alpha: 0.7),
                          ),
                        ),
                        // Layer 2: Reference answer overlay (when revealed) or stroke hint
                        if (widget.showAnswerOverlay &&
                            widget.referenceStrokes != null)
                          IgnorePointer(
                            child: CustomPaint(
                              painter: _StrokePainter(
                                strokes: widget.referenceStrokes!,
                                strokeColor:
                                    colors.primary.withValues(alpha: 0.38),
                              ),
                            ),
                          )
                        else if (widget.showAnswerOverlay)
                          IgnorePointer(
                            child: Center(
                              child: Text(
                                widget.character,
                                textScaler: TextScaler.noScaling,
                                style: TextStyle(
                                  fontSize: widget.size * 0.65,
                                  fontWeight: FontWeight.w500,
                                  color: colors.primary.withValues(alpha: 0.24),
                                  height: 1.0,
                                ),
                              ),
                            ),
                          )
                        else if (widget.showHint &&
                            widget.referenceStrokes != null)
                          IgnorePointer(
                            child: CustomPaint(
                              painter: _StrokeOrderHintPainter(
                                referenceStrokes: widget.referenceStrokes!,
                                completedCount: widget.strokes.length,
                                activeColor: colors.primary,
                                surfaceColor: colors.surface,
                              ),
                            ),
                          )
                        else if (widget.showHint)
                          IgnorePointer(
                            child: Center(
                              child: Text(
                                widget.character,
                                textScaler: TextScaler.noScaling,
                                style: TextStyle(
                                  fontSize: widget.size * 0.65,
                                  fontWeight: FontWeight.w500,
                                  color: colors.primary.withValues(alpha: 0.16),
                                  height: 1.0,
                                ),
                              ),
                            ),
                          ),
                        // Layer 3: Learner strokes
                        CustomPaint(
                          painter: _StrokePainter(
                            strokes: widget.strokes,
                            strokeColor: colors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    ),
    );
  }
}

class _GenkouyoushiGridPainter extends CustomPainter {
  final Color gridColor;

  const _GenkouyoushiGridPainter({required this.gridColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    final midX = size.width / 2;
    final midY = size.height / 2;

    _drawDashedLine(canvas, Offset(midX, 0), Offset(midX, size.height), paint);
    _drawDashedLine(canvas, Offset(0, midY), Offset(size.width, midY), paint);
  }

  void _drawDashedLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    const dashLength = 5.0;
    const dashGap = 4.0;
    final delta = end - start;
    final distance = delta.distance;
    if (distance == 0) return;

    final direction = delta / distance;
    var current = 0.0;
    while (current < distance) {
      final segEnd = (current + dashLength).clamp(0.0, distance);
      canvas.drawLine(
        start + direction * current,
        start + direction * segEnd,
        paint,
      );
      current += dashLength + dashGap;
    }
  }

  @override
  bool shouldRepaint(covariant _GenkouyoushiGridPainter oldDelegate) {
    return oldDelegate.gridColor != gridColor;
  }
}

class _StrokePainter extends CustomPainter {
  final List<List<Offset>> strokes;
  final Color strokeColor;

  const _StrokePainter({
    required this.strokes,
    required this.strokeColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = strokeColor
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      if (stroke.length == 1) {
        final pt = Offset(stroke[0].dx * size.width, stroke[0].dy * size.height);
        canvas.drawCircle(pt, paint.strokeWidth / 2, paint..style = PaintingStyle.fill);
        paint.style = PaintingStyle.stroke;
        continue;
      }

      final path = Path()
        ..moveTo(stroke[0].dx * size.width, stroke[0].dy * size.height);
      for (var i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx * size.width, stroke[i].dy * size.height);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _StrokePainter oldDelegate) => true;
}

class _StrokeOrderHintPainter extends CustomPainter {
  final List<List<Offset>> referenceStrokes;
  final int completedCount;
  final Color activeColor;
  final Color surfaceColor;

  const _StrokeOrderHintPainter({
    required this.referenceStrokes,
    required this.completedCount,
    required this.activeColor,
    required this.surfaceColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < referenceStrokes.length; i++) {
      final stroke = referenceStrokes[i];
      if (stroke.isEmpty) continue;

      final isActive = i == completedCount;
      final isDone = i < completedCount;

      final strokePaint = Paint()
        ..color = isActive
            ? activeColor.withValues(alpha: 0.55)
            : isDone
                ? activeColor.withValues(alpha: 0.12)
                : activeColor.withValues(alpha: 0.24)
        ..strokeWidth = isActive ? 5.5 : 4.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      if (stroke.length == 1) {
        final pt = _toCanvas(stroke.first, size);
        canvas.drawCircle(pt, 3.0, strokePaint..style = PaintingStyle.fill);
      } else {
        final path = Path()
          ..moveTo(stroke[0].dx * size.width, stroke[0].dy * size.height);
        for (var j = 1; j < stroke.length; j++) {
          path.lineTo(stroke[j].dx * size.width, stroke[j].dy * size.height);
        }
        canvas.drawPath(path, strokePaint);

        // Draw directional arrowhead on the active next stroke.
        if (isActive && stroke.length >= 2) {
          final tip = _toCanvas(stroke.last, size);
          final prevIdx = math.max(0, stroke.length - 3);
          final prev = _toCanvas(stroke[prevIdx], size);
          final delta = tip - prev;
          if (delta.distance > 2.0) {
            final angle = math.atan2(delta.dy, delta.dx);
            const arrowSize = 9.0;
            const spread = 0.52;
            final arrowPath = Path()
              ..moveTo(tip.dx, tip.dy)
              ..lineTo(
                tip.dx - arrowSize * math.cos(angle - spread),
                tip.dy - arrowSize * math.sin(angle - spread),
              )
              ..moveTo(tip.dx, tip.dy)
              ..lineTo(
                tip.dx - arrowSize * math.cos(angle + spread),
                tip.dy - arrowSize * math.sin(angle + spread),
              );
            canvas.drawPath(
              arrowPath,
              Paint()
                ..color = activeColor
                ..strokeWidth = 2.6
                ..strokeCap = StrokeCap.round
                ..style = PaintingStyle.stroke,
            );
          }
        }
      }

      // Draw stroke order number badge at the stroke start point.
      if (!isDone) {
        final start = _toCanvas(stroke.first, size);
        final clampedCenter = Offset(
          start.dx.clamp(10.0, size.width - 10.0),
          start.dy.clamp(10.0, size.height - 10.0),
        );
        final radius = isActive ? 8.5 : 7.0;
        final badgeBg = isActive
            ? activeColor
            : Color.alphaBlend(
                activeColor.withValues(alpha: 0.45),
                surfaceColor,
              );
        canvas.drawCircle(
          clampedCenter,
          radius,
          Paint()..color = badgeBg,
        );

        final tp = TextPainter(
          text: TextSpan(
            text: '${i + 1}',
            style: TextStyle(
              color: AppPalette.onAccent(badgeBg),
              fontSize: isActive ? 10 : 8.5,
              fontWeight: FontWeight.w800,
              height: 1.0,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          clampedCenter - Offset(tp.width / 2, tp.height / 2),
        );
      }
    }
  }

  Offset _toCanvas(Offset norm, Size size) =>
      Offset(norm.dx * size.width, norm.dy * size.height);

  @override
  bool shouldRepaint(covariant _StrokeOrderHintPainter oldDelegate) {
    return oldDelegate.referenceStrokes != referenceStrokes ||
        oldDelegate.completedCount != completedCount ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.surfaceColor != surfaceColor;
  }
}
