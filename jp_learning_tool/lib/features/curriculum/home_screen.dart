import 'package:material_ui/material_ui.dart';

import '../../core/db/app_database.dart';
import '../../core/settings/display_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/curriculum_repository.dart';
import '../../repositories/study_repository.dart';
import 'lesson_detail_screen.dart';
import 'widgets/kanji_writing_sheet.dart';

class HomeScreen extends StatefulWidget {
  final User user;
  final AuthRepository authRepository;
  final CurriculumRepository curriculumRepository;
  final StudyRepository studyRepository;
  final VoidCallback onLoggedOut;
  final ThemeMode themeMode;
  final VoidCallback onToggleTheme;

  const HomeScreen({
    super.key,
    required this.user,
    required this.authRepository,
    required this.curriculumRepository,
    required this.studyRepository,
    required this.onLoggedOut,
    required this.themeMode,
    required this.onToggleTheme,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();

  String _selectedLevel = 'N5';
  String _statusFilter = 'all'; // all | not_started | in_progress | completed
  String _searchQuery = '';
  List<Lesson> _lessons = const [];
  Map<String, LessonProgressData> _progress = const {};
  int _dueSrsCount = 0;
  List<KanjiItem> _dueKanji = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _selectedLevel = widget.user.targetLevel;
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final lessons =
        await widget.curriculumRepository.getLessonsByLevel(_selectedLevel);
    final progress =
        await widget.studyRepository.getProgressMap(widget.user.id);
    final dueCount =
        await widget.studyRepository.getDueSrsCount(widget.user.id);
    final dueKanji =
        await widget.studyRepository.getDueKanjiItems(widget.user.id);

    if (!mounted) return;
    setState(() {
      _lessons = lessons;
      _progress = progress;
      _dueSrsCount = dueCount;
      _dueKanji = dueKanji;
      _loading = false;
    });
  }

  Future<void> _openDueKanjiReview() async {
    if (_dueKanji.isEmpty) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => KanjiWritingSheet(
        userId: widget.user.id,
        title: 'Ôn tập Kanji đến hạn',
        kanji: _dueKanji,
        studyRepository: widget.studyRepository,
      ),
    );
    if (!mounted) return;
    await _loadData();
  }

  Future<void> _logout() async {
    await widget.authRepository.logout();
    widget.onLoggedOut();
  }

