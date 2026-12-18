import 'package:material_ui/material_ui.dart';

import '../audio/japanese_tts_service.dart';

/// Compact audio icon button that pronounces [text] in [languageCode] (default `'ja-JP'`).
class JapaneseAudioButton extends StatelessWidget {
  final String text;
  final double size;
  final Color? color;
  final String tooltip;
  final String languageCode;

  const JapaneseAudioButton({
    super.key,
    required this.text,
    this.size = 20,
    this.color,
    this.tooltip = 'Phát âm tiếng Nhật',
    this.languageCode = 'ja-JP',
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      padding: const EdgeInsets.all(4),
      icon: Icon(
        Icons.volume_up_rounded,
        size: size,
        color: color ?? colors.primary,
      ),
      onPressed: () =>
          JapaneseTtsService.instance.speak(text, languageCode: languageCode),
    );
  }
}
