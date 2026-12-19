import 'package:material_ui/material_ui.dart';

import '../settings/display_settings.dart';

/// Uniform modal bottom-sheet header shared across all study surfaces.
class StudySheetHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool showDisplayToggles;
  final bool showDivider;
  final bool isFullScreen;
  final VoidCallback? onClose;

  const StudySheetHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.showDisplayToggles = true,
    this.showDivider = true,
    this.isFullScreen = false,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(20, isFullScreen ? 8 : 12, 12, 8),
          child: Column(
            children: [
              if (!isFullScreen) ...[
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
              ],
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          subtitle,
                          style: theme.textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (showDisplayToggles) const DisplayToggleButtons(),
                  IconButton(
                    tooltip: 'Đóng',
                    icon: const Icon(Icons.close_rounded),
                    onPressed:
                        onClose ?? () => Navigator.of(context).maybePop(),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (showDivider) const Divider(height: 1),
      ],
    );
  }
}

/// Prompts the learner before leaving an in-progress full-screen study session.
Future<bool> showStudyExitDialog(
  BuildContext context, {
  String title = 'Thoát phiên luyện tập?',
  String message = 'Bạn đang luyện tập dở. Bạn có muốn thoát không?',
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Tiếp tục'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Thoát'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
