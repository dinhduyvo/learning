import 'package:material_ui/material_ui.dart';

import '../../core/db/app_database.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/curriculum_repository.dart';
import '../../repositories/study_repository.dart';
import 'lesson_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  final User user;
  final AuthRepository authRepository;
  final CurriculumRepository curriculumRepository;
  final StudyRepository studyRepository;
  final VoidCallback onLoggedOut;

  const HomeScreen({
    super.key,
    required this.user,
    required this.authRepository,
    required this.curriculumRepository,
    required this.studyRepository,
    required this.onLoggedOut,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedLevel = 'N5';
  List<Lesson> _lessons = const [];
  Map<String, LessonProgressData> _progress = const {};
  int _dueSrsCount = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _selectedLevel = widget.user.targetLevel;
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final lessons =
        await widget.curriculumRepository.getLessonsByLevel(_selectedLevel);
    final progress =
        await widget.studyRepository.getProgressMap(widget.user.id);
    final dueCount =
        await widget.studyRepository.getDueSrsCount(widget.user.id);

    if (!mounted) return;
    setState(() {
      _lessons = lessons;
      _progress = progress;
      _dueSrsCount = dueCount;
      _loading = false;
    });
  }

  Future<void> _logout() async {
    await widget.authRepository.logout();
    widget.onLoggedOut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Xin chào, ${widget.user.displayName}'),
        actions: [
          if (_dueSrsCount > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Chip(label: Text('Ôn tập: $_dueSrsCount')),
            ),
          IconButton(
            tooltip: 'Đăng xuất',
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'N5', label: Text('JLPT N5 (Bài 1–25)')),
                ButtonSegment(value: 'N4', label: Text('JLPT N4 (Bài 26–50)')),
              ],
              selected: {_selectedLevel},
              onSelectionChanged: (value) {
                setState(() => _selectedLevel = value.first);
                _loadData();
              },
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _lessons.isEmpty
                    ? const Center(child: Text('Chưa có bài học nào cho cấp độ này.'))
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _lessons.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final lesson = _lessons[index];
                          final progress = _progress[lesson.id];
                          final status = progress?.status ?? 'not_started';

                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                child: Text('${lesson.lessonNumber}'),
                              ),
                              title: Text(lesson.title),
                              subtitle: Text(
                                lesson.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: _StatusBadge(status: status),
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
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case 'completed':
        return const Icon(Icons.check_circle, color: Colors.green);
      case 'in_progress':
        return const Icon(Icons.timelapse, color: Colors.orange);
      default:
        return const Icon(Icons.radio_button_unchecked, color: Colors.grey);
    }
  }
}
