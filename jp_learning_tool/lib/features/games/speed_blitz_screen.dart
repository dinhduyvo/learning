import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/settings/display_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/japanese_audio_button.dart';
import '../../core/widgets/study_completion_card.dart';
import '../../core/widgets/study_sheet_header.dart';
import '../../repositories/game_repository.dart';

/// 60-second timed 4-choice blitz quiz with combo multiplier (`1x`..`3x`).
class SpeedBlitzScreen extends StatefulWidget {
  final String userId;
  final String language;
  final String level;
  final String? lessonId;
  final GameItemType? itemType;
  final bool isDailyQuest;
  final String? title;
  final GameRepository gameRepository;

  const SpeedBlitzScreen({
    super.key,
    required this.userId,
    required this.language,
    required this.level,
    this.lessonId,
    this.itemType,
    this.isDailyQuest = false,
    this.title,
    required this.gameRepository,
  });

  @override
  State<SpeedBlitzScreen> createState() => _SpeedBlitzScreenState();
}

class _SpeedBlitzScreenState extends State<SpeedBlitzScreen> {
  static const int _roundDurationSeconds = 60;

  bool _loading = true;
  bool _finishing = false;
  bool _completed = false;
  bool _didCompleteAnyRound = false;
  List<SpeedBlitzQuestion> _questions = const [];
  int _currentIndex = 0;
  int _remainingSeconds = _roundDurationSeconds;
  int _combo = 0;
  int _maxCombo = 0;
  int _correctCount = 0;
  int _scoreXp = 0;
  int? _selectedOptionIndex;
  int? _newStreak;
  BestTimeResult? _bestTimeResult;

  Timer? _countdownTimer;
  Timer? _advanceTimer;

  @override
  void initState() {
    super.initState();
    _startRound();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _advanceTimer?.cancel();
    super.dispose();
  }

  int get _multiplier {
    if (_combo >= 4) return 3;
    if (_combo >= 2) return 2;
    return 1;
  }

