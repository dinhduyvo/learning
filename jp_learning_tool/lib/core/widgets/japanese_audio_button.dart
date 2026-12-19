import 'package:material_ui/material_ui.dart';

import '../audio/japanese_tts_service.dart';

/// Compact audio icon button that pronounces [text] in [languageCode] (default `'ja-JP'`).
class JapaneseAudioButton extends StatefulWidget {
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
  State<JapaneseAudioButton> createState() => _JapaneseAudioButtonState();
}

class _JapaneseAudioButtonState extends State<JapaneseAudioButton> {
  bool _isPlaying = false;

  Future<void> _handleSpeak() async {
    if (_isPlaying) return;
    setState(() => _isPlaying = true);
    try {
      final ok = await JapaneseTtsService.instance.speak(
        widget.text,
        languageCode: widget.languageCode,
      );
      if (!ok && mounted) {
        _showTtsError();
      }
    } catch (_) {
      if (mounted) {
        _showTtsError();
      }
    } finally {
      if (mounted) {
        setState(() => _isPlaying = false);
      }
    }
  }

  void _showTtsError() {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(
        content: Text(
          'Không thể phát âm thanh. Vui lòng kiểm tra gói giọng đọc TTS trên thiết bị.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final iconColor = widget.color ?? colors.primary;
    return Semantics(
      button: true,
      enabled: !_isPlaying,
      label: widget.tooltip,
      child: IconButton(
        tooltip: widget.tooltip,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        padding: const EdgeInsets.all(8),
        icon: _isPlaying
            ? SizedBox(
                width: widget.size,
                height: widget.size,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: iconColor,
                ),
              )
            : Icon(
                Icons.volume_up_rounded,
                size: widget.size,
                color: iconColor,
              ),
        onPressed: _isPlaying ? null : _handleSpeak,
      ),
    );
  }
}
