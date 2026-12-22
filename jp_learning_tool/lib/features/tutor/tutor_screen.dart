import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/db/app_database.dart';
import '../../core/stt/stt_engine.dart';
import '../../core/stt/stt_model_manager.dart';
import '../../core/stt/stt_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/furigana_text.dart';
import '../../repositories/curriculum_repository.dart';
import '../../repositories/tutor_repository.dart';
import 'data/tutor_gateway.dart';
import 'tutor_controller.dart';
import 'widgets/correction_card.dart';

/// Lesson-scoped AI Tutor conversation screen (REQ-09, REQ-09a, REQ-10).
///
/// Reserves [topBannerSlot] and [trailingMicSlot] for Story 5 (STT model banner
/// & microphone button).
class TutorScreen extends StatefulWidget {
  final String userId;
  final LessonDetailData lessonData;
  final TutorRepository tutorRepository;
  final TutorGateway? tutorGateway;
  final TutorController? controller;
  final SttModelManager? sttModelManager;
  final SttService? sttService;
  final Widget? topBannerSlot;
  final Widget? trailingMicSlot;

  const TutorScreen({
    super.key,
    required this.userId,
    required this.lessonData,
    required this.tutorRepository,
    this.tutorGateway,
    this.controller,
    this.sttModelManager,
    this.sttService,
    this.topBannerSlot,
    this.trailingMicSlot,
  });

  @override
  State<TutorScreen> createState() => _TutorScreenState();
}

