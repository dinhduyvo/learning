import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/settings/display_settings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/furigana_text.dart';
import '../../../core/widgets/japanese_audio_button.dart';

/// Full-height bottom drawer displaying Kanji details, On/Kun readings,
/// related vocabulary/sentence examples, and "Học thêm" / "Đã thuộc" actions.
class KanjiDetailSheet extends StatefulWidget {
  final String lessonTitle;
  final KanjiItem kanji;
  final List<VocabItem> lessonVocab;
  final List<KaiwaLine> lessonKaiwa;
  final Future<List<VocabItem>> Function(String character)?
      loadExtraVocabExamples;
  final Map<String, String> readings;
  final bool isMastered;
  final Future<void> Function(bool isDone) onSetMastered;
  final VoidCallback? onPracticeWriting;

  const KanjiDetailSheet({
    super.key,
    required this.lessonTitle,
    required this.kanji,
    this.lessonVocab = const [],
    this.lessonKaiwa = const [],
    this.loadExtraVocabExamples,
    this.readings = const {},
    required this.isMastered,
    required this.onSetMastered,
    this.onPracticeWriting,
  });

  @override
  State<KanjiDetailSheet> createState() => _KanjiDetailSheetState();
}

class _KanjiDetailSheetState extends State<KanjiDetailSheet> {
  List<VocabItem> _extraVocab = const [];
  bool _isLoadingExtra = false;
  bool _extraLoadFailed = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadExtraIfNeeded();
  }

  Future<void> _loadExtraIfNeeded() async {
    final loader = widget.loadExtraVocabExamples;
    if (loader == null) return;
    final inLesson = _matchingLessonVocab();
    if (inLesson.length >= 3) return;
    setState(() {
      _isLoadingExtra = true;
      _extraLoadFailed = false;
    });
    try {
      final loaded = await loader(widget.kanji.character);
      if (!mounted) return;
      setState(() {
        _extraVocab = loaded;
        _isLoadingExtra = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingExtra = false;
        _extraLoadFailed = true;
      });
    }
  }

  Future<void> _handleSetMastered(bool isDone) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      await widget.onSetMastered(isDone);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text('Không thể cập nhật tiến độ. Vui lòng thử lại.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  List<VocabItem> _matchingLessonVocab() {
    final ch = widget.kanji.character;
    if (ch.isEmpty) return const [];
    return widget.lessonVocab
        .where((v) => v.word.contains(ch) || v.exampleJp.contains(ch))
        .toList();
  }

  List<VocabItem> _collectVocabExamples() {
    final seenIds = <String>{};
    final result = <VocabItem>[];
    for (final v in _matchingLessonVocab()) {
      if (seenIds.add(v.id)) {
        result.add(v);
        if (result.length >= 5) return result;
      }
    }
    for (final v in _extraVocab) {
      if (seenIds.add(v.id)) {
        result.add(v);
        if (result.length >= 5) return result;
      }
    }
    return result;
  }

  List<KaiwaLine> _collectKaiwaExamples() {
    final ch = widget.kanji.character;
    if (ch.isEmpty) return const [];
    return widget.lessonKaiwa
        .where((line) => line.textJp.contains(ch))
        .take(2)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final settings = DisplaySettingsScope.of(context);
    final doneColor = isDark ? AppPalette.matchaSoft : AppPalette.matcha;
    final kanji = widget.kanji;

    final vocabExamples = _collectVocabExamples();
    final kaiwaExamples = _collectKaiwaExamples();

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.88,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag handle + Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
              child: Column(
                children: [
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
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Chi tiết Kanji',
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
                      const DisplayToggleButtons(),
                      IconButton(
                        tooltip: 'Đóng',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Scrollable detail body
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: colors.primary.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: widget.isMastered
                                    ? doneColor.withValues(alpha: 0.16)
                                    : colors.surface,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: widget.isMastered
                                      ? doneColor
                                      : colors.outline,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    widget.isMastered
                                        ? Icons.check_circle_rounded
                                        : Icons.school_outlined,
                                    size: 14,
                                    color: widget.isMastered
                                        ? doneColor
                                        : colors.onSurface,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    widget.isMastered
                                        ? 'Đã thuộc'
                                        : 'Cần học thêm',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: widget.isMastered
                                          ? doneColor
                                          : colors.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: colors.outline.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${kanji.strokes} nét',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              width: 78,
                              height: 78,
                              decoration: BoxDecoration(
                                color: colors.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: colors.primary.withValues(alpha: 0.28),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                kanji.character,
                                style: TextStyle(
                                  fontSize: 44,
                                  fontWeight: FontWeight.w800,
                                  color: colors.onSurface,
                                  height: 1.0,
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (settings.showMeaningVi &&
                                      kanji.meaning.isNotEmpty) ...[
                                    Text(
                                      kanji.meaning,
                                      style: theme.textTheme.titleLarge
                                          ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: colors.primary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                  ],
                                  if (settings.showReading &&
                                      kanji.onyomi.isNotEmpty)
                                    Text(
                                      'On: ${kanji.onyomi}',
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  if (settings.showReading &&
                                      kanji.kunyomi.isNotEmpty)
                                    Text(
                                      'Kun: ${kanji.kunyomi}',
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            JapaneseAudioButton(
                              text: kanji.character,
                              languageCode: 'ja-JP',
                              tooltip: 'Phát âm tiếng Nhật',
                            ),
                          ],
                        ),
                        if (widget.onPracticeWriting != null) ...[
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.tonalIcon(
                              onPressed: () {
                                Navigator.of(context).pop();
                                widget.onPracticeWriting!();
                              },
                              icon: const Icon(Icons.draw_rounded, size: 18),
                              label: const Text('Luyện viết chữ này'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  Text(
                    'Ví dụ',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_isLoadingExtra &&
                      vocabExamples.isEmpty &&
                      kaiwaExamples.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_extraLoadFailed &&
                      vocabExamples.isEmpty &&
                      kaiwaExamples.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colors.errorContainer.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Không thể tải thêm ví dụ.',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _loadExtraIfNeeded,
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text('Thử lại'),
                          ),
                        ],
                      ),
                    )
                  else if (vocabExamples.isEmpty && kaiwaExamples.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest
                            .withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Chưa có ví dụ liên quan cho chữ Kanji này.',
                        style: theme.textTheme.bodyMedium,
                      ),
                    )
                  else ...[
                    for (var i = 0; i < vocabExamples.length; i++) ...[
                      _KanjiVocabExampleTile(
                        item: vocabExamples[i],
                        readings: widget.readings,
                        showReading: settings.showReading,
                        showVi: settings.showMeaningVi,
                        accentColor: colors.primary,
                      ),
                      if (i + 1 < vocabExamples.length ||
                          kaiwaExamples.isNotEmpty)
                        const SizedBox(height: 10),
                    ],
                    for (var i = 0; i < kaiwaExamples.length; i++) ...[
                      _KanjiSentenceExampleTile(
                        jp: kaiwaExamples[i].textJp,
                        vi: kaiwaExamples[i].meaningVi,
                        readings: widget.readings,
                        showReading: settings.showReading,
                        showVi: settings.showMeaningVi,
                        accentColor: colors.secondary,
                      ),
                      if (i + 1 < kaiwaExamples.length)
                        const SizedBox(height: 10),
                    ],
                  ],
                ],
              ),
            ),

            // Bottom pinned 2 options: Học thêm & Đã thuộc
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(top: BorderSide(color: colors.outline)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed:
                          _isSaving ? null : () => _handleSetMastered(false),
                      icon: const Icon(Icons.menu_book_rounded, size: 18),
                      label: const Text('Học thêm'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: doneColor,
                        foregroundColor: Colors.white,
                      ),
                      onPressed:
                          _isSaving ? null : () => _handleSetMastered(true),
                      icon: const Icon(Icons.check_circle_rounded, size: 18),
                      label: const Text('Đã thuộc'),
                    ),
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

class _KanjiVocabExampleTile extends StatelessWidget {
  final VocabItem item;
  final Map<String, String> readings;
  final bool showReading;
  final bool showVi;
  final Color accentColor;

  const _KanjiVocabExampleTile({
    required this.item,
    required this.readings,
    required this.showReading,
    required this.showVi,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: accentColor, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      item.word,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (showReading && item.reading.isNotEmpty)
                      Text(
                        '(${item.reading})',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: accentColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    if (showVi && item.meaning.isNotEmpty)
                      Text(
                        '— ${item.meaning}',
                        style: theme.textTheme.bodyMedium,
                      ),
                  ],
                ),
              ),
              JapaneseAudioButton(
                text: item.word.isNotEmpty ? item.word : item.reading,
                size: 18,
                color: accentColor,
                languageCode: 'ja-JP',
              ),
            ],
          ),
          if (item.exampleJp.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: FuriganaText(
                    text: item.exampleJp,
                    readings: readings,
                    showFurigana: showReading,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                JapaneseAudioButton(
                  text: item.exampleJp,
                  size: 18,
                  color: accentColor,
                  languageCode: 'ja-JP',
                ),
              ],
            ),
            if (showVi && item.exampleVi.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(item.exampleVi, style: theme.textTheme.bodySmall),
            ],
          ],
        ],
      ),
    );
  }
}

class _KanjiSentenceExampleTile extends StatelessWidget {
  final String jp;
  final String vi;
  final Map<String, String> readings;
  final bool showReading;
  final bool showVi;
  final Color accentColor;

  const _KanjiSentenceExampleTile({
    required this.jp,
    required this.vi,
    required this.readings,
    required this.showReading,
    required this.showVi,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: accentColor, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: FuriganaText(
                  text: jp,
                  readings: readings,
                  showFurigana: showReading,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              JapaneseAudioButton(
                text: jp,
                size: 18,
                color: accentColor,
                languageCode: 'ja-JP',
              ),
            ],
          ),
          if (showVi && vi.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(vi, style: theme.textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}
