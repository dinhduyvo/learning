import 'package:material_ui/material_ui.dart';

import '../../core/db/app_database.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/curriculum_repository.dart';

/// Full-screen onboarding flow shown to newly registered users so they can
/// choose their starting Japanese (JLPT) or English (CEFR) course.
class CourseOnboardingScreen extends StatefulWidget {
  final User user;
  final AuthRepository authRepository;
  final CurriculumRepository curriculumRepository;
  final void Function(User updatedUser) onCompleted;
  final ThemeMode? themeMode;
  final VoidCallback? onToggleTheme;

  const CourseOnboardingScreen({
    super.key,
    required this.user,
    required this.authRepository,
    required this.curriculumRepository,
    required this.onCompleted,
    this.themeMode,
    this.onToggleTheme,
  });

  @override
  State<CourseOnboardingScreen> createState() => _CourseOnboardingScreenState();
}

class _CourseOnboardingScreenState extends State<CourseOnboardingScreen> {
  static const _jlptOrder = {'N5': 1, 'N4': 2, 'N3': 3, 'N2': 4, 'N1': 5};
  static const _cefrOrder = {'A1': 1, 'A2': 2, 'B1': 3, 'B2': 4, 'C1': 5};

  bool _isLoading = true;
  bool _isSaving = false;
  String? _loadError;
  String? _saveError;
  String? _selectedLevel;
  List<Lesson> _allLessons = const [];

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final lessons = await widget.curriculumRepository.getAllLessons();
      if (!mounted) return;
      setState(() {
        _allLessons = lessons;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Không thể tải danh sách khóa học: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _confirmSelection() async {
    final level = _selectedLevel;
    if (level == null || _isSaving) return;

    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    try {
      final updatedUser = await widget.authRepository.completeCourseOnboarding(
        widget.user.id,
        level,
      );
      if (!mounted) return;
      widget.onCompleted(updatedUser);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = 'Không thể lưu khóa học đã chọn: $e';
      });
    }
  }

  List<_CourseEntry> _buildEntries() {
    final jaGrouped = <String, List<Lesson>>{};
    final enGrouped = <String, List<Lesson>>{};
    for (final lesson in _allLessons) {
      if (lesson.language == 'en') {
        enGrouped.putIfAbsent(lesson.level, () => []).add(lesson);
      } else {
        jaGrouped.putIfAbsent(lesson.level, () => []).add(lesson);
      }
    }

    int compareLevels(Map<String, int> order, String a, String b) {
      final oa = order[a] ?? 99;
      final ob = order[b] ?? 99;
      if (oa != ob) return oa.compareTo(ob);
      return a.compareTo(b);
    }

    final jaLevels = jaGrouped.keys.toList()
      ..sort((a, b) => compareLevels(_jlptOrder, a, b));
    final enLevels = enGrouped.keys.toList()
      ..sort((a, b) => compareLevels(_cefrOrder, a, b));

    return [
      if (jaLevels.isNotEmpty) const _CourseEntry.header('Tiếng Nhật'),
      for (final level in jaLevels)
        _CourseEntry.course(
          level: level,
          lessons: jaGrouped[level]!,
          isEnglish: false,
        ),
      if (enLevels.isNotEmpty) const _CourseEntry.header('Tiếng Anh'),
      for (final level in enLevels)
        _CourseEntry.course(
          level: level,
          lessons: enGrouped[level]!,
          isEnglish: true,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final entries = _buildEntries();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chọn khóa học'),
        actions: [
          if (widget.onToggleTheme != null)
            IconButton(
              tooltip: 'Đổi giao diện',
              onPressed: widget.onToggleTheme,
              icon: Icon(
                theme.brightness == Brightness.dark
                    ? Icons.light_mode_outlined
                    : Icons.dark_mode_outlined,
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Chào mừng ${widget.user.displayName}!',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Hãy chọn ngôn ngữ và trình độ bạn muốn bắt đầu. Bạn có thể chuyển khóa học bất cứ lúc nào.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Expanded(child: _buildBody(theme, colors, entries)),
                  if (_saveError != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _saveError!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: (_selectedLevel == null || _isSaving || _isLoading)
                        ? null
                        : _confirmSelection,
                    child: _isSaving
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colors.onPrimary,
                            ),
                          )
                        : const Text('Bắt đầu học'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    ThemeData theme,
    ColorScheme colors,
    List<_CourseEntry> entries,
  ) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 42, color: colors.error),
            const SizedBox(height: 12),
            Text(
              _loadError!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _loadCourses,
              icon: const Icon(Icons.refresh),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      );
    }
    if (entries.isEmpty) {
      return Center(
        child: Text(
          'Hiện chưa có khóa học nào.',
          style: theme.textTheme.bodyMedium,
        ),
      );
    }

    return ListView.separated(
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final entry = entries[index];
        if (entry.header != null) {
          return Padding(
            padding: EdgeInsets.only(top: index == 0 ? 0 : 8, bottom: 2),
            child: Text(
              entry.header!,
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          );
        }

        final level = entry.level!;
        final lessons = entry.lessons!;
        final minNum = lessons.first.lessonNumber;
        final maxNum = lessons.last.lessonNumber;
        final isSelected = level == _selectedLevel;

        return Material(
          color: isSelected
              ? colors.primary.withValues(alpha: 0.08)
              : colors.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: isSelected ? colors.primary : colors.outline,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _isSaving
                ? null
                : () => setState(() => _selectedLevel = level),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colors.primary
                          : colors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      level,
                      style: TextStyle(
                        color: isSelected ? colors.onPrimary : colors.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.isEnglish ? 'CEFR $level' : 'JLPT $level',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Bài $minNum–$maxNum • ${lessons.length} bài học',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    isSelected
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: isSelected ? colors.primary : colors.outline,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CourseEntry {
  final String? header;
  final String? level;
  final List<Lesson>? lessons;
  final bool isEnglish;

  const _CourseEntry.header(this.header)
      : level = null,
        lessons = null,
        isEnglish = false;

  const _CourseEntry.course({
    required String this.level,
    required List<Lesson> this.lessons,
    required this.isEnglish,
  }) : header = null;
}
