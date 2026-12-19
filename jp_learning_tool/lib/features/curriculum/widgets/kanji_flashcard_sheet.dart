import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/settings/display_settings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/favorite_icon_button.dart';
import '../../../core/widgets/japanese_audio_button.dart';
import '../../../core/widgets/srs_action_bar.dart';
import '../../../core/widgets/study_completion_card.dart';
import '../../../core/widgets/study_sheet_header.dart';
import '../../../repositories/study_repository.dart';

/// Modal bottom sheet for reviewing a lesson's Kanji items as flip flashcards.
class KanjiFlashcardSheet extends StatefulWidget {
  final String userId;
  final String lessonTitle;
  final List<KanjiItem> kanji;
  final StudyRepository studyRepository;
  final Set<String> masteredIds;
  final Future<void> Function(String itemId, bool isDone)? onToggleMastered;
  final Set<String> favoriteIds;
  final Future<void> Function(String itemId, bool isFavorite)? onToggleFavorite;

  const KanjiFlashcardSheet({
    super.key,
    required this.userId,
    required this.lessonTitle,
    required this.kanji,
    required this.studyRepository,
    this.masteredIds = const {},
    this.onToggleMastered,
    this.favoriteIds = const {},
    this.onToggleFavorite,
  });

  @override
  State<KanjiFlashcardSheet> createState() => _KanjiFlashcardSheetState();
}

class _KanjiUndoEntry {
  final int previousIndex;
  final String itemId;
  final SrsCard? previousSrs;
  final bool wasMastered;
  final bool newMastered;

  const _KanjiUndoEntry({
    required this.previousIndex,
    required this.itemId,
    required this.previousSrs,
    required this.wasMastered,
    required this.newMastered,
  });
}

