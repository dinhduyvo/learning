import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/settings/display_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/study_completion_card.dart';
import '../../core/widgets/study_sheet_header.dart';
import '../../repositories/game_repository.dart';

/// 4x2 / 5x2 tile-matching mini-game for Vocab (`ja`/`en`) and Kanji (`ja`).
class MatchPairsScreen extends StatefulWidget {
  final String userId;
  final String language;
  final String level;
  final String? lessonId;
  final GameItemType? itemType;
  final bool isDailyQuest;
  final String? title;
  final GameRepository gameRepository;

  const MatchPairsScreen({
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
  State<MatchPairsScreen> createState() => _MatchPairsScreenState();
}

class _MatchPairsScreenState extends State<MatchPairsScreen> {
  bool _loading = true;
  bool _finishing = false;
  bool _completed = false;
  bool _didCompleteAnyRound = false;
  List<GameDeckItem> _pairs = const [];
  List<GameDeckItem> _leftItems = const [];
  List<GameDeckItem> _rightItems = const [];

  String? _selectedLeftId;
  String? _selectedRightId;
  final Set<String> _matchedIds = <String>{};
  String? _errorLeftId;
  String? _errorRightId;

  int _combo = 0;
  int _maxCombo = 0;
  int _mistakes = 0;
  int _elapsedSeconds = 0;
  int _earnedXp = 0;
  int? _newStreak;
  BestTimeResult? _bestTimeResult;

  Timer? _elapsedTimer;
  Timer? _mismatchTimer;

  @override
  void initState() {
    super.initState();
    _startRound();
  }

  @override
  void dispose() {
    _elapsedTimer?.cancel();
    _mismatchTimer?.cancel();
    super.dispose();
  }

  Future<void> _startRound() async {
    _elapsedTimer?.cancel();
    _mismatchTimer?.cancel();
    setState(() {
      _loading = true;
      _completed = false;
      _selectedLeftId = null;
      _selectedRightId = null;
      _matchedIds.clear();
      _errorLeftId = null;
      _errorRightId = null;
      _combo = 0;
      _maxCombo = 0;
      _mistakes = 0;
      _elapsedSeconds = 0;
      _earnedXp = 0;
      _newStreak = null;
      _bestTimeResult = null;
    });

    final deck = await widget.gameRepository.buildDeck(
      userId: widget.userId,
      language: widget.language,
      level: widget.level,
      lessonId: widget.lessonId,
      itemType: widget.itemType,
      limit: 5,
      prioritizeDueSrs: true,
    );

    if (!mounted) return;
    final left = List<GameDeckItem>.from(deck)..shuffle();
    final right = List<GameDeckItem>.from(deck)..shuffle();

    setState(() {
      _pairs = deck;
      _leftItems = left;
      _rightItems = right;
      _loading = false;
    });

    if (deck.length >= 2) {
      _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || _completed) return;
        setState(() => _elapsedSeconds++);
      });
    }
  }

  void _onTapLeft(String id) {
    if (_completed || _matchedIds.contains(id) || _errorLeftId != null) return;
    setState(() {
      _selectedLeftId = _selectedLeftId == id ? null : id;
    });
    _checkPair();
  }

  void _onTapRight(String id) {
    if (_completed || _matchedIds.contains(id) || _errorRightId != null) return;
    setState(() {
      _selectedRightId = _selectedRightId == id ? null : id;
    });
    _checkPair();
  }

  void _checkPair() {
    final leftId = _selectedLeftId;
    final rightId = _selectedRightId;
    if (leftId == null || rightId == null) return;

    if (leftId == rightId) {
      final nextCombo = _combo + 1;
      setState(() {
        _matchedIds.add(leftId);
        _selectedLeftId = null;
        _selectedRightId = null;
        _combo = nextCombo;
        _maxCombo = max(_maxCombo, nextCombo);
      });
      if (_matchedIds.length >= _pairs.length) {
        unawaited(_finishRound());
      }
    } else {
      setState(() {
        _mistakes++;
        _combo = 0;
        _errorLeftId = leftId;
        _errorRightId = rightId;
        _selectedLeftId = null;
        _selectedRightId = null;
      });
      _mismatchTimer?.cancel();
      _mismatchTimer = Timer(const Duration(milliseconds: 420), () {
        if (!mounted) return;
        setState(() {
          _errorLeftId = null;
          _errorRightId = null;
        });
      });
    }
  }

  Future<void> _finishRound() async {
    if (_completed || _finishing) return;
    _finishing = true;
    _elapsedTimer?.cancel();
    final timeBonus = max(0, 20 - (_elapsedSeconds ~/ 3));
    final xp = 20 + (_pairs.length * 5) + (_maxCombo * 3) + timeBonus;

    final updated = await widget.gameRepository.recordGameResult(
      userId: widget.userId,
      earnedXp: xp,
      isDailyQuest: widget.isDailyQuest,
    );
    final bestResult = await widget.gameRepository.recordBestTimeSeconds(
      userId: widget.userId,
      gameType: 'match_pairs',
      level: widget.level,
      lessonId: widget.lessonId,
      itemType: widget.itemType,
      elapsedSeconds: _elapsedSeconds,
    );

    if (!mounted) return;
    setState(() {
      _finishing = false;
      _completed = true;
      _didCompleteAnyRound = true;
      _earnedXp = xp;
      _newStreak = updated.currentStreak;
      _bestTimeResult = bestResult;
    });
  }

  Future<bool> _handleExitRequest() async {
    if (_completed || _finishing || _pairs.length < 2) {
      return true;
    }
    return showStudyExitDialog(
      context,
      title: 'Thoát trò chơi?',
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

    final showReading = DisplaySettingsScope.of(context).showReading;

    final headerTitle = widget.title ??
        (widget.isDailyQuest ? 'Daily Quest • Ghép cặp' : 'Ghép cặp');
    final headerSubtitle = _pairs.isEmpty
        ? widget.level
        : '${_matchedIds.length}/${_pairs.length} cặp • ${_elapsedSeconds}s • Combo ${_combo}x';

    return PopScope(
      canPop: _completed || _pairs.length < 2,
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
                    : _pairs.length < 2
                        ? _EmptyGameState(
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
                                        : 'Hoàn thành Ghép cặp!',
                                    subtitle: [
                                      if (widget.isDailyQuest)
                                        '+$_earnedXp XP • Chuỗi $_newStreak ngày • Tối đa ${_maxCombo}x combo'
                                      else
                                        '+$_earnedXp XP • ${_elapsedSeconds}s • Tối đa ${_maxCombo}x combo • $_mistakes lỗi',
                                      if (_bestTimeResult != null)
                                        _bestTimeResult!.toFeedbackLine(),
                                    ].join('\n'),
                                    restartLabel: 'Chơi lại',
                                    doneLabel: 'Xong',
                                    accentColor: matcha,
                                    onRestart: _startRound,
                                    onDone: () =>
                                        Navigator.of(context).pop(true),
                                  ),
                                ),
                              )
                            : Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        _StatPill(
                                          icon: Icons.timer_outlined,
                                          label: '${_elapsedSeconds}s',
                                          color: colors.primary,
                                        ),
                                        _StatPill(
                                          icon: Icons.bolt_rounded,
                                          label: 'Combo ${_combo}x',
                                          color: amber,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    Expanded(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Expanded(
                                            child: ListView.separated(
                                              itemCount: _leftItems.length,
                                              separatorBuilder: (_, _) =>
                                                  const SizedBox(height: 10),
                                              itemBuilder: (context, index) {
                                                final item = _leftItems[index];
                                                return _MatchTile(
                                                  text: item.prompt,
                                                  subtext: showReading &&
                                                          item.reading
                                                              .isNotEmpty
                                                      ? item.reading
                                                      : null,
                                                  isMatched: _matchedIds
                                                      .contains(item.id),
                                                  isSelected:
                                                      _selectedLeftId == item.id,
                                                  isError:
                                                      _errorLeftId == item.id,
                                                  matchColor: matcha,
                                                  errorColor: sakura,
                                                  onTap: () =>
                                                      _onTapLeft(item.id),
                                                );
                                              },
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: ListView.separated(
                                              itemCount: _rightItems.length,
                                              separatorBuilder: (_, _) =>
                                                  const SizedBox(height: 10),
                                              itemBuilder: (context, index) {
                                                final item = _rightItems[index];
                                                return _MatchTile(
                                                  text: item.meaning,
                                                  isMatched: _matchedIds
                                                      .contains(item.id),
                                                  isSelected:
                                                      _selectedRightId ==
                                                          item.id,
                                                  isError:
                                                      _errorRightId == item.id,
                                                  matchColor: matcha,
                                                  errorColor: sakura,
                                                  onTap: () =>
                                                      _onTapRight(item.id),
                                                );
                                              },
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MatchTile extends StatelessWidget {
  final String text;
  final String? subtext;
  final bool isMatched;
  final bool isSelected;
  final bool isError;
  final Color matchColor;
  final Color errorColor;
  final VoidCallback onTap;

  const _MatchTile({
    required this.text,
    this.subtext,
    required this.isMatched,
    required this.isSelected,
    required this.isError,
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

    if (isMatched) {
      bg = matchColor.withValues(alpha: 0.14);
      border = matchColor.withValues(alpha: 0.5);
      fg = matchColor;
    } else if (isError) {
      bg = errorColor.withValues(alpha: 0.14);
      border = errorColor;
      fg = errorColor;
    } else if (isSelected) {
      bg = colors.primary.withValues(alpha: 0.12);
      border = colors.primary;
    }

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: border, width: isSelected || isError ? 2 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isMatched ? null : onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 58),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  text,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (subtext != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtext!,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurface.withValues(alpha: 0.68),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _EmptyGameState extends StatelessWidget {
  final String level;
  final VoidCallback onBack;

  const _EmptyGameState({required this.level, required this.onBack});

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
              Icons.style_outlined,
              size: 48,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: 12),
            Text(
              'Chưa đủ dữ liệu để chơi ($level)',
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Cần ít nhất 2 mục từ vựng hoặc Kanji trong khóa học hiện tại.',
              style: theme.textTheme.bodySmall,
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
