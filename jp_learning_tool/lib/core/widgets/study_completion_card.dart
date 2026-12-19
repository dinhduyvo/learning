import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Shared completion summary card for flashcard, writing, and roleplay sessions.
class StudyCompletionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String restartLabel;
  final String doneLabel;
  final VoidCallback onRestart;
  final VoidCallback onDone;
  final IconData icon;
  final Color? accentColor;

  const StudyCompletionCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.restartLabel = 'Ôn lại',
    this.doneLabel = 'Xong',
    required this.onRestart,
    required this.onDone,
    this.icon = Icons.celebration_rounded,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = accentColor ?? AppPalette.matchaFor(theme.brightness);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: accent),
          const SizedBox(height: 12),
          Text(
            title,
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onRestart,
                  child: Text(restartLabel),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: onDone,
                  child: Text(doneLabel),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
