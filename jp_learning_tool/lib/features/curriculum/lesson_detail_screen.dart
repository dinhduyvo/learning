import 'package:material_ui/material_ui.dart';

import '../../repositories/curriculum_repository.dart';
import '../../repositories/study_repository.dart';

class LessonDetailScreen extends StatefulWidget {
  final String userId;
  final String lessonId;
  final String initialStatus;
  final CurriculumRepository curriculumRepository;
  final StudyRepository studyRepository;

  const LessonDetailScreen({
    super.key,
    required this.userId,
    required this.lessonId,
    required this.initialStatus,
    required this.curriculumRepository,
    required this.studyRepository,
  });

  @override
  State<LessonDetailScreen> createState() => _LessonDetailScreenState();
}

class _LessonDetailScreenState extends State<LessonDetailScreen> {
  LessonDetailData? _detail;
  late String _status;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _status = widget.initialStatus;
    _load();
  }

  Future<void> _load() async {
    final detail =
        await widget.curriculumRepository.getLessonDetail(widget.lessonId);
    if (!mounted) return;
    setState(() {
      _detail = detail;
      _loading = false;
    });
  }

  Future<void> _updateStatus(String nextStatus) async {
    await widget.studyRepository.upsertLessonProgress(
      userId: widget.userId,
      lessonId: widget.lessonId,
      status: nextStatus,
    );
    if (!mounted) return;
    setState(() => _status = nextStatus);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final detail = _detail;
    if (detail == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Không tìm thấy bài học.')),
      );
    }

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(detail.lesson.title),
          bottom: TabBar(
            tabs: [
              Tab(text: 'Từ vựng (${detail.vocab.length})'),
              Tab(text: 'Ngữ pháp (${detail.grammar.length})'),
              Tab(text: 'Kanji (${detail.kanji.length})'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: detail.vocab.length,
              itemBuilder: (_, index) {
                final v = detail.vocab[index];
                return Card(
                  child: ListTile(
                    title: Text('${v.word} (${v.reading})'),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(v.meaning),
                        if (v.exampleJp.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text('${v.exampleJp} — ${v.exampleVi}'),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
            ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: detail.grammar.length,
              itemBuilder: (_, index) {
                final g = detail.grammar[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          g.pattern,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(g.explanation),
                        if (g.exampleJp.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text('${g.exampleJp}\n${g.exampleVi}'),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
            ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: detail.kanji.length,
              itemBuilder: (_, index) {
                final k = detail.kanji[index];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(child: Text(k.character)),
                    title: Text(k.meaning),
                    subtitle: Text(
                      'On: ${k.onyomi} | Kun: ${k.kunyomi} | ${k.strokes} nét',
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton.icon(
              onPressed: () => _updateStatus(
                _status == 'completed' ? 'in_progress' : 'completed',
              ),
              icon: Icon(
                _status == 'completed' ? Icons.check_circle : Icons.done_all,
              ),
              label: Text(
                _status == 'completed'
                    ? 'Đã hoàn thành (Chạm để học lại)'
                    : 'Đánh dấu hoàn thành bài',
              ),
            ),
          ),
        ),
      ),
    );
  }
}
