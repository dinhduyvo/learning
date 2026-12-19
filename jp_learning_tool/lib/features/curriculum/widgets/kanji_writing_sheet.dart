import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/kanji/kanji_stroke_service.dart';
import '../../../core/settings/display_settings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../repositories/study_repository.dart';

/// Modal bottom sheet for offline freehand Kanji writing practice with SM-2 SRS.
class KanjiWritingSheet extends StatefulWidget {
  final String userId;
  final String title;
  final List<KanjiItem> kanji;
  final StudyRepository studyRepository;

  const KanjiWritingSheet({
    super.key,
    required this.userId,
    required this.title,
    required this.kanji,
    required this.studyRepository,
  });

  @override
  State<KanjiWritingSheet> createState() => _KanjiWritingSheetState();
}

class _KanjiWritingSheetState extends State<KanjiWritingSheet> {
  int _currentIndex = 0;
  final List<List<Offset>> _strokes = [];
  bool _showHint = false;
  bool _isRevealed = false;
  bool _isAccurateComplete = false;
  bool _isFinished = false;
  bool _isSubmitting = false;
  bool _isLoadingStrokes = false;
  String? _strokeLoadError;
  String? _strokeFeedback;
  String? _errorMessage;
  int _reviewedCount = 0;

  @override
  void initState() {
    super.initState();
    if (!KanjiStrokeService.instance.isLoaded) {
      _loadStrokes();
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
    if (widget.kanji.isEmpty) return null;
    return KanjiStrokeService.instance
        .getStrokes(widget.kanji[_currentIndex].character);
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
        _strokeFeedback =
            'Nét ${strokeIdx + 1}: ${result.feedback ?? 'Chưa chính xác, hãy thử lại.'}';
      } else {
        _strokeFeedback = null;
        if (_strokes.length >= refStrokes.length) {
          _isRevealed = true;
          _isAccurateComplete = true;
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
      _strokeFeedback = null;
    });
  }

  void _clearCanvas() {
    if (_strokes.isEmpty && _strokeFeedback == null) return;
    setState(() {
      _strokes.clear();
      _strokeFeedback = null;
    });
  }

  void _revealAnswer() {
    setState(() {
      _isRevealed = true;
      _isAccurateComplete = false;
      _strokeFeedback = null;
      _errorMessage = null;
    });
  }

  void _retryCurrentKanji() {
    if (_isSubmitting) return;
    setState(() {
      _strokes.clear();
      _isRevealed = false;
      _isAccurateComplete = false;
      _strokeFeedback = null;
      _errorMessage = null;
    });
  }

  Future<void> _rateCard(int quality) async {
    if (_isSubmitting) return;
    final item = widget.kanji[_currentIndex];

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await widget.studyRepository.recordSrsReview(
        userId: widget.userId,
        itemType: 'kanji',
        itemId: item.id,
        quality: quality,
      );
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
    _reviewedCount++;
    if (_currentIndex + 1 >= widget.kanji.length) {
      setState(() {
        _isSubmitting = false;
        _isFinished = true;
      });
    } else {
      setState(() {
        _currentIndex++;
        _strokes.clear();
        _isRevealed = false;
        _isAccurateComplete = false;
        _strokeFeedback = null;
        _isSubmitting = false;
      });
    }
  }