class _TutorScreenState extends State<TutorScreen> {
  late final TutorController _controller;
  late final bool _ownsController;
  late final SttService? _sttService;
  late final bool _ownsSttService;
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  int _lastTurnCount = 0;
  bool _isListening = false;
  bool _isDecodingStt = false;
  String _pendingInputSource = 'typed';
  String? _sttNotice;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ??
        TutorController(
          userId: widget.userId,
          lessonData: widget.lessonData,
          tutorRepository: widget.tutorRepository,
          tutorGateway: widget.tutorGateway,
        );
    _ownsSttService = widget.sttService == null && widget.sttModelManager != null;
    _sttService = widget.sttService ??
        (widget.sttModelManager != null
            ? SttService(modelManager: widget.sttModelManager!)
            : null);
    widget.sttModelManager?.addListener(_onModelManagerChanged);
    if (widget.sttModelManager != null &&
        widget.sttModelManager!.status == SttModelStatus.notDownloaded) {
      unawaited(widget.sttModelManager!.ensureDownloaded());
    }
    _controller.addListener(_onControllerChanged);
    _controller.loadOrStart();
  }

  @override
  void dispose() {
    widget.sttModelManager?.removeListener(_onModelManagerChanged);
    if (_ownsSttService) {
      unawaited(_sttService?.dispose());
    }
    _controller.removeListener(_onControllerChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onModelManagerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _onControllerChanged() {
    final count = _controller.turns.length;
    if (count != _lastTurnCount) {
      _lastTurnCount = count;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scrollController.hasClients) return;
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      });
    }
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _submitInput() async {
    final text = _inputController.text.trim();
    if (text.isEmpty || _controller.isSending) return;
    final source = _pendingInputSource;
    _pendingInputSource = 'typed';
    _inputController.clear();
    await _controller.sendText(text, source: source);
  }

  Future<void> _toggleMic() async {
    final sttService = _sttService;
    if (sttService == null) {
      setState(() {
        _sttNotice =
            'Nhận dạng giọng nói chưa sẵn sàng. Bạn có thể gõ câu trả lời trực tiếp.';
      });
      return;
    }

    if (_isListening) {
      setState(() {
        _isListening = false;
        _isDecodingStt = true;
        _sttNotice = null;
      });
      try {
        final result = await sttService.stopListening();
        if (!mounted) return;
        setState(() {
          _isDecodingStt = false;
          if (result.text.isNotEmpty) {
            _inputController.text = result.text;
            _inputController.selection =
                TextSelection.collapsed(offset: result.text.length);
            _pendingInputSource = result.engine;
          } else {
            _sttNotice =
                'Không nghe rõ câu vừa nói. Bạn có thể thử lại hoặc gõ trực tiếp.';
          }
        });
      } on SttEngineException catch (e) {
        if (!mounted) return;
        setState(() {
          _isDecodingStt = false;
          _sttNotice = e.messageVi;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _isDecodingStt = false;
          _sttNotice =
              'Không thể nhận dạng giọng nói. Bạn vẫn có thể gõ câu trả lời trực tiếp.';
        });
      }
      return;
    }

    setState(() {
      _sttNotice = null;
    });
    try {
      await sttService.startListening();
      if (!mounted) return;
      setState(() {
        _isListening = true;
      });
    } on SttEngineException catch (e) {
      if (!mounted) return;
      setState(() {
        _isListening = false;
        _isDecodingStt = false;
        _sttNotice = e.messageVi;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isListening = false;
        _isDecodingStt = false;
        _sttNotice =
            'Không thể khởi động micro. Bạn vẫn có thể gõ câu trả lời trực tiếp.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brightness = theme.brightness;
    final turns = _controller.turns;
    final pendingLine = _controller.pendingLearnerLine;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Luyện với Tutor'),
            Text(
              widget.lessonData.lesson.title,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Chip(
              visualDensity: VisualDensity.compact,
              label: Text(
                _controller.isFreeMode ? 'Tự do' : 'Kịch bản',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          TextButton.icon(
            onPressed: _controller.isLoading || _controller.isSending
                ? null
                : _controller.resetConversation,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Bắt đầu lại'),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (widget.topBannerSlot != null)
              widget.topBannerSlot!
            else if (widget.sttModelManager != null)
              _SttModelBanner(manager: widget.sttModelManager!),
            if (_sttNotice != null)
              _NoticeBanner(
                icon: Icons.mic_off_rounded,
                color: AppPalette.amberFor(brightness),
                message: _sttNotice!,
                onDismiss: () => setState(() => _sttNotice = null),
              ),
            if (_controller.requiresRelogin)
              _NoticeBanner(
                icon: Icons.lock_outline_rounded,
                color: AppPalette.sakuraFor(brightness),
                message:
                    'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại để hỏi AI.',
              ),
            if (_controller.ttsNotice != null)
              _NoticeBanner(
                icon: Icons.volume_off_rounded,
                color: AppPalette.amberFor(brightness),
                message: _controller.ttsNotice!,
                onDismiss: _controller.clearTtsNotice,
              ),
            if (!_controller.isFreeMode && pendingLine != null)
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: theme.colorScheme.surfaceContainerLow,
                child: Text(
                  'Vai của bạn: ${pendingLine.speakerName} • Theo kịch bản hoặc hỏi tự do bất kỳ lúc nào',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            Expanded(
              child: _controller.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : turns.isEmpty
                      ? _EmptyConversationState(
                          isFreeMode: _controller.isFreeMode,
                          lessonTitle: widget.lessonData.lesson.title,
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                          itemCount: turns.length + (_controller.isSending ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index >= turns.length) {
                              return const _TypingIndicatorBubble();
                            }
                            final turn = turns[index];
                            if (turn.role == 'learner') {
                              return _LearnerBubble(turn: turn);
                            }
                            return _TutorBubble(
                              turn: turn,
                              vocabReadings: {
                                for (final v in widget.lessonData.vocab)
                                  if (v.word.isNotEmpty &&
                                      v.reading.isNotEmpty &&
                                      v.word != v.reading)
                                    v.word: v.reading,
                              },
                              canRetry: _controller.canRetry(turn.id),
                              isSending: _controller.isSending,
                              onRetry: () => _controller.retryTurn(turn.id),
                              onSpeak: () => _controller.speakTurn(turn),
                            );
                          },
                        ),
            ),
            _ChatInputBar(
              controller: _inputController,
              isSending: _controller.isSending,
              isLoading: _controller.isLoading,
              trailingMicSlot: widget.trailingMicSlot ??
                  _MicButton(
                    isListening: _isListening,
                    isDecoding: _isDecodingStt,
                    enabled: !_controller.isLoading &&
                        !_controller.isSending &&
                        !_isDecodingStt,
                    onPressed: _toggleMic,
                  ),
              onChanged: (value) {
                if (value.trim().isEmpty && _pendingInputSource != 'typed') {
                  _pendingInputSource = 'typed';
                }
              },
              onSubmit: _submitInput,
            ),
          ],
        ),
      ),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String message;
  final VoidCallback? onDismiss;

  const _NoticeBanner({
    required this.icon,
    required this.color,
    required this.message,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      color: color.withValues(alpha: 0.12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          if (onDismiss != null)
            IconButton(
              icon: Icon(Icons.close_rounded, size: 16, color: color),
              onPressed: onDismiss,
              visualDensity: VisualDensity.compact,
              tooltip: 'Đóng',
            ),
        ],
      ),
    );
  }
}

class _EmptyConversationState extends StatelessWidget {
  final bool isFreeMode;
  final String lessonTitle;

  const _EmptyConversationState({
    required this.isFreeMode,
    required this.lessonTitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.forum_outlined,
              size: 44,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              isFreeMode
                  ? 'Chế độ hội thoại tự do'
                  : 'Sẵn sàng luyện hội thoại',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Hãy nhập câu tiếng Nhật hoặc hỏi nghĩa từ vựng/ngữ pháp trong bài "$lessonTitle".',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LearnerBubble extends StatelessWidget {
  final TutorTurn turn;

  const _LearnerBubble({required this.turn});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.primary,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(16),
            bottomRight: Radius.circular(4),
          ),
        ),
        child: Text(
          turn.textJp,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onPrimary,
          ),
        ),
      ),
    );
  }
}

class _TutorBubble extends StatelessWidget {
  final TutorTurn turn;
  final Map<String, String> vocabReadings;
  final bool canRetry;
  final bool isSending;
  final VoidCallback onRetry;
  final VoidCallback onSpeak;

