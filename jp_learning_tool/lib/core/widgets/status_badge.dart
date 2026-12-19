import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Unified mastery / progress status pill shared across study detail sheets.
class StatusBadge extends StatelessWidget {
  final bool isMastered;
  final String masteredLabel;
  final String pendingLabel;

  const StatusBadge({
    super.key,
    required this.isMastered,
    this.masteredLabel = 'Đã thuộc',
    this.pendingLabel = 'Cần học thêm',
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final doneColor = AppPalette.matchaFor(theme.brightness);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: isMastered
            ? doneColor.withValues(alpha: isDark ? 0.08 : 0.07)
            : colors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isMastered ? doneColor : colors.outline,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isMastered ? Icons.check_circle_rounded : Icons.school_outlined,
            size: 14,
            color: isMastered ? doneColor : colors.onSurface,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              isMastered ? masteredLabel : pendingLabel,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: isMastered ? doneColor : colors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
