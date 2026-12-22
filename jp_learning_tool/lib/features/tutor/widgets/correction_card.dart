import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../data/tutor_gateway.dart';

/// Displays structured grammar/vocabulary corrections from AI Tutor (REQ-09a).
class CorrectionCard extends StatelessWidget {
  final List<TutorCorrectionDto> corrections;

  const CorrectionCard({
    super.key,
    required this.corrections,
  });

  @override
  Widget build(BuildContext context) {
    if (corrections.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final brightness = theme.brightness;
    final amber = AppPalette.amberFor(brightness);
    final sakura = AppPalette.sakuraFor(brightness);
    final matcha = AppPalette.matchaFor(brightness);

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: amber.withValues(alpha: brightness == Brightness.dark ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: amber.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_fix_high_rounded, size: 15, color: amber),
              const SizedBox(width: 6),
              Text(
                'Gợi ý sửa lỗi',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: amber,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < corrections.length; i++) ...[
            if (i > 0) const Divider(height: 12),
            _CorrectionItem(
              correction: corrections[i],
              sakura: sakura,
              matcha: matcha,
            ),
          ],
        ],
      ),
    );
  }
}

class _CorrectionItem extends StatelessWidget {
  final TutorCorrectionDto correction;
  final Color sakura;
  final Color matcha;

  const _CorrectionItem({
    required this.correction,
    required this.sakura,
    required this.matcha,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          runSpacing: 4,
          children: [
            if (correction.wrong.isNotEmpty)
              Text(
                correction.wrong,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: sakura,
                  decoration: TextDecoration.lineThrough,
                  fontWeight: FontWeight.w500,
                ),
              ),
            if (correction.wrong.isNotEmpty && correction.right.isNotEmpty)
              Icon(
                Icons.arrow_forward_rounded,
                size: 14,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            if (correction.right.isNotEmpty)
              Text(
                correction.right,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: matcha,
                  fontWeight: FontWeight.w700,
                ),
              ),
          ],
        ),
        if (correction.explanationVi.isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            correction.explanationVi,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}