class _KanjiFlashcardSheetState extends State<KanjiFlashcardSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flipController;
  int _currentIndex = 0;
  bool _isFlipped = false;
  bool _isFinished = false;
  bool _isSubmitting = false;
  bool _isTogglingFavorite = false;
  int _reviewedCount = 0;
  String? _errorMessage;
  late Set<String> _favoriteIds;
  late Set<String> _masteredIds;
  late List<KanjiItem> _activeKanji;
  bool _includeMastered = false;
  final List<_KanjiUndoEntry> _undoStack = [];

  int get _masteredInSourceCount => widget.masteredIds.isEmpty
      ? 0
      : widget.kanji.where((k) => _masteredIds.contains(k.id)).length;

  @override
  void initState() {
    super.initState();
    _favoriteIds = Set<String>.from(widget.favoriteIds);
    _masteredIds = Set<String>.from(widget.masteredIds);
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _rebuildActiveList(resetProgress: false);
  }

  void _rebuildActiveList({bool resetProgress = true}) {
    _activeKanji = _includeMastered || widget.masteredIds.isEmpty
        ? List<KanjiItem>.from(widget.kanji)
        : widget.kanji.where((k) => !_masteredIds.contains(k.id)).toList();
    if (resetProgress) {
      _flipController.value = 0;
      _currentIndex = 0;
      _isFlipped = false;
      _isFinished = false;
      _reviewedCount = 0;
      _errorMessage = null;
      _undoStack.clear();
    }
  }

  Future<void> _toggleCurrentFavorite() async {
    if (_isTogglingFavorite || _activeKanji.isEmpty) return;
    final item = _activeKanji[_currentIndex];
    final wasFav = _favoriteIds.contains(item.id);
    final nextFav = !wasFav;
    setState(() {
      _isTogglingFavorite = true;
      if (nextFav) {
        _favoriteIds.add(item.id);
      } else {
        _favoriteIds.remove(item.id);
      }
    });
    try {
      if (widget.onToggleFavorite != null) {
        await widget.onToggleFavorite!(item.id, nextFav);
      } else {
        await widget.studyRepository.setItemFavorite(
          userId: widget.userId,
          itemType: 'kanji',
          itemId: item.id,
          isFavorite: nextFav,
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          if (wasFav) {
            _favoriteIds.add(item.id);
          } else {
            _favoriteIds.remove(item.id);
          }
        });
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text('Không thể cập nhật yêu thích. Vui lòng thử lại.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isTogglingFavorite = false);
      }
    }
  }

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  void _toggleFlip() {
    setState(() => _isFlipped = !_isFlipped);
    if (_isFlipped) {
      _flipController.forward();
    } else {
      _flipController.reverse();
    }
  }

  Future<void> _rateAndNext(int quality, bool isMastered) async {
    if (_isSubmitting || !_isFlipped || _activeKanji.isEmpty) return;
    final item = _activeKanji[_currentIndex];
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      final previousSrs = await widget.studyRepository.getSrsCard(
        userId: widget.userId,
        itemType: 'kanji',
        itemId: item.id,
      );
      final wasMastered = _masteredIds.contains(item.id);

      await widget.studyRepository.recordSrsReview(
        userId: widget.userId,
        itemType: 'kanji',
        itemId: item.id,
        quality: quality,
      );
      await widget.onToggleMastered?.call(item.id, isMastered);

      if (!mounted) return;
      _undoStack.add(
        _KanjiUndoEntry(
          previousIndex: _currentIndex,
          itemId: item.id,
          previousSrs: previousSrs,
          wasMastered: wasMastered,
          newMastered: isMastered,
        ),
      );
      if (isMastered) {
        _masteredIds.add(item.id);
      } else {
        _masteredIds.remove(item.id);
      }
      setState(() {
        _reviewedCount++;
        if (_currentIndex + 1 >= _activeKanji.length) {
          _isFinished = true;
        } else {
          _currentIndex++;
          _isFlipped = false;
          _flipController.value = 0;
        }
      });
    } catch (_) {
      if (mounted) {
        const msg = 'Không thể lưu kết quả ôn tập. Vui lòng thử lại.';
        setState(() => _errorMessage = msg);
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text(msg)),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _undoLastReview() async {
    if (_isSubmitting || _undoStack.isEmpty) return;
    final entry = _undoStack.last;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      await widget.studyRepository.restoreSrsCard(
        userId: widget.userId,
        itemType: 'kanji',
        itemId: entry.itemId,
        previous: entry.previousSrs,
      );
      if (entry.wasMastered != entry.newMastered) {
        await widget.onToggleMastered?.call(entry.itemId, entry.wasMastered);
      }
      if (!mounted) return;
      _undoStack.removeLast();
      if (entry.wasMastered) {
        _masteredIds.add(entry.itemId);
      } else {
        _masteredIds.remove(entry.itemId);
      }
      _flipController.value = 0;
      setState(() {
        _reviewedCount = math.max(0, _reviewedCount - 1);
        _currentIndex = entry.previousIndex;
        _isFinished = false;
        _isFlipped = false;
      });
    } catch (_) {
      if (mounted) {
        const msg = 'Không thể hoàn tác đánh giá. Vui lòng thử lại.';
        setState(() => _errorMessage = msg);
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text(msg)),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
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
    final total = _activeKanji.length;
    final masteredInSource = _masteredInSourceCount;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StudySheetHeader(
              title: 'Flashcard Kanji',
              subtitle: widget.lessonTitle,
              showDivider: false,
              isFullScreen: true,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.kanji.isNotEmpty && masteredInSource > 0) ...[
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
                          label: Text('Bao gồm từ đã thuộc ($masteredInSource)'),
                          avatar: Icon(
                            _includeMastered
                                ? Icons.visibility_rounded
                                : Icons.filter_list_rounded,
                            size: 18,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (_errorMessage != null) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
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
                    if (widget.kanji.isEmpty)
                      _buildEmptyCard(theme, colors)
                    else if (_activeKanji.isEmpty)
                      _buildAllMasteredCard(theme, colors)
                    else if (_isFinished) ...[
                      StudyCompletionCard(
                        title: 'Hoàn thành phiên ôn Kanji!',
                        subtitle:
                            'Bạn đã ôn $_reviewedCount chữ Kanji và cập nhật lịch nhắc SRS.',
                        onRestart: _restart,
                        onDone: () => Navigator.of(context).pop(),
                      ),
                      if (_undoStack.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Center(
                          child: TextButton.icon(
                            onPressed:
                                _isSubmitting ? null : _undoLastReview,
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 48),
                            ),
                            icon: const Icon(Icons.undo_rounded, size: 18),
                            label: const Text('Hoàn tác'),
                          ),
                        ),
                      ],
                    ] else
                      _buildFlashcardArea(theme, colors, isDark, total),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAllMasteredCard(ThemeData theme, ColorScheme colors) {
    return Container(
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
            'Bật tùy chọn bên dưới nếu bạn muốn ôn lại cả các chữ đã thuộc.',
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
            icon: const Icon(Icons.visibility_rounded, size: 18),
            label: const Text('Bao gồm từ đã thuộc'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCard(ThemeData theme, ColorScheme colors) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outline),
      ),
      child: Column(
        children: [
          Icon(
            Icons.brush_outlined,
            size: 44,
            color: colors.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            'Chưa có chữ Kanji để ôn tập',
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
    );
  }

  Widget _buildFlashcardArea(
    ThemeData theme,
    ColorScheme colors,
    bool isDark,
    int total,
  ) {
    final item = _activeKanji[_currentIndex];
    final progress = (_currentIndex + 1) / total;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: colors.outline.withValues(alpha: 0.4),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${_currentIndex + 1} / $total',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 6),
            FavoriteIconButton(
              isFavorite: _favoriteIds.contains(item.id),
              onTap: _toggleCurrentFavorite,
            ),
          ],
        ),
        const SizedBox(height: 18),
        Semantics(
          button: true,
          label: _isFlipped
              ? 'Lật lại mặt trước'
              : 'Lật thẻ xem đáp án',
          child: GestureDetector(
            onTap: _toggleFlip,
          child: AnimatedBuilder(
            animation: _flipController,
            builder: (context, _) {
              final angle = _flipController.value * math.pi;
              final showBack = angle > math.pi / 2;
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.001)
                  ..rotateY(angle),
                child: showBack
                    ? Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()..rotateY(math.pi),
                        child: _buildBackCard(theme, colors, isDark, item),
                      )
                    : _buildFrontCard(theme, colors, item),
              );
            },
          ),
        ),
        ),
        const SizedBox(height: 16),
        SrsActionBar(
          prompt: _isFlipped
              ? 'Mức độ ghi nhớ của bạn?'
              : 'Lật thẻ trước khi đánh giá',
          actions: [
            SrsActionOption(
              label: 'Chưa thuộc',
              color: AppPalette.sakuraFor(theme.brightness),
              onTap: (_isFlipped && !_isSubmitting)
                  ? () => _rateAndNext(1, false)
                  : null,
            ),
            SrsActionOption(
              label: 'Đã thuộc',
              color: AppPalette.matchaFor(theme.brightness),
              onTap: (_isFlipped && !_isSubmitting)
                  ? () => _rateAndNext(5, true)
                  : null,
            ),
          ],
        ),
        if (_undoStack.isNotEmpty) ...[
          const SizedBox(height: 8),
          Center(
            child: TextButton.icon(
              onPressed: _isSubmitting ? null : _undoLastReview,
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
              ),
              icon: const Icon(Icons.undo_rounded, size: 18),
              label: const Text('Hoàn tác'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFrontCard(
    ThemeData theme,
    ColorScheme colors,
    KanjiItem item,
  ) {
    return Container(
      constraints: const BoxConstraints(minHeight: 240),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outline, width: 1.2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '${item.strokes} nét',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colors.primary,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            item.character,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 72,
              fontWeight: FontWeight.w800,
              color: colors.onSurface,
              height: 1.05,
            ),
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.touch_app_rounded,
                size: 16,
                color: theme.textTheme.bodySmall?.color,
              ),
              const SizedBox(width: 6),
              Text(
                'Chạm để lật thẻ',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _preferredAudioText(KanjiItem item) {
    final kun = item.kunyomi
        .split(RegExp(r'[,、/\s]+'))
        .firstWhere((s) => s.isNotEmpty, orElse: () => '');
    if (kun.isNotEmpty) return kun;
    final on = item.onyomi
        .split(RegExp(r'[,、/\s]+'))
        .firstWhere((s) => s.isNotEmpty, orElse: () => '');
    if (on.isNotEmpty) return on;
    return item.character;
  }

  Widget _buildBackCard(
    ThemeData theme,
    ColorScheme colors,
    bool isDark,
    KanjiItem item,
  ) {
    final accent = isDark ? AppPalette.indigoSoft : AppPalette.indigo;
    final settings = DisplaySettingsScope.of(context);
    final showReadings = settings.showReading &&
        (item.onyomi.isNotEmpty || item.kunyomi.isNotEmpty);
    final bothHidden = !settings.showReading && !settings.showMeaningVi;

    return Container(
      constraints: const BoxConstraints(minHeight: 280),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withValues(alpha: 0.35), width: 1.2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                item.character,
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(width: 6),
              JapaneseAudioButton(
                text: _preferredAudioText(item),
                languageCode: 'ja-JP',
                size: 20,
              ),
            ],
          ),
          if (bothHidden) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.visibility_off_outlined,
                    size: 16,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Đang ẩn nghĩa và cách đọc. Bật lại ở góc trên để xem.',
                      style: theme.textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (settings.showMeaningVi) ...[
            const SizedBox(height: 8),
            Text(
              item.meaning,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
          ],
          if (showReadings) const SizedBox(height: 14),
          if (settings.showReading && item.onyomi.isNotEmpty)
            Text(
              'Onyomi: ${item.onyomi}',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          if (settings.showReading && item.kunyomi.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Kunyomi: ${item.kunyomi}',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.touch_app_outlined,
                size: 15,
                color: theme.textTheme.bodySmall?.color,
              ),
              const SizedBox(width: 5),
              Text(
                'Chạm để lật lại',
                style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