  const _TutorBubble({
    required this.turn,
    this.vocabReadings = const {},
    required this.canRetry,
    required this.isSending,
    required this.onRetry,
    required this.onSpeak,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brightness = theme.brightness;
    final isError = turn.source == 'error';
    final isAi = turn.source == 'ai';
    final sakura = AppPalette.sakuraFor(brightness);
    final indigo = AppPalette.indigoFor(brightness);

    if (isError) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.84,
          ),
          margin: const EdgeInsets.symmetric(vertical: 5),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: sakura.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: sakura.withValues(alpha: 0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline_rounded, size: 16, color: sakura),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      turn.textJp,
                      style: theme.textTheme.bodyMedium?.copyWith(color: sakura),
                    ),
                  ),
                ],
              ),
              if (canRetry) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: isSending ? null : onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Thử lại'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final corrections = TutorController.parseCorrections(turn.correctionsJson);

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.86,
        ),
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomRight: Radius.circular(16),
            bottomLeft: Radius.circular(4),
          ),
          border: Border.all(color: theme.colorScheme.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (isAi)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: indigo.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Tutor (AI)',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: indigo,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                else
                  Text(
                    turn.source == 'lookup' ? 'Tra cứu bài học' : 'Kịch bản',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                const Spacer(),
                IconButton(
                  onPressed: onSpeak,
                  icon: const Icon(Icons.volume_up_rounded, size: 18),
                  tooltip: 'Nghe lại',
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 4),
            FuriganaText(
              text: turn.textJp,
              readings: vocabReadings,
              fullReading: turn.reading.trim().isNotEmpty ? turn.reading : null,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            if (turn.reading.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                turn.reading,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (turn.translationVi.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                turn.translationVi,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (corrections.isNotEmpty) CorrectionCard(corrections: corrections),
          ],
        ),
      ),
    );
  }
}

class _TypingIndicatorBubble extends StatelessWidget {
  const _TypingIndicatorBubble();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 8),
            Text(
              'Tutor đang trả lời...',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatInputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool isSending;
  final bool isLoading;
  final Widget? trailingMicSlot;
  final ValueChanged<String>? onChanged;
  final VoidCallback onSubmit;

  const _ChatInputBar({
    required this.controller,
    required this.isSending,
    required this.isLoading,
    this.trailingMicSlot,
    this.onChanged,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(top: BorderSide(color: theme.colorScheme.outline)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              enabled: !isLoading,
              textInputAction: TextInputAction.send,
              onChanged: onChanged,
              onSubmitted: (_) => onSubmit(),
              decoration: const InputDecoration(
                hintText: 'Nhập câu tiếng Nhật hoặc hỏi nghĩa...',
                isDense: true,
              ),
            ),
          ),
          if (trailingMicSlot != null) ...[
            const SizedBox(width: 6),
            trailingMicSlot!,
          ],
          const SizedBox(width: 6),
          IconButton.filled(
            onPressed: isLoading || isSending ? null : onSubmit,
            icon: const Icon(Icons.send_rounded),
            tooltip: 'Gửi',
          ),
        ],
      ),
    );
  }
}

class _MicButton extends StatelessWidget {
  final bool isListening;
  final bool isDecoding;
  final bool enabled;
  final VoidCallback onPressed;

  const _MicButton({
    required this.isListening,
    required this.isDecoding,
    required this.enabled,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sakura = AppPalette.sakuraFor(theme.brightness);
    if (isDecoding) {
      return const SizedBox(
        width: 40,
        height: 40,
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    return IconButton(
      onPressed: enabled ? onPressed : null,
      tooltip: isListening ? 'Dừng ghi âm' : 'Nói tiếng Nhật',
      style: isListening
          ? IconButton.styleFrom(
              backgroundColor: sakura.withValues(alpha: 0.14),
              foregroundColor: sakura,
            )
          : null,
      icon: Icon(
        isListening ? Icons.stop_circle_rounded : Icons.mic_none_rounded,
      ),
    );
  }
}

class _SttModelBanner extends StatelessWidget {
  final SttModelManager manager;

  const _SttModelBanner({required this.manager});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brightness = theme.brightness;
    final status = manager.status;

    if (status == SttModelStatus.downloading) {
      final percent = (manager.progress * 100).round();
      final indigo = AppPalette.indigoFor(brightness);
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        color: indigo.withValues(alpha: 0.08),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(Icons.download_rounded, size: 16, color: indigo),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Đang tải model nhận giọng nói ($percent%) • Đang dùng nhận dạng hệ thống',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: indigo,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: manager.progress > 0 ? manager.progress : null,
              minHeight: 3,
            ),
          ],
        ),
      );
    }

    if (status == SttModelStatus.error) {
      final amber = AppPalette.amberFor(brightness);
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        color: amber.withValues(alpha: 0.12),
        child: Row(
          children: [
            Icon(Icons.warning_amber_rounded, size: 18, color: amber),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                manager.errorMessage ??
                    'Không thể tải model nhận giọng nói. Đang dùng nhận dạng hệ thống.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: amber,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton(
              onPressed: () => manager.ensureDownloaded(),
              child: const Text('Tải lại'),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }
}
