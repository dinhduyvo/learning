import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Shared favorite toggle icon button for flashcard and study sheets.
class FavoriteIconButton extends StatelessWidget {
  final bool isFavorite;
  final VoidCallback onTap;

  const FavoriteIconButton({
    super.key,
    required this.isFavorite,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final favColor = AppPalette.sakuraFor(Theme.of(context).brightness);
    final label = isFavorite ? 'Bỏ yêu thích' : 'Yêu thích để học lại sau';

    return MergeSemantics(
      child: Semantics(
        toggled: isFavorite,
        child: IconButton(
          tooltip: label,
          onPressed: onTap,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: Icon(
            isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            color: isFavorite ? favColor : Theme.of(context).colorScheme.outline,
            size: 22,
          ),
        ),
      ),
    );
  }
}