  Future<void> _startRound() async {
    _countdownTimer?.cancel();
    _advanceTimer?.cancel();
    setState(() {
      _loading = true;
      _completed = false;
      _currentIndex = 0;
      _remainingSeconds = _roundDurationSeconds;
      _combo = 0;
      _maxCombo = 0;
      _correctCount = 0;
      _scoreXp = 0;
      _selectedOptionIndex = null;
      _newStreak = null;
      _bestTimeResult = null;
    });

    final questions = await widget.gameRepository.buildSpeedBlitzQuestions(
      userId: widget.userId,
      language: widget.language,
      level: widget.level,
      lessonId: widget.lessonId,
      itemType: widget.itemType,
      count: 12,
      prioritizeDueSrs: true,
    );

    if (!mounted) return;
    setState(() {
      _questions = questions;
      _loading = false;
    });

    if (questions.isNotEmpty) {
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || _completed) return;
        if (_remainingSeconds <= 1) {
          setState(() => _remainingSeconds = 0);
          unawaited(_finishRound(finishedDeck: false));
        } else {
          setState(() => _remainingSeconds--);
        }
      });
    }
  }

  void _onSelectOption(int index) {
    if (_completed || _selectedOptionIndex != null || _questions.isEmpty) {
      return;
    }
    final question = _questions[_currentIndex];
    final isCorrect = index == question.correctIndex;

    setState(() {
      _selectedOptionIndex = index;
      if (isCorrect) {
        _correctCount++;
        _combo++;
        _maxCombo = max(_maxCombo, _combo);
        _scoreXp += 5 * _multiplier;
      } else {
        _combo = 0;
      }
    });

    _advanceTimer?.cancel();
    _advanceTimer = Timer(const Duration(milliseconds: 350), () {
      if (!mounted || _completed) return;
      if (_currentIndex + 1 >= _questions.length) {
        unawaited(_finishRound(finishedDeck: true));
      } else {
        setState(() {
          _currentIndex++;
          _selectedOptionIndex = null;
        });
      }
    });
  }

  Future<void> _finishRound({bool finishedDeck = false}) async {
    if (_completed || _finishing) return;
    _finishing = true;
    _countdownTimer?.cancel();
    _advanceTimer?.cancel();

    final finalXp = max(10, _scoreXp);
    final updated = await widget.gameRepository.recordGameResult(
      userId: widget.userId,
      earnedXp: finalXp,
      isDailyQuest: widget.isDailyQuest,
    );
    BestTimeResult? bestResult;
    if (finishedDeck) {
      final elapsedSeconds = max(0, _roundDurationSeconds - _remainingSeconds);
      bestResult = await widget.gameRepository.recordBestTimeSeconds(
        userId: widget.userId,
        gameType: 'speed_blitz',
        level: widget.level,
        lessonId: widget.lessonId,
        itemType: widget.itemType,
        elapsedSeconds: elapsedSeconds,
      );
    }

    if (!mounted) return;
    setState(() {
      _finishing = false;
      _completed = true;
      _didCompleteAnyRound = true;
      _scoreXp = finalXp;
      _newStreak = updated.currentStreak;
      _bestTimeResult = bestResult;
    });
  }

  Future<bool> _handleExitRequest() async {
    if (_completed || _finishing || _questions.isEmpty) {
      return true;
    }
    return showStudyExitDialog(
      context,
      title: 'Thoát Speed Blitz?',
      message: 'Tiến độ ván hiện tại sẽ không được lưu XP.',
    );
  }

  Future<void> _onClosePressed() async {
    final shouldExit = await _handleExitRequest();
    if (shouldExit && mounted) {
      Navigator.of(context).pop(_didCompleteAnyRound);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final brightness = theme.brightness;
    final matcha = AppPalette.matchaFor(brightness);
    final sakura = AppPalette.sakuraFor(brightness);
    final amber = AppPalette.amberFor(brightness);

    final headerTitle = widget.title ??
        (widget.isDailyQuest ? 'Daily Quest • Speed Blitz' : 'Speed Blitz');
    final headerSubtitle = _questions.isEmpty
        ? widget.level
        : 'Câu ${_currentIndex + 1}/${_questions.length} • ${_remainingSeconds}s • ${_multiplier}x';

    return PopScope(
      canPop: _completed || _questions.isEmpty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        final shouldExit = await _handleExitRequest();
        if (shouldExit && mounted) {
          navigator.pop(_didCompleteAnyRound);
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              StudySheetHeader(
                title: headerTitle,
                subtitle: headerSubtitle,
                showDisplayToggles: true,
                isFullScreen: true,
                onClose: _onClosePressed,
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _questions.isEmpty
                        ? _EmptyBlitzState(
                            level: widget.level,
                            onBack: () => Navigator.of(context).pop(false),
                          )
                        : _completed
                            ? Center(
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.all(20),
                                  child: StudyCompletionCard(
                                    title: _bestTimeResult?.isNewRecord == true
                                        ? 'Kỷ lục mới! 🎉'
                                        : 'Hoàn thành Speed Blitz!',
                                    subtitle: [
                                      if (widget.isDailyQuest)
                                        '+$_scoreXp XP • Chuỗi $_newStreak ngày • $_correctCount/${_questions.length} câu đúng'
                                      else
                                        '+$_scoreXp XP • $_correctCount/${_questions.length} câu đúng • Combo tối đa ${_maxCombo}x',
                                      if (_bestTimeResult != null)
                                        _bestTimeResult!.toFeedbackLine(),
                                    ].join('\n'),
                                    restartLabel: 'Chơi lại',
                                    doneLabel: 'Xong',
                                    accentColor: amber,
                                    onRestart: _startRound,
                                    onDone: () =>
                                        Navigator.of(context).pop(true),
                                  ),
                                ),
                              )
                            : _buildQuizBody(
                                context,
                                theme: theme,
                                colors: colors,
                                matcha: matcha,
                                sakura: sakura,
                                amber: amber,
                              ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuizBody(
    BuildContext context, {
    required ThemeData theme,
    required ColorScheme colors,
    required Color matcha,
    required Color sakura,
    required Color amber,
  }) {
    final question = _questions[_currentIndex];
    final target = question.target;
    final ttsLang = widget.language == 'en' ? 'en-US' : 'ja-JP';
    final showReading = DisplaySettingsScope.of(context).showReading;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: _remainingSeconds / _roundDurationSeconds,
              minHeight: 8,
              color: _remainingSeconds <= 10 ? sakura : colors.primary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Còn ${_remainingSeconds}s',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: _remainingSeconds <= 10 ? sakura : colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Combo ${_combo}x (${_multiplier}x XP) • $_scoreXp XP',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: amber,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colors.outline),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        target.prompt,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    JapaneseAudioButton(
                      text: target.prompt,
                      languageCode: ttsLang,
                      tooltip: widget.language == 'en'
                          ? 'Phát âm tiếng Anh'
                          : 'Phát âm tiếng Nhật',
                    ),
                  ],
                ),
                if (showReading && target.reading.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    target.reading,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < question.options.length; i++) ...[
            _OptionButton(
              label: question.options[i],
              state: _selectedOptionIndex == null
                  ? _OptionState.idle
                  : i == question.correctIndex
                      ? _OptionState.correct
                      : i == _selectedOptionIndex
                          ? _OptionState.wrong
                          : _OptionState.idle,
              matchColor: matcha,
              errorColor: sakura,
              onTap: () => _onSelectOption(i),
            ),
            if (i < question.options.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

enum _OptionState { idle, correct, wrong }

class _OptionButton extends StatelessWidget {
  final String label;
  final _OptionState state;
  final Color matchColor;
  final Color errorColor;
  final VoidCallback onTap;

  const _OptionButton({
    required this.label,
    required this.state,
    required this.matchColor,
    required this.errorColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    Color bg = colors.surface;
    Color border = colors.outline;
    Color fg = colors.onSurface;

    if (state == _OptionState.correct) {
      bg = matchColor.withValues(alpha: 0.14);
      border = matchColor;
      fg = matchColor;
    } else if (state == _OptionState.wrong) {
      bg = errorColor.withValues(alpha: 0.14);
      border = errorColor;
      fg = errorColor;
    }

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: border,
          width: state == _OptionState.idle ? 1 : 2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: state == _OptionState.idle ? onTap : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyBlitzState extends StatelessWidget {
  final String level;
  final VoidCallback onBack;

  const _EmptyBlitzState({required this.level, required this.onBack});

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
              Icons.flash_off_rounded,
              size: 48,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: 12),
            Text(
              'Chưa có nội dung ôn tập ($level)',
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onBack,
              child: const Text('Quay lại'),
            ),
          ],
        ),
      ),
    );
  }
}