  List<Lesson> get _filteredLessons {
    final q = _searchQuery.trim().toLowerCase();
    return _lessons.where((lesson) {
      final status = _progress[lesson.id]?.status ?? 'not_started';
      if (_statusFilter != 'all' && status != _statusFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      return lesson.title.toLowerCase().contains(q) ||
          lesson.description.toLowerCase().contains(q) ||
          '${lesson.lessonNumber}'.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final totalCount = _lessons.length;
    final completedCount = _lessons
        .where((l) => _progress[l.id]?.status == 'completed')
        .length;
    final inProgressCount = _lessons
        .where((l) => _progress[l.id]?.status == 'in_progress')
        .length;
    final completionRatio = totalCount == 0 ? 0.0 : completedCount / totalCount;
    final filtered = _filteredLessons;

    final initials = widget.user.displayName.trim().isNotEmpty
        ? widget.user.displayName.trim().substring(0, 1).toUpperCase()
        : 'U';

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: colors.primary.withValues(alpha: 0.14),
              foregroundColor: colors.primary,
              child: Text(
                initials,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'こんにちは, ${widget.user.displayName}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Mục tiêu: JLPT ${widget.user.targetLevel}',
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          const DisplayToggleButtons(),
          IconButton(
            tooltip: isDark ? 'Chế độ sáng' : 'Chế độ tối',
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
            onPressed: widget.onToggleTheme,
          ),
          IconButton(
            tooltip: 'Đăng xuất',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _logout,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: RefreshIndicator(
            onRefresh: _loadData,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                // Hero Progress Dashboard
                _ProgressHeroCard(
                  level: _selectedLevel,
                  completedCount: completedCount,
                  inProgressCount: inProgressCount,
                  totalCount: totalCount,
                  dueSrsCount: _dueSrsCount,
                  completionRatio: completionRatio,
                ),
                const SizedBox(height: 12),

                // Due Kanji Writing Review CTA
                _DueKanjiReviewCard(
                  dueCount: _dueKanji.length,
                  onTap: _dueKanji.isNotEmpty ? _openDueKanjiReview : null,
                ),
                const SizedBox(height: 16),

                // Level Switcher
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: 'N5',
                      label: Text('JLPT N5 (Bài 1–25)'),
                      icon: Icon(Icons.looks_one_outlined, size: 18),
                    ),
                    ButtonSegment(
                      value: 'N4',
                      label: Text('JLPT N4 (Bài 26–50)'),
                      icon: Icon(Icons.looks_two_outlined, size: 18),
                    ),
                  ],
                  selected: {_selectedLevel},
                  onSelectionChanged: (value) {
                    setState(() => _selectedLevel = value.first);
                    _loadData();
                  },
                ),
                const SizedBox(height: 14),

                // Search Bar
                TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: 'Tìm bài học theo tên hoặc số bài...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            tooltip: 'Xóa tìm kiếm',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 12),

                // Status Filter Icons (no horizontal scroll needed)
                Row(
                  children: [
                    Expanded(
                      child: _FilterChipItem(
                        icon: Icons.apps_rounded,
                        count: totalCount,
                        tooltip: 'Tất cả',
                        accentColor: colors.primary,
                        selected: _statusFilter == 'all',
                        onTap: () => setState(() => _statusFilter = 'all'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _FilterChipItem(
                        icon: Icons.timelapse_rounded,
                        count: inProgressCount,
                        tooltip: 'Đang học',
                        accentColor:
                            isDark ? AppPalette.amberSoft : AppPalette.amber,
                        selected: _statusFilter == 'in_progress',
                        onTap: () =>
                            setState(() => _statusFilter = 'in_progress'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _FilterChipItem(
                        icon: Icons.check_circle_rounded,
                        count: completedCount,
                        tooltip: 'Hoàn thành',
                        accentColor:
                            isDark ? AppPalette.matchaSoft : AppPalette.matcha,
                        selected: _statusFilter == 'completed',
                        onTap: () =>
                            setState(() => _statusFilter = 'completed'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _FilterChipItem(
                        icon: Icons.radio_button_unchecked_rounded,
                        count: totalCount - completedCount - inProgressCount,
                        tooltip: 'Chưa học',
                        accentColor:
                            theme.textTheme.bodySmall?.color ?? colors.outline,
                        selected: _statusFilter == 'not_started',
                        onTap: () =>
                            setState(() => _statusFilter = 'not_started'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Lesson List
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (filtered.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 40,
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.menu_book_outlined,
                            size: 42,
                            color: theme.textTheme.bodySmall?.color,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Không tìm thấy bài học phù hợp',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Thử đổi bộ lọc trạng thái hoặc từ khóa tìm kiếm.',
                            style: theme.textTheme.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...List.generate(filtered.length, (index) {
                    final lesson = filtered[index];
                    final status =
                        _progress[lesson.id]?.status ?? 'not_started';

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _LessonCard(
                        lesson: lesson,
                        status: status,
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => LessonDetailScreen(
                                userId: widget.user.id,
                                lessonId: lesson.id,
                                initialStatus: status,
                                curriculumRepository:
                                    widget.curriculumRepository,
                                studyRepository: widget.studyRepository,
                              ),
                            ),
                          );
                          _loadData();
                        },
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressHeroCard extends StatelessWidget {
  final String level;
  final int completedCount;
  final int inProgressCount;
  final int totalCount;
  final int dueSrsCount;
  final double completionRatio;

  const _ProgressHeroCard({
    required this.level,
    required this.completedCount,
    required this.inProgressCount,
    required this.totalCount,
    required this.dueSrsCount,
    required this.completionRatio,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final percent = (completionRatio * 100).round();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.primary,
            colors.primary.withValues(alpha: 0.84),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'LỘ TRÌNH $level',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const Spacer(),
              if (dueSrsCount > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppPalette.sakura,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.auto_awesome,
                        size: 13,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Cần ôn: $dueSrsCount thẻ',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$percent%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  height: 1.0,
                ),
              ),
              const SizedBox(width: 10),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '$completedCount / $totalCount bài hoàn thành',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: completionRatio),
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return LinearProgressIndicator(
                  value: value,
                  minHeight: 8,
                  backgroundColor: Colors.white.withValues(alpha: 0.22),
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              _HeroStat(
                icon: Icons.check_circle_outline,
                label: '$completedCount Hoàn thành',
              ),
              _HeroStat(
                icon: Icons.timelapse_rounded,
                label: '$inProgressCount Đang học',
              ),
              _HeroStat(
                icon: Icons.style_outlined,
                label: dueSrsCount > 0
                    ? '$dueSrsCount Thẻ đến hạn'
                    : 'SRS đã cập nhật',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DueKanjiReviewCard extends StatelessWidget {
  final int dueCount;
  final VoidCallback? onTap;

  const _DueKanjiReviewCard({
    required this.dueCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final hasDue = dueCount > 0;
    final doneColor = isDark ? AppPalette.matchaSoft : AppPalette.matcha;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (hasDue ? colors.secondary : doneColor)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  hasDue ? Icons.draw_rounded : Icons.check_circle_outline,
                  color: hasDue ? colors.secondary : doneColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasDue
                          ? 'Ôn viết Kanji ($dueCount chữ đến hạn)'
                          : 'Ôn viết Kanji',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      hasDue
                          ? 'Tập viết Kanji đến hạn theo lịch SRS'
                          : 'Đã ôn hết Kanji đến hạn',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (hasDue)
                Icon(Icons.play_arrow_rounded, color: colors.secondary)
              else
                Icon(Icons.done_rounded, color: doneColor),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeroStat({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: Colors.white.withValues(alpha: 0.85)),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.92),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  final IconData icon;
  final int count;
  final String tooltip;
  final Color accentColor;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipItem({
    required this.icon,
    required this.count,
    required this.tooltip,
    required this.accentColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final fg = selected ? accentColor : colors.onSurfaceVariant;
    final bg = selected
        ? accentColor.withValues(alpha: 0.14)
        : colors.surfaceContainerLow;
    final borderColor = selected ? accentColor : colors.outline;

    return Tooltip(
      message: '$tooltip ($count)',
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: fg),
                const SizedBox(width: 4),
                Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LessonCard extends StatelessWidget {
  final Lesson lesson;
  final String status;
  final VoidCallback onTap;

  const _LessonCard({
    required this.lesson,
    required this.status,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final Color statusColor;
    final String statusLabel;
    final IconData statusIcon;

    switch (status) {
      case 'completed':
        statusColor = isDark ? AppPalette.matchaSoft : AppPalette.matcha;
        statusLabel = 'Hoàn thành';
        statusIcon = Icons.check_circle_rounded;
      case 'in_progress':
        statusColor = isDark ? AppPalette.amberSoft : AppPalette.amber;
        statusLabel = 'Đang học';
        statusIcon = Icons.timelapse_rounded;
      default:
        statusColor = theme.textTheme.bodySmall?.color ?? colors.outline;
        statusLabel = 'Chưa học';
        statusIcon = Icons.radio_button_unchecked_rounded;
    }

    final badgeBg = status == 'not_started'
        ? colors.primary.withValues(alpha: 0.10)
        : statusColor.withValues(alpha: 0.14);
    final badgeFg = status == 'not_started' ? colors.primary : statusColor;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Stylized Lesson Number Badge
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Text(
                  lesson.lessonNumber.toString().padLeft(2, '0'),
                  style: TextStyle(
                    color: badgeFg,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // Title & Description
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lesson.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      lesson.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon, size: 13, color: statusColor),
                          const SizedBox(width: 4),
                          Text(
                            statusLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: theme.textTheme.bodySmall?.color,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
