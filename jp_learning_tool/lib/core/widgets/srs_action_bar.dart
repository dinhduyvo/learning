import 'package:material_ui/material_ui.dart';

/// Descriptor for a single action inside [SrsActionBar].
class SrsActionOption {
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const SrsActionOption({
    required this.label,
    required this.color,
    required this.onTap,
  });
}

/// Shared 52–56dp SRS rating action bar with Material-clipped ink ripples.
class SrsActionBar extends StatelessWidget {
  final String? prompt;
  final List<SrsActionOption> actions;

  const SrsActionBar({
    super.key,
    this.prompt = 'Mức độ ghi nhớ của bạn?',
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tintAlpha = isDark ? 0.05 : 0.08;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (prompt != null && prompt!.isNotEmpty) ...[
          Text(
            prompt!,
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
        ],
        Row(
          children: [
            for (var i = 0; i < actions.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: _SrsActionButton(
                  option: actions[i],
                  tintAlpha: tintAlpha,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _SrsActionButton extends StatelessWidget {
  final SrsActionOption option;
  final double tintAlpha;

  const _SrsActionButton({
    required this.option,
    required this.tintAlpha,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    final enabled = option.onTap != null;
    final effectiveColor = enabled
        ? option.color
        : Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.5);

    return Semantics(
      button: true,
      enabled: enabled,
      label: option.label,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: option.onTap,
          borderRadius: radius,
          child: Ink(
            decoration: BoxDecoration(
              color: option.color.withValues(alpha: tintAlpha),
              borderRadius: radius,
              border: Border.all(
                color: option.color.withValues(alpha: enabled ? 0.48 : 0.22),
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 54),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                child: Center(
                  child: Text(
                    option.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: effectiveColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
