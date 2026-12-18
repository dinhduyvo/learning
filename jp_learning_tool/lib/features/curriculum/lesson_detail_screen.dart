import 'package:material_ui/material_ui.dart';

import '../../core/audio/japanese_tts_service.dart';
import '../../core/db/app_database.dart';
import '../../core/settings/display_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/japanese_audio_button.dart';
import '../../repositories/curriculum_repository.dart';
import '../../repositories/study_repository.dart';
import 'widgets/kaiwa_sheet.dart';
import 'widgets/kanji_flashcard_sheet.dart';
import 'widgets/kanji_writing_sheet.dart';
import 'widgets/vocab_flashcard_sheet.dart';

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
  bool _isPlayingKaiwa = false;
  int? _activeKaiwaIndex;
  int _kaiwaPlayToken = 0;

  @override
  void initState() {
    super.initState();
    _status = widget.initialStatus;
    _load();
  }

  @override
  void dispose() {
    _kaiwaPlayToken++;
    JapaneseTtsService.instance.stop();
    super.dispose();
  }

  Future<void> _load() async {
    final detail =
        await widget.curriculumRepository.getLessonDetail(widget.lessonId);
    if (!mounted) return;
    setState(() {
      _detail = detail;
      _loading = false;
    });
    if (detail != null && _status == 'not_started') {
      await _updateStatus('in_progress');
    }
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

  void _openFlashcards(LessonDetailData detail) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => VocabFlashcardSheet(
        userId: widget.userId,
        lessonTitle: detail.lesson.title,
        vocab: detail.vocab,
        studyRepository: widget.studyRepository,
      ),
    );
  }

  void _openKanjiWriting(LessonDetailData detail) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => KanjiWritingSheet(
        userId: widget.userId,
        title: detail.lesson.title,
        kanji: detail.kanji,
        studyRepository: widget.studyRepository,
      ),
    );
  }

  void _openKanjiFlashcards(LessonDetailData detail) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => KanjiFlashcardSheet(
        userId: widget.userId,
        lessonTitle: detail.lesson.title,
        kanji: detail.kanji,
        studyRepository: widget.studyRepository,
      ),
    );
  }

  void _openKaiwa(
    LessonDetailData detail, {
    KaiwaMode initialMode = KaiwaMode.study,
  }) {
    _stopKaiwaPlayback();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => KaiwaSheet(
        lessonTitle: detail.lesson.title,
        lines: detail.kaiwa,
        initialMode: initialMode,
      ),
    );
  }

  Future<void> _stopKaiwaPlayback() async {
    _kaiwaPlayToken++;
    await JapaneseTtsService.instance.stop();
    if (!mounted) return;
    setState(() {
      _isPlayingKaiwa = false;
      _activeKaiwaIndex = null;
    });
  }

  Future<void> _toggleKaiwaPlayAll(List<KaiwaLine> lines) async {
    if (_isPlayingKaiwa) {
      await _stopKaiwaPlayback();
      return;
    }
    if (lines.isEmpty) return;

    final token = ++_kaiwaPlayToken;
    setState(() {
      _isPlayingKaiwa = true;
      _activeKaiwaIndex = 0;
    });

    for (var i = 0; i < lines.length; i++) {
      if (!mounted || token != _kaiwaPlayToken) return;
      setState(() => _activeKaiwaIndex = i);
      final line = lines[i];
      try {
        await JapaneseTtsService.instance.speakWithGender(
          line.textJp,
          gender: line.speakerGender,
        );
      } catch (_) {
        // Ignore TTS errors and continue sequence.
      }
    }

    if (!mounted || token != _kaiwaPlayToken) return;
    setState(() {
      _isPlayingKaiwa = false;
      _activeKaiwaIndex = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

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

    final isCompleted = _status == 'completed';
    final completedColor = isDark ? AppPalette.matchaSoft : AppPalette.matcha;

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            detail.lesson.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: const [
            DisplayToggleButtons(),
            SizedBox(width: 8),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.center,
            dividerColor: colors.outline,
            tabs: [
              Tab(text: 'Từ vựng (${detail.vocab.length})'),
              Tab(text: 'Ngữ pháp (${detail.grammar.length})'),
              Tab(text: 'Kanji (${detail.kanji.length})'),
              Tab(text: 'Kaiwa (${detail.kaiwa.length})'),
            ],
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: TabBarView(
              children: [
                // TAB 1: VOCABULARY
                ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                  itemCount: detail.vocab.length + 1,
                  itemBuilder: (_, index) {
                    if (index == 0) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _LessonSummaryBanner(
                            detail: detail,
                            status: _status,
                          ),
                          if (detail.vocab.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            _FlashcardLaunchCard(
                              count: detail.vocab.length,
                              onTap: () => _openFlashcards(detail),
                            ),
                          ],
                          const SizedBox(height: 14),
                        ],
                      );
                    }
                    final v = detail.vocab[index - 1];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _VocabCard(item: v),
                    );
                  },
                ),

                // TAB 2: GRAMMAR
                detail.grammar.isEmpty
                    ? const _EmptyTabState(
                        icon: Icons.auto_stories_outlined,
                        message: 'Chưa có điểm ngữ pháp cho bài này.',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                        itemCount: detail.grammar.length,
                        itemBuilder: (_, index) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _GrammarCard(point: detail.grammar[index]),
                          );
                        },
                      ),

                // TAB 3: KANJI GRID
                detail.kanji.isEmpty
                    ? const _EmptyTabState(
                        icon: Icons.translate_rounded,
                        message: 'Bài này chưa có Kanji mới.',
                      )
                    : CustomScrollView(
                        slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                            sliver: SliverToBoxAdapter(
                              child: Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () =>
                                          _openKanjiFlashcards(detail),
                                      icon: const Icon(
                                        Icons.style_outlined,
                                        size: 18,
                                      ),
                                      label: const Text('Flash card'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: FilledButton.icon(
                                      onPressed: () =>
                                          _openKanjiWriting(detail),
                                      icon: const Icon(
                                        Icons.draw_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('Luyện viết'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                            sliver: SliverGrid(
                              gridDelegate:
                                  const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 260,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childAspectRatio: 0.84,
                              ),
                              delegate: SliverChildBuilderDelegate(
                                (_, index) => _KanjiGridCard(
                                  kanji: detail.kanji[index],
                                ),
                                childCount: detail.kanji.length,
                              ),
                            ),
                          ),
                        ],
                      ),

                // TAB 4: KAIWA DIALOGUE
                detail.kaiwa.isEmpty
                    ? const _EmptyTabState(
                        icon: Icons.forum_outlined,
                        message: 'Chưa có hội thoại Kaiwa cho bài này.',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                        itemCount: detail.kaiwa.length + 1,
                        itemBuilder: (_, index) {
                          if (index == 0) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () =>
                                          _toggleKaiwaPlayAll(detail.kaiwa),
                                      icon: Icon(
                                        _isPlayingKaiwa
                                            ? Icons.stop_rounded
                                            : Icons.volume_up_rounded,
                                        size: 18,
                                      ),
                                      label: Text(
                                        _isPlayingKaiwa
                                            ? 'Dừng đọc'
                                            : 'Nghe đọc',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: FilledButton.icon(
                                      onPressed: () => _openKaiwa(
                                        detail,
                                        initialMode: KaiwaMode.roleplay,
                                      ),
                                      icon: const Icon(
                                        Icons.record_voice_over_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('Luyện tập'),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                          final currentLine = detail.kaiwa[index - 1];
                          final firstSpeaker = detail.kaiwa.first.speakerName;
                          final isRight =
                              currentLine.speakerName != firstSpeaker;
                          final prevSpeaker = index > 1
                              ? detail.kaiwa[index - 2].speakerName
                              : null;
                          final showHeader = prevSpeaker != currentLine.speakerName;

                          return Padding(
                            padding: EdgeInsets.only(
                              top: index == 1 ? 0 : (showHeader ? 12 : 4),
                            ),
                            child: _KaiwaChatBubble(
                              line: currentLine,
                              isRight: isRight,
                              showSpeakerHeader: showHeader,
                              isActive: _activeKaiwaIndex == index - 1,
                            ),
                          );
                        },
                      ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border(top: BorderSide(color: colors.outline)),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 860),
                  child: Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: isCompleted
                              ? FilledButton.styleFrom(
                                  backgroundColor: completedColor,
                                  foregroundColor: Colors.white,
                                )
                              : null,
                          onPressed: () => _updateStatus(
                            isCompleted ? 'in_progress' : 'completed',
                          ),
                          icon: Icon(
                            isCompleted
                                ? Icons.check_circle_rounded
                                : Icons.done_all_rounded,
                          ),
                          label: Text(
                            isCompleted
                                ? 'Đã hoàn thành (Chạm để học lại)'
                                : 'Đánh dấu hoàn thành bài',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LessonSummaryBanner extends StatelessWidget {
  final LessonDetailData detail;
  final String status;

  const _LessonSummaryBanner({
    required this.detail,
    required this.status,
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

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'JLPT ${detail.lesson.level} • Bài ${detail.lesson.lessonNumber}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: colors.primary,
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
            if (detail.lesson.description.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                detail.lesson.description,
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FlashcardLaunchCard extends StatelessWidget {
  final int count;
  final VoidCallback onTap;

  const _FlashcardLaunchCard({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              colors.primary.withValues(alpha: 0.12),
              colors.secondary.withValues(alpha: 0.10),
            ],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.primary.withValues(alpha: 0.30)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.style_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Luyện Flashcard SRS ($count từ)',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: colors.onSurface,
                    ),
                  ),
                  Text(
                    'Lật thẻ ghi nhớ & lên lịch ôn tập thông minh',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Icon(Icons.play_arrow_rounded, color: colors.primary),
          ],
        ),
      ),
    );
  }
}

class _VocabCard extends StatelessWidget {
  final VocabItem item;

  const _VocabCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final settings = DisplaySettingsScope.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 6,
                    children: [
                      Text(
                        item.word,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (settings.showReading && item.reading.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: colors.primary.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            item.reading,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: colors.primary,
                            ),
                          ),
                        ),
                      JapaneseAudioButton(
                        text: item.word.isNotEmpty ? item.word : item.reading,
                      ),
                    ],
                  ),
                ),
                if (item.partOfSpeech.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: colors.outline.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      item.partOfSpeech,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            if (settings.showMeaningVi) ...[
              const SizedBox(height: 8),
              Text(
                item.meaning,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (item.exampleJp.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(10),
                  border: Border(
                    left: BorderSide(color: colors.primary, width: 3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            item.exampleJp,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        JapaneseAudioButton(
                          text: item.exampleJp,
                          size: 18,
                        ),
                      ],
                    ),
                    if (settings.showMeaningVi && item.exampleVi.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        item.exampleVi,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GrammarCard extends StatelessWidget {
  final GrammarPoint point;

  const _GrammarCard({required this.point});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final settings = DisplaySettingsScope.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                point.pattern,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (settings.showMeaningVi) ...[
              const SizedBox(height: 12),
              Text(
                point.explanation,
                style: theme.textTheme.bodyMedium,
              ),
            ],
            if (point.exampleJp.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                decoration: BoxDecoration(
                  color: colors.secondary.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(10),
                  border: Border(
                    left: BorderSide(color: colors.secondary, width: 3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            point.exampleJp,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        JapaneseAudioButton(
                          text: point.exampleJp,
                          size: 18,
                          color: colors.secondary,
                        ),
                      ],
                    ),
                    if (settings.showMeaningVi && point.exampleVi.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        point.exampleVi,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _KanjiGridCard extends StatelessWidget {
  final KanjiItem kanji;

  const _KanjiGridCard({required this.kanji});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final settings = DisplaySettingsScope.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: colors.outline.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${kanji.strokes} nét',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            // Genkouyoushi-inspired Kanji frame
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: colors.primary.withValues(alpha: 0.25),
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                kanji.character,
                style: TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w800,
                  color: colors.onSurface,
                  height: 1.0,
                ),
              ),
            ),
            if (settings.showMeaningVi) ...[
              const SizedBox(height: 10),
              Text(
                kanji.meaning,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const Spacer(),
            if (settings.showReading && kanji.onyomi.isNotEmpty)
              Text(
                'On: ${kanji.onyomi}',
                style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            if (settings.showReading && kanji.kunyomi.isNotEmpty)
              Text(
                'Kun: ${kanji.kunyomi}',
                style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
      ),
    );
  }
}

class _EmptyTabState extends StatelessWidget {
  final IconData icon;
  final String message;

  const _EmptyTabState({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 42, color: theme.textTheme.bodySmall?.color),
            const SizedBox(height: 12),
            Text(
              message,
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _KaiwaChatBubble extends StatelessWidget {
  final KaiwaLine line;
  final bool isRight;
  final bool showSpeakerHeader;
  final bool isActive;

  const _KaiwaChatBubble({
    required this.line,
    required this.isRight,
    required this.showSpeakerHeader,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final settings = DisplaySettingsScope.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isMale = line.speakerGender.toLowerCase() == 'male';
    final speakerColor = isMale
        ? (isDark ? AppPalette.indigoSoft : AppPalette.indigo)
        : (isDark ? AppPalette.sakuraSoft : AppPalette.sakura);

    final initial = line.speakerName.trim().isNotEmpty
        ? line.speakerName.trim().substring(0, 1).toUpperCase()
        : '?';

    final bubbleRadius = BorderRadius.only(
      topLeft: Radius.circular(!isRight && showSpeakerHeader ? 4 : 18),
      topRight: Radius.circular(isRight && showSpeakerHeader ? 4 : 18),
      bottomLeft: const Radius.circular(18),
      bottomRight: const Radius.circular(18),
    );

    final bubbleBg = isActive
        ? colors.primary.withValues(alpha: isDark ? 0.24 : 0.12)
        : (isRight
            ? speakerColor.withValues(alpha: isDark ? 0.18 : 0.09)
            : colors.surface);

    final bubbleBorder = isActive
        ? colors.primary
        : (isRight
            ? speakerColor.withValues(alpha: isDark ? 0.42 : 0.26)
            : colors.outline);

    final avatar = showSpeakerHeader
        ? CircleAvatar(
            radius: 15,
            backgroundColor: speakerColor.withValues(alpha: 0.16),
            foregroundColor: speakerColor,
            child: Text(
              initial,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          )
        : const SizedBox(width: 30);

    final bubble = Material(
      color: bubbleBg,
      shape: RoundedRectangleBorder(
        borderRadius: bubbleRadius,
        side: BorderSide(
          color: bubbleBorder,
          width: isActive ? 1.6 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => JapaneseTtsService.instance.speakWithGender(
          line.textJp,
          gender: line.speakerGender,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      line.textJp,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        height: 1.35,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      isActive
                          ? Icons.graphic_eq_rounded
                          : Icons.volume_up_rounded,
                      size: 17,
                      color: isActive ? colors.primary : speakerColor,
                    ),
                  ),
                ],
              ),
              if (settings.showReading && line.reading.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  line.reading,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.primary,
                    fontSize: 12.5,
                  ),
                ),
              ],
              if (settings.showMeaningVi) ...[
                const SizedBox(height: 5),
                Text(
                  line.meaningVi,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    return Row(
      mainAxisAlignment:
          isRight ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isRight) ...[
          avatar,
          const SizedBox(width: 8),
        ] else
          const SizedBox(width: 40),
        Flexible(
          child: Column(
            crossAxisAlignment:
                isRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (showSpeakerHeader) ...[
                Padding(
                  padding: const EdgeInsets.only(
                    left: 4,
                    right: 4,
                    bottom: 4,
                  ),
                  child: Text(
                    line.speakerName,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: speakerColor,
                    ),
                  ),
                ),
              ],
              bubble,
            ],
          ),
        ),
        if (isRight) ...[
          const SizedBox(width: 8),
          avatar,
        ] else
          const SizedBox(width: 40),
      ],
    );
  }
}
