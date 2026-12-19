import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/settings/display_settings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/furigana_text.dart';
import '../../../core/widgets/japanese_audio_button.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../core/widgets/study_sheet_header.dart';

/// Full-height bottom drawer displaying detailed grammar explanation,
/// multiple contextual examples, and "Học thêm" / "Đã hiểu" actions.
class GrammarDetailSheet extends StatefulWidget {
  final String lessonTitle;
  final GrammarPoint point;
  final List<VocabItem> lessonVocab;
  final List<KaiwaLine> lessonKaiwa;
  final Map<String, String> readings;
  final bool isUnderstood;
  final Future<void> Function(bool isDone) onSetUnderstood;
  final String languageCode;

  const GrammarDetailSheet({
    super.key,
    required this.lessonTitle,
    required this.point,
    this.lessonVocab = const [],
    this.lessonKaiwa = const [],
    this.readings = const {},
    required this.isUnderstood,
    required this.onSetUnderstood,
    this.languageCode = 'ja-JP',
  });

  @override
  State<GrammarDetailSheet> createState() => _GrammarDetailSheetState();
}

class _GrammarDetailSheetState extends State<GrammarDetailSheet> {
  bool _isSaving = false;

  Future<void> _handleSetUnderstood(bool isDone) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      await widget.onSetUnderstood(isDone);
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

  List<({String jp, String vi})> _collectExtraExamples() {
    final primaryJp = widget.point.exampleJp.trim();
    final extras = <({String jp, String vi})>[];
    final seen = <String>{if (primaryJp.isNotEmpty) primaryJp};

    for (final line in widget.lessonKaiwa) {
      final jp = line.textJp.trim();
      if (jp.isEmpty || seen.contains(jp)) continue;
      seen.add(jp);
      extras.add((jp: jp, vi: line.meaningVi.trim()));
      if (extras.length >= 3) return extras;
    }

    for (final v in widget.lessonVocab) {
      final jp = v.exampleJp.trim();
      if (jp.isEmpty || seen.contains(jp)) continue;
      seen.add(jp);
      extras.add((jp: jp, vi: v.exampleVi.trim()));
      if (extras.length >= 3) break;
    }
    return extras;
  }

  @override
  Widget build(BuildContext context) {
    final lessonTitle = widget.lessonTitle;
    final point = widget.point;
    final readings = widget.readings;
    final isUnderstood = widget.isUnderstood;
    final languageCode = widget.languageCode;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final settings = DisplaySettingsScope.of(context);
    final doneColor = AppPalette.matchaFor(theme.brightness);
    final grammarAccent = AppPalette.slateTealFor(theme.brightness);
    final extraAccent = AppPalette.amberFor(theme.brightness);
    final extraExamples = _collectExtraExamples();

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.92,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StudySheetHeader(
              title: 'Chi tiết ngữ pháp',
              subtitle: lessonTitle,
            ),

            // Scrollable detail body
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  // Pattern card + status pill
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: grammarAccent.withValues(alpha: isDark ? 0.10 : 0.07),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: grammarAccent.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StatusBadge(
                          isMastered: isUnderstood,
                          masteredLabel: 'Đã hiểu',
                        ),
                        const SizedBox(height: 10),
                        Text(
                          point.pattern,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: grammarAccent,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Detailed Explanation
                  Text(
                    'Ý nghĩa & Cách dùng',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      point.explanation,
                      style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Primary Example
                  if (point.exampleJp.isNotEmpty) ...[
                    Text(
                      'Ví dụ trọng tâm',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _GrammarExampleTile(
                      jp: point.exampleJp,
                      vi: point.exampleVi,
                      readings: readings,
                      showReading: settings.showReading,
                      showVi: settings.showMeaningVi,
                      accentColor: grammarAccent,
                      languageCode: languageCode,
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Additional contextual examples from the lesson
                  if (extraExamples.isNotEmpty) ...[
                    Text(
                      'Ví dụ mở rộng trong bài',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (var i = 0; i < extraExamples.length; i++) ...[
                      _GrammarExampleTile(
                        jp: extraExamples[i].jp,
                        vi: extraExamples[i].vi,
                        readings: readings,
                        showReading: settings.showReading,
                        showVi: settings.showMeaningVi,
                        accentColor: extraAccent,
                        languageCode: languageCode,
                      ),
                      if (i + 1 < extraExamples.length)
                        const SizedBox(height: 10),
                    ],
                  ],
                ],
              ),
            ),

            // Bottom pinned 2 options: Học thêm & Đã hiểu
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
                          _isSaving ? null : () => _handleSetUnderstood(false),
                      icon: const Icon(Icons.menu_book_rounded, size: 18),
                      label: const Text('Học thêm'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: doneColor,
                        foregroundColor: AppPalette.onAccent(doneColor),
                      ),
                      onPressed:
                          _isSaving ? null : () => _handleSetUnderstood(true),
                      icon: const Icon(Icons.check_circle_rounded, size: 18),
                      label: const Text('Đã hiểu'),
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

class _GrammarExampleTile extends StatelessWidget {
  final String jp;
  final String vi;
  final Map<String, String> readings;
  final bool showReading;
  final bool showVi;
  final Color accentColor;
  final String languageCode;

  const _GrammarExampleTile({
    required this.jp,
    required this.vi,
    this.readings = const {},
    this.showReading = true,
    required this.showVi,
    required this.accentColor,
    this.languageCode = 'ja-JP',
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
                child: languageCode.toLowerCase().startsWith('en')
                    ? Text(
                        jp,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    : FuriganaText(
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
                size: 20,
                color: accentColor,
                languageCode: languageCode,
              ),
            ],
          ),
          if (showVi && vi.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(vi, style: theme.textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}
