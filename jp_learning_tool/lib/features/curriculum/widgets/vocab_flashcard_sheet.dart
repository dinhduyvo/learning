import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/japanese_audio_button.dart';
import '../../../repositories/study_repository.dart';

class VocabFlashcardSheet extends StatefulWidget {
  final String userId;
  final String lessonTitle;
  final List<VocabItem> vocab;
  final StudyRepository studyRepository;

  const VocabFlashcardSheet({
    super.key,
    required this.userId,
    required this.lessonTitle,
    required this.vocab,
    required this.studyRepository,
  });

  @override
  State<VocabFlashcardSheet> createState() => _VocabFlashcardSheetState();
}

class _VocabFlashcardSheetState extends State<VocabFlashcardSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flipController;
  int _currentIndex = 0;
  bool _isFlipped = false;
  bool _showReadingOnFront = true;
  bool _isFinished = false;
  int _reviewedCount = 0;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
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

  Future<void> _rateCard(int quality) async {
    final item = widget.vocab[_currentIndex];
    await widget.studyRepository.recordSrsReview(
      userId: widget.userId,
      itemType: 'vocab',
      itemId: item.id,
      quality: quality,
    );

    if (!mounted) return;
    _reviewedCount++;
    if (_currentIndex + 1 >= widget.vocab.length) {
      setState(() => _isFinished = true);
    } else {
      _flipController.reset();
      setState(() {
        _currentIndex++;
        _isFlipped = false;
      });
    }
  }

  void _restart() {
    _flipController.reset();
    setState(() {
      _currentIndex = 0;
      _isFlipped = false;
      _isFinished = false;
      _reviewedCount = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return SafeArea(
      child: Padding(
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
                        'Flashcard Từ vựng (SRS)',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        widget.lessonTitle,
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (!_isFinished)
                  IconButton(
                    tooltip: _showReadingOnFront
                        ? 'Ẩn phiên âm mặt trước'
                        : 'Hiện phiên âm mặt trước',
                    icon: Icon(
                      _showReadingOnFront
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () => setState(
                      () => _showReadingOnFront = !_showReadingOnFront,
                    ),
                  ),
                IconButton(
                  tooltip: 'Đóng',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (_isFinished) ...[
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: (isDark ? AppPalette.matchaSoft : AppPalette.matcha)
                      .withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: (isDark ? AppPalette.matchaSoft : AppPalette.matcha)
                        .withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.celebration_rounded,
                      size: 48,
                      color: isDark ? AppPalette.matchaSoft : AppPalette.matcha,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Hoàn thành phiên ôn tập!',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Bạn đã ghi nhận $_reviewedCount thẻ vào lịch ôn tập SRS.',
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
              ),
            ] else ...[
              // Progress indicator
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: (_currentIndex + 1) / widget.vocab.length,
                        minHeight: 6,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${_currentIndex + 1} / ${widget.vocab.length}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // 3D Flip Card
              GestureDetector(
                onTap: _toggleFlip,
                child: AnimatedBuilder(
                  animation: _flipController,
                  builder: (context, _) {
                    final angle = _flipController.value * math.pi;
                    final showBack = angle > math.pi / 2;
                    final item = widget.vocab[_currentIndex];

                    return Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0012)
                        ..rotateY(angle),
                      child: showBack
                          ? Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.identity()..rotateY(math.pi),
                              child: _FlashcardBack(item: item),
                            )
                          : _FlashcardFront(
                              item: item,
                              showReading: _showReadingOnFront,
                            ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),

              // Action Controls
              if (!_isFlipped)
                FilledButton.icon(
                  onPressed: _toggleFlip,
                  icon: const Icon(Icons.flip_rounded),
                  label: const Text('Lật thẻ xem nghĩa'),
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Mức độ ghi nhớ của bạn?',
                      style: theme.textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _SrsRatingButton(
                            label: 'Quên',
                            color: colors.error,
                            onTap: () => _rateCard(1),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SrsRatingButton(
                            label: 'Khó',
                            color: isDark
                                ? AppPalette.amberSoft
                                : AppPalette.amber,
                            onTap: () => _rateCard(3),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SrsRatingButton(
                            label: 'Tốt',
                            color: colors.primary,
                            onTap: () => _rateCard(4),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SrsRatingButton(
                            label: 'Dễ',
                            color: isDark
                                ? AppPalette.matchaSoft
                                : AppPalette.matcha,
                            onTap: () => _rateCard(5),
                          ),
                        ),
                      ],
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

class _FlashcardFront extends StatelessWidget {
  final VocabItem item;
  final bool showReading;

  const _FlashcardFront({required this.item, required this.showReading});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      child: Container(
        height: 240,
        padding: const EdgeInsets.all(24),
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (item.partOfSpeech.isNotEmpty)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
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
                  text: item.word.isNotEmpty ? item.word : item.reading,
                  size: 22,
                ),
              ],
            ),
            if (showReading && item.reading.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                item.reading,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colors.primary,
                ),
              ),
            ],
            const Spacer(),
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
                  'Chạm để lật thẻ',
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FlashcardBack extends StatelessWidget {
  final VocabItem item;

  const _FlashcardBack({required this.item});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      child: Container(
        height: 240,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    '${item.word} (${item.reading})',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(width: 4),
                JapaneseAudioButton(
                  text: item.word.isNotEmpty ? item.word : item.reading,
                  size: 18,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              item.meaning,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: colors.primary,
              ),
              textAlign: TextAlign.center,
            ),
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
                          child: Text(
                            item.exampleJp,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(width: 4),
                        JapaneseAudioButton(
                          text: item.exampleJp,
                          size: 18,
                        ),
                      ],
                    ),
                    if (item.exampleVi.isNotEmpty) ...[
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
      ),
    );
  }
}

class _SrsRatingButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _SrsRatingButton({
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
