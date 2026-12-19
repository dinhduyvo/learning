import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/settings/display_settings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/furigana_text.dart';
import '../../../core/widgets/japanese_audio_button.dart';

/// Full-height bottom drawer displaying vocabulary details, contextual example,
/// and "Học thêm" / "Đã thuộc" mastery actions.
class VocabDetailSheet extends StatefulWidget {
  final String lessonTitle;
  final VocabItem item;
  final Map<String, String> readings;
  final bool isEnglish;
  final String languageCode;
  final bool isMastered;
  final Future<void> Function(bool isDone) onSetMastered;

  const VocabDetailSheet({
    super.key,
    required this.lessonTitle,
    required this.item,
    this.readings = const {},
    this.isEnglish = false,
    this.languageCode = 'ja-JP',
    required this.isMastered,
    required this.onSetMastered,
  });

  @override
  State<VocabDetailSheet> createState() => _VocabDetailSheetState();
}

class _VocabDetailSheetState extends State<VocabDetailSheet> {
  bool _isSaving = false;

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

  @override
  Widget build(BuildContext context) {
    final lessonTitle = widget.lessonTitle;
    final item = widget.item;
    final readings = widget.readings;
    final isEnglish = widget.isEnglish;
    final languageCode = widget.languageCode;
    final isMastered = widget.isMastered;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final settings = DisplaySettingsScope.of(context);
    final doneColor = isDark ? AppPalette.matchaSoft : AppPalette.matcha;

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.85,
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
                              'Chi tiết từ vựng',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              lessonTitle,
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
                                color: isMastered
                                    ? doneColor.withValues(alpha: 0.16)
                                    : colors.surface,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color:
                                      isMastered ? doneColor : colors.outline,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isMastered
                                        ? Icons.check_circle_rounded
                                        : Icons.school_outlined,
                                    size: 14,
                                    color: isMastered
                                        ? doneColor
                                        : colors.onSurface,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    isMastered ? 'Đã thuộc' : 'Cần học thêm',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: isMastered
                                          ? doneColor
                                          : colors.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            if (item.partOfSpeech.isNotEmpty)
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
                                  item.partOfSpeech,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 10,
                                runSpacing: 6,
                                children: [
                                  Text(
                                    item.word,
                                    style:
                                        theme.textTheme.headlineSmall?.copyWith(
                                      color: colors.primary,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  if (!isEnglish &&
                                      settings.showReading &&
                                      item.reading.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colors.surface,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        item.reading,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: colors.primary,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            JapaneseAudioButton(
                              text:
                                  item.word.isNotEmpty ? item.word : item.reading,
                              languageCode: languageCode,
                              tooltip: isEnglish
                                  ? 'Phát âm tiếng Anh'
                                  : 'Phát âm tiếng Nhật',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (settings.showMeaningVi && item.meaning.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text(
                      'Nghĩa tiếng Việt',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest
                            .withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        item.meaning,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                  if (item.exampleJp.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      'Ví dụ',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(12),
                        border: Border(
                          left: BorderSide(color: colors.primary, width: 3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: isEnglish
                                    ? Text(
                                        item.exampleJp,
                                        style:
                                            theme.textTheme.bodyLarge?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      )
                                    : FuriganaText(
                                        text: item.exampleJp,
                                        readings: readings,
                                        showFurigana: settings.showReading,
                                        style:
                                            theme.textTheme.bodyLarge?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                              ),
                              const SizedBox(width: 6),
                              JapaneseAudioButton(
                                text: item.exampleJp,
                                size: 20,
                                color: colors.primary,
                                languageCode: languageCode,
                                tooltip: isEnglish
                                    ? 'Phát âm tiếng Anh'
                                    : 'Phát âm tiếng Nhật',
                              ),
                            ],
                          ),
                          if (settings.showMeaningVi &&
                              item.exampleVi.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              item.exampleVi,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ],
                      ),
                    ),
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