  void _restart() {
    setState(() {
      _currentIndex = 0;
      _strokes.clear();
      _isRevealed = false;
      _isAccurateComplete = false;
      _strokeFeedback = null;
      _isFinished = false;
      _isSubmitting = false;
      _errorMessage = null;
      _reviewedCount = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.outline,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Header
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Luyện viết Kanji (SRS)',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        widget.title,
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const DisplayToggleButtons(),
                IconButton(
                  tooltip: 'Đóng',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (widget.kanji.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Text(
                  'Không có chữ Kanji nào để luyện tập.',
                  style: theme.textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              )
            else if (_isFinished)
              _CompletionSummary(
                reviewedCount: _reviewedCount,
                isDark: isDark,
                onRestart: _restart,
                onClose: () => Navigator.of(context).pop(),
              )
            else ...[
              // Progress indicator
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: (_currentIndex + 1) / widget.kanji.length,
                        minHeight: 6,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${_currentIndex + 1} / ${widget.kanji.length}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Prompt Card
              _KanjiPromptCard(kanji: widget.kanji[_currentIndex]),
              const SizedBox(height: 12),

              if (_currentReferenceStrokes != null && !_isRevealed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    'Đang viết: nét ${_strokes.length + 1} / ${_currentReferenceStrokes!.length}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

              // Drawing Canvas (+ Reference Kanji side-by-side when revealed)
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
                        Text(
                          'Đang tải dữ liệu nét viết...',
                          style: theme.textTheme.bodySmall,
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
                      color: colors.errorContainer.withValues(alpha: 0.35),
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
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  ),
                ),
              LayoutBuilder(
                builder: (context, constraints) {
                  final screenHeight = MediaQuery.sizeOf(context).height;
                  final targetSize = (screenHeight * 0.43).clamp(220.0, 330.0);
                  final canvasSize =
                      math.min(constraints.maxWidth, targetSize).toDouble();

                  if (_isRevealed) {
                    const gap = 12.0;
                    final pairSize = math
                        .min((constraints.maxWidth - gap) / 2,
                            math.min(canvasSize, 200.0))
                        .toDouble();
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _GenkouyoushiCanvas(
                          size: pairSize,
                          character: widget.kanji[_currentIndex].character,
                          strokes: _strokes,
                          referenceStrokes: _currentReferenceStrokes,
                          showHint: _showHint,
                          enabled: false,
                          onStrokeStart: _startStroke,
                          onStrokeUpdate: _appendStrokePoint,
                          onStrokeEnd: _endStroke,
                          onStrokeCancel: _cancelCurrentStroke,
                        ),
                        const SizedBox(width: gap),
                        _KanjiAnswerCard(
                          size: pairSize,
                          character: widget.kanji[_currentIndex].character,
                        ),
                      ],
                    );
                  }

                  return Center(
                    child: _GenkouyoushiCanvas(
                      size: canvasSize,
                      character: widget.kanji[_currentIndex].character,
                      strokes: _strokes,
                      referenceStrokes: _currentReferenceStrokes,
                      showHint: _showHint,
                      enabled: true,
                      onStrokeStart: _startStroke,
                      onStrokeUpdate: _appendStrokePoint,
                      onStrokeEnd: _endStroke,
                      onStrokeCancel: _cancelCurrentStroke,
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),

              if (_strokeFeedback != null && !_isRevealed) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: (isDark ? AppPalette.amberSoft : AppPalette.amber)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: (isDark ? AppPalette.amberSoft : AppPalette.amber)
                          .withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: isDark ? AppPalette.amberSoft : AppPalette.amber,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _strokeFeedback!,
                          style: theme.textTheme.bodySmall?.copyWith(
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
                const SizedBox(height: 10),
              ],

              // Canvas toolbar
              if (!_isRevealed) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _strokes.isNotEmpty ? _undoStroke : null,
                      icon: const Icon(Icons.undo_rounded, size: 18),
                      label: const Text('Hoàn tác'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: _strokes.isNotEmpty ? _clearCanvas : null,
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Xóa'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () => setState(() => _showHint = !_showHint),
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
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _revealAnswer,
                  icon: const Icon(Icons.visibility_rounded),
                  label: Text(
                    _currentReferenceStrokes != null
                        ? 'Bỏ qua & xem đáp án'
                        : 'Xem đáp án',
                  ),
                ),
              ] else ...[
                if (_isAccurateComplete) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color:
                          (isDark ? AppPalette.matchaSoft : AppPalette.matcha)
                              .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color:
                            (isDark ? AppPalette.matchaSoft : AppPalette.matcha)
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
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: isDark
                                  ? AppPalette.matchaSoft
                                  : AppPalette.matcha,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (_errorMessage != null) ...[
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
                  const SizedBox(height: 8),
                ],
                Text(
                  'Mức độ ghi nhớ của bạn?',
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _KanjiSrsRatingButton(
                        label: 'Viết lại',
                        color: colors.primary,
                        onTap: _isSubmitting ? null : _retryCurrentKanji,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _KanjiSrsRatingButton(
                        label: 'Đã thuộc',
                        color:
                            isDark ? AppPalette.matchaSoft : AppPalette.matcha,
                        onTap: _isSubmitting ? null : () => _rateCard(5),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _KanjiPromptCard extends StatelessWidget {
  final KanjiItem kanji;

  const _KanjiPromptCard({required this.kanji});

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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
              const SizedBox(height: 8),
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

    return SizedBox(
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
                        // Layer 2: Stroke-order & direction hint (or char fallback)
                        if (widget.showHint && widget.referenceStrokes != null)
                          IgnorePointer(
                            child: CustomPaint(
                              painter: _StrokeOrderHintPainter(
                                referenceStrokes: widget.referenceStrokes!,
                                completedCount: widget.strokes.length,
                                activeColor: colors.primary,
                              ),
                            ),
                          )
                        else if (widget.showHint)
                          IgnorePointer(
                            child: Center(
                              child: Text(
                                widget.character,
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
    );
  }
}

class _KanjiAnswerCard extends StatelessWidget {
  final double size;
  final String character;

  const _KanjiAnswerCard({
    required this.size,
    required this.character,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colors.primary.withValues(alpha: 0.35),
          width: 1.5,
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _GenkouyoushiGridPainter(
                gridColor: colors.primary.withValues(alpha: 0.16),
              ),
            ),
          ),
          Center(
            child: Text(
              character,
              style: TextStyle(
                fontSize: size * 0.65,
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
                height: 1.0,
              ),
            ),
          ),
          Positioned(
            top: 8,
            left: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'Đáp án',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: colors.primary,
                ),
              ),
            ),
          ),
        ],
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

class _CompletionSummary extends StatelessWidget {
  final int reviewedCount;
  final bool isDark;
  final VoidCallback onRestart;
  final VoidCallback onClose;

  const _CompletionSummary({
    required this.reviewedCount,
    required this.isDark,
    required this.onRestart,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = isDark ? AppPalette.matchaSoft : AppPalette.matcha;

    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Icon(
            Icons.celebration_rounded,
            size: 48,
            color: accent,
          ),
          const SizedBox(height: 12),
          Text(
            'Hoàn thành phiên ôn viết!',
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            'Bạn đã ghi nhận $reviewedCount chữ Kanji vào lịch ôn tập SRS.',
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onRestart,
                  child: const Text('Ôn lại'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: onClose,
                  child: const Text('Xong'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KanjiSrsRatingButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const _KanjiSrsRatingButton({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}


class _StrokeOrderHintPainter extends CustomPainter {
  final List<List<Offset>> referenceStrokes;
  final int completedCount;
  final Color activeColor;

  const _StrokeOrderHintPainter({
    required this.referenceStrokes,
    required this.completedCount,
    required this.activeColor,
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
        canvas.drawCircle(
          clampedCenter,
          radius,
          Paint()
            ..color = isActive
                ? activeColor
                : activeColor.withValues(alpha: 0.45),
        );

        final tp = TextPainter(
          text: TextSpan(
            text: '${i + 1}',
            style: TextStyle(
              color: Colors.white,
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
        oldDelegate.activeColor != activeColor;
  }
}
