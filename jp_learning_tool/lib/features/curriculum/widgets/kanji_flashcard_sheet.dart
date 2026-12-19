import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/settings/display_settings.dart';
import '../../../core/theme/app_theme.dart';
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

class _KanjiFlashcardSheetState extends State<KanjiFlashcardSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flipController;
  int _currentIndex = 0;
  bool _isFlipped = false;
  bool _isFinished = false;
  bool _isSubmitting = false;
  bool _isTogglingFavorite = false;
  int _reviewedCount = 0;
  late Set<String> _favoriteIds;

  @override
  void initState() {
    super.initState();
    _favoriteIds = Set<String>.from(widget.favoriteIds);
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
  }

  Future<void> _toggleCurrentFavorite() async {
    if (_isTogglingFavorite || widget.kanji.isEmpty) return;
    final item = widget.kanji[_currentIndex];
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
    if (_isSubmitting || widget.kanji.isEmpty) return;
    final item = widget.kanji[_currentIndex];
    setState(() => _isSubmitting = true);
    try {
      await widget.studyRepository.recordSrsReview(
        userId: widget.userId,
        itemType: 'kanji',
        itemId: item.id,
        quality: quality,
      );
      await widget.onToggleMastered?.call(item.id, isMastered);

      if (!mounted) return;
      setState(() {
        _reviewedCount++;
        if (_currentIndex + 1 >= widget.kanji.length) {
          _isFinished = true;
        } else {
          _currentIndex++;
          _isFlipped = false;
          _flipController.value = 0;
        }
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text(
              'Không thể lưu kết quả ôn tập. Vui lòng thử lại.',
            ),
          ),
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
      _currentIndex = 0;
      _isFlipped = false;
      _isFinished = false;
      _reviewedCount = 0;
      _flipController.value = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final total = widget.kanji.length;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: colors.outline,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Flashcard Kanji',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        widget.lessonTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const DisplayToggleButtons(),
                IconButton(
                  tooltip: 'Đóng',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (widget.kanji.isEmpty)
              _buildEmptyCard(theme, colors)
            else if (_isFinished)
              _buildFinishedCard(theme, isDark)
            else
              _buildFlashcardArea(theme, colors, isDark, total),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyCard(ThemeData theme, ColorScheme colors) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.45),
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

  Widget _buildFinishedCard(ThemeData theme, bool isDark) {
    final matcha = isDark ? AppPalette.matchaSoft : AppPalette.matcha;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: matcha.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: matcha.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Icon(Icons.celebration_rounded, size: 48, color: matcha),
          const SizedBox(height: 12),
          Text(
            'Hoàn thành phiên ôn Kanji!',
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Bạn đã ôn $_reviewedCount chữ Kanji và cập nhật lịch nhắc SRS.',
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _restart,
                  child: const Text('Ôn lại'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Xong'),
                ),
              ),
            ],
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
    final item = widget.kanji[_currentIndex];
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
            _KanjiFavoriteIconButton(
              isFavorite: _favoriteIds.contains(item.id),
              onTap: _toggleCurrentFavorite,
            ),
          ],
        ),
        const SizedBox(height: 18),
        GestureDetector(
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
        const SizedBox(height: 16),
        Text(
          'Mức độ ghi nhớ của bạn?',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _RateButton(
              label: 'Chưa thuộc',
              color: isDark ? AppPalette.sakuraSoft : AppPalette.sakura,
              onTap: () => _rateAndNext(1, false),
            ),
            const SizedBox(width: 10),
            _RateButton(
              label: 'Đã thuộc',
              color: isDark ? AppPalette.matchaSoft : AppPalette.matcha,
              onTap: () => _rateAndNext(5, true),
            ),
          ],
        ),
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
    return Container(
      constraints: const BoxConstraints(minHeight: 240),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withValues(alpha: 0.35), width: 1.2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            item.character,
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w800,
              color: colors.onSurface,
            ),
          ),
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
        ],
      ),
    );
  }
}

class _KanjiFavoriteIconButton extends StatelessWidget {
  final bool isFavorite;
  final VoidCallback onTap;

  const _KanjiFavoriteIconButton({
    required this.isFavorite,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final favColor = isDark ? AppPalette.sakuraSoft : AppPalette.sakura;

    return IconButton(
      tooltip: isFavorite ? 'Bỏ yêu thích' : 'Yêu thích để học lại sau',
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
      icon: Icon(
        isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        color: isFavorite ? favColor : Theme.of(context).colorScheme.outline,
        size: 22,
      ),
    );
  }
}

class _RateButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _RateButton({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.38)),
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
      ),
    );
  }
}
