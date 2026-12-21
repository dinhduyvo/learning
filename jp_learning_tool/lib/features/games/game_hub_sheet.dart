import 'package:material_ui/material_ui.dart';

import '../../core/db/app_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/study_sheet_header.dart';
import '../../repositories/game_repository.dart';
import 'match_pairs_screen.dart';
import 'speed_blitz_screen.dart';

/// Bottom sheet hub for Daily Quest, Match Pairs, and Speed Blitz.
class GameHubSheet extends StatefulWidget {
  final String userId;
  final String language;
  final String level;
  final String? lessonId;
  final GameItemType? initialItemType;
  final GameRepository gameRepository;

  const GameHubSheet({
    super.key,
    required this.userId,
    required this.language,
    required this.level,
    this.lessonId,
    this.initialItemType,
    required this.gameRepository,
  });

  @override
  State<GameHubSheet> createState() => _GameHubSheetState();
}

class _GameHubSheetState extends State<GameHubSheet> {
  UserGameStat? _stats;
  bool _loading = true;
  bool _didPlay = false;
  late GameItemType? _selectedType;

  bool get _isEnglish => widget.language == 'en';

  @override
  void initState() {
    super.initState();
    _selectedType = _isEnglish ? GameItemType.vocab : widget.initialItemType;
    _loadStats();
  }

  Future<void> _loadStats() async {
    final stats = await widget.gameRepository.getStats(widget.userId);
    if (!mounted) return;
    setState(() {
      _stats = stats;
      _loading = false;
    });
  }

  Future<void> _launchMatchPairs({required bool isDailyQuest}) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => MatchPairsScreen(
          userId: widget.userId,
          language: widget.language,
          level: widget.level,
          lessonId: isDailyQuest ? null : widget.lessonId,
          itemType: _isEnglish ? GameItemType.vocab : _selectedType,
          isDailyQuest: isDailyQuest,
          gameRepository: widget.gameRepository,
        ),
      ),
    );
    if (result == true && mounted) {
      _didPlay = true;
      await _loadStats();
    }
  }

  Future<void> _launchSpeedBlitz({required bool isDailyQuest}) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => SpeedBlitzScreen(
          userId: widget.userId,
          language: widget.language,
          level: widget.level,
          lessonId: isDailyQuest ? null : widget.lessonId,
          itemType: _isEnglish ? GameItemType.vocab : _selectedType,
          isDailyQuest: isDailyQuest,
          gameRepository: widget.gameRepository,
        ),
      ),
    );
    if (result == true && mounted) {
      _didPlay = true;
      await _loadStats();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final brightness = theme.brightness;
    final matcha = AppPalette.matchaFor(brightness);
    final amber = AppPalette.amberFor(brightness);
    final indigo = AppPalette.indigoFor(brightness);

    final dailyDone = widget.gameRepository.isDailyQuestCompletedToday(_stats);
    final streak = _stats?.currentStreak ?? 0;
    final xp = _stats?.xp ?? 0;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {},
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StudySheetHeader(
              title: 'Game ôn tập',
              subtitle: widget.lessonId != null
                  ? '${widget.level} • Bài học hiện tại'
                  : 'Khóa ${widget.level} • Chuỗi $streak ngày • $xp XP',
              showDisplayToggles: false,
              onClose: () => Navigator.of(context).pop(_didPlay),
            ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              )
            else
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Daily Quest card
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: (dailyDone ? matcha : amber)
                              .withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: (dailyDone ? matcha : amber)
                                .withValues(alpha: 0.35),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  dailyDone
                                      ? Icons.verified_rounded
                                      : Icons.local_fire_department_rounded,
                                  color: dailyDone ? matcha : amber,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    dailyDone
                                        ? 'Daily Quest hôm nay đã hoàn thành!'
                                        : 'Daily Quest hôm nay',
                                    style:
                                        theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                Text(
                                  '$streak ngày • $xp XP',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: dailyDone ? matcha : amber,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              dailyDone
                                  ? 'Bạn vẫn có thể chơi thêm để tích lũy XP.'
                                  : 'Hoàn thành 1 ván ưu tiên thẻ SRS đến hạn để giữ chuỗi ngày.',
                              style: theme.textTheme.bodySmall,
                            ),
                            if (!dailyDone) ...[
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton.icon(
                                  onPressed: () =>
                                      _launchSpeedBlitz(isDailyQuest: true),
                                  icon: const Icon(Icons.play_arrow_rounded),
                                  label: const Text('Làm Daily Quest ngay'),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      // Category filter (hidden for English courses per REQ-03)
                      if (!_isEnglish) ...[
                        const SizedBox(height: 14),
                        SegmentedButton<GameItemType?>(
                          segments: const [
                            ButtonSegment<GameItemType?>(
                              value: null,
                              label: Text('Tất cả'),
                            ),
                            ButtonSegment<GameItemType?>(
                              value: GameItemType.vocab,
                              label: Text('Từ vựng'),
                            ),
                            ButtonSegment<GameItemType?>(
                              value: GameItemType.kanji,
                              label: Text('Kanji'),
                            ),
                          ],
                          selected: {_selectedType},
                          onSelectionChanged: (selection) {
                            setState(() => _selectedType = selection.first);
                          },
                        ),
                      ],
                      const SizedBox(height: 14),
                      _GameModeCard(
                        icon: Icons.grid_view_rounded,
                        title: 'Ghép cặp (Match Pairs)',
                        subtitle: 'Ghép từ với nghĩa đúng • Combo tăng XP',
                        accent: indigo,
                        onTap: () => _launchMatchPairs(isDailyQuest: false),
                      ),
                      const SizedBox(height: 10),
                      _GameModeCard(
                        icon: Icons.flash_on_rounded,
                        title: 'Speed Blitz (60s)',
                        subtitle:
                            'Trả lời nhanh 4 lựa chọn • Nhân combo 1x–3x',
                        accent: colors.secondary,
                        onTap: () => _launchSpeedBlitz(isDailyQuest: false),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GameModeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  const _GameModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: colors.onSurface.withValues(alpha: 0.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
