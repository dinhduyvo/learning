import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/settings/display_settings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/favorite_icon_button.dart';
import '../../../core/widgets/furigana_text.dart';
import '../../../core/widgets/japanese_audio_button.dart';
import '../../../core/widgets/srs_action_bar.dart';
import '../../../core/widgets/study_completion_card.dart';
import '../../../core/widgets/study_sheet_header.dart';
import '../../../repositories/study_repository.dart';

class VocabFlashcardSheet extends StatefulWidget {
  final String userId;
  final String lessonTitle;
  final List<VocabItem> vocab;
  final StudyRepository studyRepository;
  final Map<String, String> readings;
  final Set<String> masteredIds;
  final Future<void> Function(String itemId, bool isDone)? onToggleMastered;
  final Set<String> favoriteIds;
  final Future<void> Function(String itemId, bool isFavorite)? onToggleFavorite;
  final String languageCode;

  const VocabFlashcardSheet({
    super.key,
    required this.userId,
    required this.lessonTitle,
    required this.vocab,
    required this.studyRepository,
    this.readings = const {},
    this.masteredIds = const {},
    this.onToggleMastered,
    this.favoriteIds = const {},
    this.onToggleFavorite,
    this.languageCode = 'ja-JP',
  });

  @override
  State<VocabFlashcardSheet> createState() => _VocabFlashcardSheetState();
}

class _VocabUndoEntry {
  final int previousIndex;
  final String itemId;
  final SrsCard? previousSrs;
  final bool wasMastered;
  final bool newMastered;

  const _VocabUndoEntry({
    required this.previousIndex,
    required this.itemId,
    required this.previousSrs,
    required this.wasMastered,
    required this.newMastered,
  });
}

class _VocabFlashcardSheetState extends State<VocabFlashcardSheet>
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
  late List<VocabItem> _activeVocab;
  bool _includeMastered = false;
  final List<_VocabUndoEntry> _undoStack = [];

  int get _masteredInSourceCount => widget.masteredIds.isEmpty
      ? 0
      : widget.vocab.where((v) => _masteredIds.contains(v.id)).length;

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
    _activeVocab = _includeMastered || widget.masteredIds.isEmpty
        ? List<VocabItem>.from(widget.vocab)
        : widget.vocab.where((v) => !_masteredIds.contains(v.id)).toList();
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
    if (_isTogglingFavorite || _activeVocab.isEmpty) return;
    final item = _activeVocab[_currentIndex];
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
          itemType: 'vocab',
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
    if (_isFlipped) {
      _flipController.reverse();
    } else {
      _flipController.forward();
    }
    setState(() => _isFlipped = !_isFlipped);
  }

  Future<void> _rateCard(int quality, bool isMastered) async {
    if (_isSubmitting || !_isFlipped || _activeVocab.isEmpty) return;
    final item = _activeVocab[_currentIndex];
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      final previousSrs = await widget.studyRepository.getSrsCard(
        userId: widget.userId,
        itemType: 'vocab',
        itemId: item.id,
      );
      final wasMastered = _masteredIds.contains(item.id);

      await widget.studyRepository.recordSrsReview(
        userId: widget.userId,
        itemType: 'vocab',
        itemId: item.id,
        quality: quality,
      );
      await widget.onToggleMastered?.call(item.id, isMastered);

      if (!mounted) return;
      _undoStack.add(
        _VocabUndoEntry(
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
      _reviewedCount++;
      if (_currentIndex + 1 >= _activeVocab.length) {
        setState(() => _isFinished = true);
      } else {
        _flipController.reset();
        setState(() {
          _currentIndex++;
          _isFlipped = false;
        });
      }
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
        itemType: 'vocab',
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
    final cardHeight = (MediaQuery.sizeOf(context).height * 0.54)
        .clamp(320.0, 440.0);
    final masteredInSource = _masteredInSourceCount;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StudySheetHeader(
              title: 'Flashcard Từ vựng (SRS)',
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
                    if (widget.vocab.isNotEmpty && masteredInSource > 0) ...[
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
                    if (widget.vocab.isEmpty) ...[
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
                              Icons.style_outlined,
                              size: 44,
                              color: colors.onSurfaceVariant,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Chưa có từ vựng để ôn tập',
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
                      ),
                    ] else if (_activeVocab.isEmpty) ...[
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
                              'Bạn đã thuộc tất cả từ vựng trong bài này!',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Bật tùy chọn bên dưới nếu bạn muốn ôn lại cả các từ đã thuộc.',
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
                      ),
                    ] else if (_isFinished) ...[
                        StudyCompletionCard(
                          title: 'Hoàn thành phiên ôn tập!',
                          subtitle:
                              'Bạn đã ghi nhận $_reviewedCount thẻ vào lịch ôn tập SRS.',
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
                      ] else ...[
                        // Progress indicator
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value:
                                      (_currentIndex + 1) / _activeVocab.length,
                                  minHeight: 6,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              '${_currentIndex + 1} / ${_activeVocab.length}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 6),
                            FavoriteIconButton(
                              isFavorite: _favoriteIds
                                  .contains(_activeVocab[_currentIndex].id),
                              onTap: _toggleCurrentFavorite,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // 3D Flip Card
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
                              final item = _activeVocab[_currentIndex];

                              return Transform(
                                alignment: Alignment.center,
                                transform: Matrix4.identity()
                                  ..setEntry(3, 2, 0.0012)
                                  ..rotateY(angle),
                                child: showBack
                                    ? Transform(
                                        alignment: Alignment.center,
                                        transform: Matrix4.identity()
                                          ..rotateY(math.pi),
                                        child: _FlashcardBack(
                                          item: item,
                                          height: cardHeight,
                                          readings: widget.readings,
                                          languageCode: widget.languageCode,
                                        ),
                                      )
                                    : _FlashcardFront(
                                        item: item,
                                        height: cardHeight,
                                        languageCode: widget.languageCode,
                                      ),
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Action Controls
                        SrsActionBar(
                          prompt: _isFlipped
                              ? 'Mức độ ghi nhớ của bạn?'
                              : 'Lật thẻ trước khi đánh giá',
                          actions: [
                            SrsActionOption(
                              label: 'Chưa thuộc',
                              color: colors.error,
                              onTap: (_isFlipped && !_isSubmitting)
                                  ? () => _rateCard(1, false)
                                  : null,
                            ),
                            SrsActionOption(
                              label: 'Đã thuộc',
                              color: AppPalette.matchaFor(theme.brightness),
                              onTap: (_isFlipped && !_isSubmitting)
                                  ? () => _rateCard(5, true)
                                  : null,
                            ),
                          ],
                        ),
                        if (_undoStack.isNotEmpty) ...[
                          const SizedBox(height: 8),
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
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
    );
  }
}

class _FlashcardFront extends StatelessWidget {
  final VocabItem item;
  final double height;
  final String languageCode;

  const _FlashcardFront({
    required this.item,
    required this.height,
    this.languageCode = 'ja-JP',
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final settings = DisplaySettingsScope.of(context);

    return Card(
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final minInnerHeight = math.max(0.0, constraints.maxHeight - 48);
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: minInnerHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox.shrink(),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (item.partOfSpeech.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: colors.primary.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              item.partOfSpeech,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: colors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                item.word,
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  fontSize: 36,
                                  fontWeight: FontWeight.w800,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            const SizedBox(width: 4),
                            JapaneseAudioButton(
                              text: item.word.isNotEmpty
                                  ? item.word
                                  : item.reading,
                              size: 22,
                              languageCode: languageCode,
                            ),
                          ],
                        ),
                        if (settings.showReading && item.reading.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            item.reading,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: colors.primary,
                            ),
                          ),
                        ],
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.touch_app_outlined,
                            size: 15,
                            color: theme.textTheme.bodySmall?.color,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Chạm để lật thẻ',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _FlashcardBack extends StatelessWidget {
  final VocabItem item;
  final double height;
  final Map<String, String> readings;
  final String languageCode;

  const _FlashcardBack({
    required this.item,
    required this.height,
    this.readings = const {},
    this.languageCode = 'ja-JP',
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final settings = DisplaySettingsScope.of(context);
    final bothHidden = !settings.showReading && !settings.showMeaningVi;

    return Card(
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final minInnerHeight = math.max(0.0, constraints.maxHeight - 48);
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: minInnerHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox.shrink(),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                settings.showReading && item.reading.isNotEmpty
                                    ? '${item.word} (${item.reading})'
                                    : item.word,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            const SizedBox(width: 4),
                            JapaneseAudioButton(
                              text: item.word.isNotEmpty
                                  ? item.word
                                  : item.reading,
                              size: 18,
                              languageCode: languageCode,
                            ),
                          ],
                        ),
                        if (bothHidden) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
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
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: colors.primary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        if (item.exampleJp.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colors.primary.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Center(
                                        child: languageCode
                                                .toLowerCase()
                                                .startsWith('en')
                                            ? Text(
                                                item.exampleJp,
                                                style: theme
                                                    .textTheme.bodyMedium
                                                    ?.copyWith(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              )
                                            : FuriganaText(
                                                text: item.exampleJp,
                                                readings: readings,
                                                showFurigana:
                                                    settings.showReading,
                                                style: theme
                                                    .textTheme.bodyMedium
                                                    ?.copyWith(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    JapaneseAudioButton(
                                      text: item.exampleJp,
                                      size: 18,
                                      languageCode: languageCode,
                                    ),
                                  ],
                                ),
                                if (settings.showMeaningVi &&
                                    item.exampleVi.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    item.exampleVi,
                                    style: theme.textTheme.bodySmall,
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Row(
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
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
