import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../core/audio/japanese_tts_service.dart';
import '../../core/db/app_database.dart';
import '../../core/settings/display_settings.dart';
import '../../core/stt/stt_model_manager.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/furigana_text.dart';
import '../../core/widgets/japanese_audio_button.dart';
import '../../repositories/curriculum_repository.dart';
import '../../repositories/game_repository.dart';
import '../../repositories/study_repository.dart';
import '../../repositories/tutor_repository.dart';
import '../games/game_hub_sheet.dart';
import '../tutor/data/tutor_gateway.dart';
import '../tutor/tutor_screen.dart';
import 'widgets/grammar_detail_sheet.dart';
import 'widgets/kaiwa_sheet.dart';
import 'widgets/kanji_detail_sheet.dart';
import 'widgets/kanji_flashcard_sheet.dart';
import 'widgets/kanji_writing_sheet.dart';
import 'widgets/vocab_detail_sheet.dart';
import 'widgets/vocab_flashcard_sheet.dart';

const bool _defaultTutorEnabled = bool.fromEnvironment('TUTOR_ENABLED');

class LessonDetailScreen extends StatefulWidget {
  final String userId;
  final String lessonId;
  final String initialStatus;
  final CurriculumRepository curriculumRepository;
  final StudyRepository studyRepository;
  final GameRepository? gameRepository;
  final bool? tutorEnabled;
  final TutorRepository? tutorRepository;
  final TutorGateway? tutorGateway;
  final SttModelManager? sttModelManager;

  const LessonDetailScreen({
    super.key,
    required this.userId,
    required this.lessonId,
    required this.initialStatus,
    required this.curriculumRepository,
    required this.studyRepository,
    this.gameRepository,
    this.tutorEnabled,
    this.tutorRepository,
    this.tutorGateway,
    this.sttModelManager,
  });

  @override
  State<LessonDetailScreen> createState() => _LessonDetailScreenState();
}

enum _VocabFilter { all, unmastered, mastered }

class _LessonDetailScreenState extends State<LessonDetailScreen> {
  LessonDetailData? _detail;
  LessonSectionStatus? _sectionStatus;
  Map<String, String> _vocabReadings = const {};
  late String _status;
  _VocabFilter _vocabFilter = _VocabFilter.all;
  bool _loading = true;
  String? _loadError;
  bool _isPlayingKaiwa = false;
  int? _activeKaiwaIndex;
  int _kaiwaPlayToken = 0;
  final Set<String> _inFlightMasteryKeys = <String>{};
  final Set<String> _inFlightFavoriteKeys = <String>{};
  bool _isSavingKaiwaDone = false;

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
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final detail =
          await widget.curriculumRepository.getLessonDetail(widget.lessonId);
      final sectionStatus = await widget.studyRepository.getLessonSectionStatus(
        userId: widget.userId,
        lessonId: widget.lessonId,
      );
      final vocabReadings =
          await widget.curriculumRepository.getVocabReadingMap();
      if (!mounted) return;
      var effectiveStatus = sectionStatus.lessonStatus;
      if (detail != null &&
          sectionStatus.allSectionsDone &&
          effectiveStatus != 'completed') {
        final hasAnyContent = (sectionStatus.vocabTotalCount +
                sectionStatus.grammarTotalCount +
                sectionStatus.kaiwaTotalCount +
                (sectionStatus.language == 'en'
                    ? (sectionStatus.hasReading ? 1 : 0)
                    : sectionStatus.kanjiTotalCount)) >
            0;
        if (hasAnyContent) {
          await widget.studyRepository.upsertLessonProgress(
            userId: widget.userId,
            lessonId: widget.lessonId,
            status: 'completed',
          );
          effectiveStatus = 'completed';
        }
      }
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _sectionStatus = sectionStatus.copyWith(lessonStatus: effectiveStatus);
        _status = effectiveStatus;
        _vocabReadings = vocabReadings;
        _loading = false;
      });
      if (detail != null && effectiveStatus == 'not_started') {
        await _updateStatus('in_progress');
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'Không thể tải nội dung bài học. Vui lòng thử lại.';
      });
    }
  }

  Future<void> _updateStatus(String nextStatus) async {
    try {
      await widget.studyRepository.upsertLessonProgress(
        userId: widget.userId,
        lessonId: widget.lessonId,
        status: nextStatus,
      );
      if (!mounted) return;
      setState(() {
        _status = nextStatus;
        _sectionStatus = _sectionStatus?.copyWith(lessonStatus: nextStatus);
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text('Không thể cập nhật trạng thái bài học.'),
          ),
        );
      }
    }
  }

  Future<void> _toggleItemMastery(
    String itemType,
    String itemId,
    bool nextDone, {
    bool handleError = true,
  }) async {
    final key = '$itemType:$itemId';
    if (_inFlightMasteryKeys.contains(key)) return;
    _inFlightMasteryKeys.add(key);
    try {
      final updated = await widget.studyRepository.setItemMastery(
        userId: widget.userId,
        lessonId: widget.lessonId,
        itemType: itemType,
        itemId: itemId,
        isDone: nextDone,
      );
      if (!mounted) return;
      setState(() {
        _sectionStatus = updated;
        _status = updated.lessonStatus;
      });
    } catch (_) {
      if (!handleError) rethrow;
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text('Không thể cập nhật tiến độ. Vui lòng thử lại.'),
          ),
        );
      }
    } finally {
      _inFlightMasteryKeys.remove(key);
    }
  }

  Future<void> _toggleKaiwaDone(
    bool nextDone, {
    bool handleError = true,
  }) async {
    if (_isSavingKaiwaDone) return;
    _isSavingKaiwaDone = true;
    try {
      final updated = await widget.studyRepository.setKaiwaDone(
        userId: widget.userId,
        lessonId: widget.lessonId,
        isDone: nextDone,
      );
      if (!mounted) return;
      setState(() {
        _sectionStatus = updated;
        _status = updated.lessonStatus;
      });
    } catch (_) {
      if (!handleError) rethrow;
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text(
              'Không thể cập nhật trạng thái hội thoại. Vui lòng thử lại.',
            ),
          ),
        );
      }
    } finally {
      _isSavingKaiwaDone = false;
    }
  }

  Future<void> _submitReadingQuiz(int scorePercent) async {
    final updated = await widget.studyRepository.submitReadingQuiz(
      userId: widget.userId,
      lessonId: widget.lessonId,
      scorePercent: scorePercent,
    );
    if (!mounted) return;
    setState(() {
      _sectionStatus = updated;
      _status = updated.lessonStatus;
    });
  }

  Future<void> _toggleItemFavorite(
    String itemType,
    String itemId,
    bool isFavorite, {
    bool handleError = true,
  }) async {
    final key = '$itemType:$itemId';
    if (_inFlightFavoriteKeys.contains(key)) return;
    _inFlightFavoriteKeys.add(key);
    try {
      await widget.studyRepository.setItemFavorite(
        userId: widget.userId,
        itemType: itemType,
        itemId: itemId,
        isFavorite: isFavorite,
      );
      if (!mounted || _sectionStatus == null) return;
      setState(() {
        if (itemType == 'vocab') {
          final next = Set<String>.from(_sectionStatus!.favoriteVocabIds);
          if (isFavorite) {
            next.add(itemId);
          } else {
            next.remove(itemId);
          }
          _sectionStatus = _sectionStatus!.copyWith(favoriteVocabIds: next);
        } else if (itemType == 'kanji') {
          final next = Set<String>.from(_sectionStatus!.favoriteKanjiIds);
          if (isFavorite) {
            next.add(itemId);
          } else {
            next.remove(itemId);
          }
          _sectionStatus = _sectionStatus!.copyWith(favoriteKanjiIds: next);
        }
      });
    } catch (_) {
      if (!handleError) rethrow;
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text('Không thể cập nhật yêu thích. Vui lòng thử lại.'),
          ),
        );
      }
    } finally {
      _inFlightFavoriteKeys.remove(key);
    }
  }

  void _openVocabDetail(
    LessonDetailData detail,
    VocabItem item,
    bool isMastered,
  ) {
    final isEnglish = detail.lesson.language == 'en';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => VocabDetailSheet(
        lessonTitle: detail.lesson.title,
        item: item,
        readings: _vocabReadings,
        isEnglish: isEnglish,
        languageCode: isEnglish ? 'en-US' : 'ja-JP',
        isMastered: isMastered,
        onSetMastered: (isDone) =>
            _toggleItemMastery('vocab', item.id, isDone, handleError: false),
      ),
    );
  }

  void _openGrammarDetail(
    LessonDetailData detail,
    GrammarPoint point,
    bool isUnderstood,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => GrammarDetailSheet(
        lessonTitle: detail.lesson.title,
        point: point,
        lessonVocab: detail.vocab,
        lessonKaiwa: detail.kaiwa,
        readings: _vocabReadings,
        isUnderstood: isUnderstood,
        onSetUnderstood: (isDone) => _toggleItemMastery(
          'grammar',
          point.id,
          isDone,
          handleError: false,
        ),
        languageCode: detail.lesson.language == 'en' ? 'en-US' : 'ja-JP',
      ),
    );
  }

  void _openFlashcards(LessonDetailData detail) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VocabFlashcardSheet(
          userId: widget.userId,
          lessonTitle: detail.lesson.title,
          vocab: detail.vocab,
          studyRepository: widget.studyRepository,
          readings: _vocabReadings,
          masteredIds: _sectionStatus?.masteredVocabIds ?? const {},
          onToggleMastered: (id, isDone) =>
              _toggleItemMastery('vocab', id, isDone, handleError: false),
          favoriteIds: _sectionStatus?.favoriteVocabIds ?? const {},
          onToggleFavorite: (id, isFavorite) =>
              _toggleItemFavorite('vocab', id, isFavorite, handleError: false),
          languageCode: detail.lesson.language == 'en' ? 'en-US' : 'ja-JP',
        ),
      ),
    );
  }

  void _openKanjiDetail(
    LessonDetailData detail,
    KanjiItem kanji,
    bool isMastered,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => KanjiDetailSheet(
        lessonTitle: detail.lesson.title,
        kanji: kanji,
        lessonVocab: detail.vocab,
        lessonKaiwa: detail.kaiwa,
        loadExtraVocabExamples: (ch) =>
            widget.curriculumRepository.findVocabExamplesForKanji(ch),
        readings: _vocabReadings,
        isMastered: isMastered,
        onSetMastered: (isDone) =>
            _toggleItemMastery('kanji', kanji.id, isDone, handleError: false),
        onPracticeWriting: () {
          final idx = detail.kanji.indexWhere((k) => k.id == kanji.id);
          if (idx >= 0) {
            _openKanjiWriting(
              detail,
              initialIndex: idx,
              includeMasteredByDefault: isMastered,
            );
          } else {
            _openKanjiWriting(
              detail,
              kanji: [kanji],
              includeMasteredByDefault: isMastered,
            );
          }
        },
      ),
    );
  }

  void _openKanjiWriting(
    LessonDetailData detail, {
    List<KanjiItem>? kanji,
    int initialIndex = 0,
    bool includeMasteredByDefault = false,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KanjiWritingSheet(
          userId: widget.userId,
          title: detail.lesson.title,
          kanji: kanji ?? detail.kanji,
          studyRepository: widget.studyRepository,
          initialIndex: initialIndex,
          masteredIds: _sectionStatus?.masteredKanjiIds ?? const {},
          includeMasteredByDefault: includeMasteredByDefault,
          onToggleMastered: (id, isDone) =>
              _toggleItemMastery('kanji', id, isDone, handleError: false),
        ),
      ),
    );
  }

  void _openLessonGames(LessonDetailData detail, GameItemType itemType) {
    final gameRepo = widget.gameRepository;
    if (gameRepo == null) return;
    showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => GameHubSheet(
        userId: widget.userId,
        language: detail.lesson.language,
        level: detail.lesson.level,
        lessonId: detail.lesson.id,
        initialItemType: itemType,
        gameRepository: gameRepo,
      ),
    );
  }

  void _openKanjiFlashcards(LessonDetailData detail) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KanjiFlashcardSheet(
          userId: widget.userId,
          lessonTitle: detail.lesson.title,
          kanji: detail.kanji,
          studyRepository: widget.studyRepository,
          masteredIds: _sectionStatus?.masteredKanjiIds ?? const {},
          onToggleMastered: (id, isDone) =>
              _toggleItemMastery('kanji', id, isDone, handleError: false),
          favoriteIds: _sectionStatus?.favoriteKanjiIds ?? const {},
          onToggleFavorite: (id, isFavorite) =>
              _toggleItemFavorite('kanji', id, isFavorite, handleError: false),
        ),
      ),
    );
  }

  void _openKaiwa(
    LessonDetailData detail, {
    KaiwaMode initialMode = KaiwaMode.study,
  }) {
    _stopKaiwaPlayback();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KaiwaSheet(
          lessonTitle: detail.lesson.title,
          lines: detail.kaiwa,
          initialMode: initialMode,
          readings: _vocabReadings,
          isKaiwaDone: _sectionStatus?.kaiwaDone ?? false,
          onToggleKaiwaDone: (next) =>
              _toggleKaiwaDone(next, handleError: false),
          languageCode: detail.lesson.language == 'en' ? 'en-US' : 'ja-JP',
        ),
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

  Future<void> _toggleKaiwaPlayAll(
    List<KaiwaLine> lines, {
    String languageCode = 'ja-JP',
  }) async {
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
      bool ok = false;
      try {
        ok = await JapaneseTtsService.instance.speakWithGender(
          line.textJp,
          gender: line.speakerGender,
          languageCode: languageCode,
        );
      } catch (_) {
        ok = false;
      }
      if (!mounted || token != _kaiwaPlayToken) return;
      if (!ok) {
        setState(() {
          _isPlayingKaiwa = false;
          _activeKaiwaIndex = null;
        });
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text(
              'Không thể phát âm thanh. Vui lòng kiểm tra gói giọng đọc TTS trên thiết bị.',
            ),
          ),
        );
        return;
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

    if (_loadError != null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 44,
                  color: colors.error,
                ),
                const SizedBox(height: 12),
                Text(
                  _loadError!,
                  style: theme.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Thử lại'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final detail = _detail;
    if (detail == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Không tìm thấy bài học.')),
      );
    }

    final completedColor = isDark ? AppPalette.matchaSoft : AppPalette.matcha;
    final sectionStatus = _sectionStatus;
    final isEnglish = detail.lesson.language == 'en';
    final languageCode = isEnglish ? 'en-US' : 'ja-JP';
    final isVocabDone = sectionStatus?.isVocabDone ?? false;
    final isGrammarDone = sectionStatus?.isGrammarDone ?? false;
    final isKanjiDone = sectionStatus?.isKanjiDone ?? false;
    final isKaiwaDone = sectionStatus?.isKaiwaDone ?? false;
    final isReadingDone = sectionStatus?.isReadingDone ?? false;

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
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(70),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
              child: Container(
                height: 58,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppPalette.darkSurface
                      : AppPalette.lightSurfaceMuted,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: colors.outline),
                ),
                child: TabBar(
                  isScrollable: false,
                  padding: const EdgeInsets.all(3),
                  labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                  dividerHeight: 0,
                  indicatorSize: TabBarIndicatorSize.tab,
                  splashBorderRadius: BorderRadius.circular(10),
                  indicator: BoxDecoration(
                    color: isDark
                        ? AppPalette.darkSurfaceMuted
                        : AppPalette.lightSurface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDark
                          ? AppPalette.indigoSoft.withValues(alpha: 0.35)
                          : colors.outline,
                    ),
                    boxShadow: isDark
                        ? null
                        : [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                  ),
                  labelColor:
                      isDark ? AppPalette.darkText : AppPalette.indigo,
                  unselectedLabelColor: isDark
                      ? AppPalette.darkTextMuted
                      : AppPalette.lightTextMuted,
                  labelStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.1,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.1,
                  ),
                  tabs: [
                    _SectionTab(
                      label: 'Từ vựng',
                      count: detail.vocab.length,
                      isDone: isVocabDone,
                      doneColor: completedColor,
                    ),
                    _SectionTab(
                      label: 'Ngữ pháp',
                      count: detail.grammar.length,
                      isDone: isGrammarDone,
                      doneColor: completedColor,
                    ),
                    if (isEnglish)
                      _SectionTab(
                        label: 'Hội thoại',
                        count: detail.kaiwa.length,
                        isDone: isKaiwaDone,
                        doneColor: completedColor,
                      )
                    else
                      _SectionTab(
                        label: 'Kanji',
                        count: detail.kanji.length,
                        isDone: isKanjiDone,
                        doneColor: completedColor,
                      ),
                    if (isEnglish)
                      _SectionTab(
                        label: 'Đọc',
                        isDone: isReadingDone,
                        doneColor: completedColor,
                      )
                    else
                      _SectionTab(
                        label: 'Kaiwa',
                        count: detail.kaiwa.length,
                        isDone: isKaiwaDone,
                        doneColor: completedColor,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: TabBarView(
              children: [
                // TAB 1: VOCABULARY
                Builder(
                  builder: (_) {
                    final masteredVocabIds =
                        sectionStatus?.masteredVocabIds ?? const <String>{};
                    final unmasteredVocab = detail.vocab
                        .where((v) => !masteredVocabIds.contains(v.id))
                        .toList();
                    final masteredVocab = detail.vocab
                        .where((v) => masteredVocabIds.contains(v.id))
                        .toList();
                    final filteredVocab = switch (_vocabFilter) {
                      _VocabFilter.all => detail.vocab,
                      _VocabFilter.unmastered => unmasteredVocab,
                      _VocabFilter.mastered => masteredVocab,
                    };
                    final showFilterEmptyState =
                        detail.vocab.isNotEmpty && filteredVocab.isEmpty;
                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                      itemCount:
                          1 + (showFilterEmptyState ? 1 : filteredVocab.length),
                      itemBuilder: (_, index) {
                        if (index == 0) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _LessonSummaryBanner(
                                detail: detail,
                                status: _status,
                                vocabFilter: _vocabFilter,
                                totalVocabCount: detail.vocab.length,
                                unmasteredVocabCount: unmasteredVocab.length,
                                masteredVocabCount: masteredVocab.length,
                                onVocabFilterChanged: (filter) {
                                  setState(() => _vocabFilter = filter);
                                },
                              ),
                              if (detail.vocab.isNotEmpty ||
                                  widget.gameRepository != null ||
                                  _isTutorVisible(detail)) ...[
                                const SizedBox(height: 12),
                                _LessonQuickActionsRow(
                                  showFlashcard: detail.vocab.isNotEmpty,
                                  onFlashcard: () => _openFlashcards(detail),
                                  showGames: detail.vocab.isNotEmpty &&
                                      widget.gameRepository != null,
                                  onGames: () => _openLessonGames(
                                    detail,
                                    GameItemType.vocab,
                                  ),
                                  showTutor: _isTutorVisible(detail),
                                  onTutor: () => _openTutor(detail),
                                ),
                              ],
                              const SizedBox(height: 14),
                            ],
                          );
                        }
                        if (showFilterEmptyState) {
                          final emptyMessage =
                              _vocabFilter == _VocabFilter.unmastered
                                  ? 'Tất cả từ vựng trong bài đều đã thuộc!'
                                  : 'Chưa có từ vựng nào được đánh dấu đã thuộc.';
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Text(
                                emptyMessage,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ),
                          );
                        }
                        final v = filteredVocab[index - 1];
                        final isDone = masteredVocabIds.contains(v.id);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _VocabCard(
                            item: v,
                            readings: _vocabReadings,
                            isEnglish: isEnglish,
                            languageCode: languageCode,
                            isDone: isDone,
                            onTap: () => _openVocabDetail(detail, v, isDone),
                            onToggleDone: () =>
                                _toggleItemMastery('vocab', v.id, !isDone),
                          ),
                        );
                      },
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
                          final point = detail.grammar[index];
                          final isDone = sectionStatus?.masteredGrammarIds
                                  .contains(point.id) ??
                              false;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _GrammarCard(
                              point: point,
                              readings: _vocabReadings,
                              isEnglish: isEnglish,
                              languageCode: languageCode,
                              isDone: isDone,
                              onTap: () =>
                                  _openGrammarDetail(detail, point, isDone),
                              onToggleDone: () => _toggleItemMastery(
                                  'grammar', point.id, !isDone),
                            ),
                          );
                        },
                      ),

                // TAB 3: DIALOGUE (en) OR KANJI GRID (ja)
                if (isEnglish)
                  _buildDialogueTab(
                    detail,
                    isKaiwaDone,
                    isEnglish: true,
                    languageCode: languageCode,
                  )
                else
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
                            if (widget.gameRepository != null)
                              SliverPadding(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 0, 16, 14),
                                sliver: SliverToBoxAdapter(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _openLessonGames(
                                      detail,
                                      GameItemType.kanji,
                                    ),
                                    icon: const Icon(
                                      Icons.sports_esports_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('Chơi game ôn tập'),
                                  ),
                                ),
                              ),
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                              sliver: Builder(
                                builder: (context) {
                                  final textScale =
                                      MediaQuery.textScalerOf(context)
                                          .scale(1.0)
                                          .clamp(1.0, 2.0);
                                  final gridExtent = 224.0 +
                                      (textScale > 1.0
                                          ? (textScale - 1.0) * 140.0
                                          : 0.0) +
                                      20.0;
                                  return SliverGrid(
                                    gridDelegate:
                                        SliverGridDelegateWithMaxCrossAxisExtent(
                                      maxCrossAxisExtent: 260,
                                      mainAxisSpacing: 12,
                                      crossAxisSpacing: 12,
                                      mainAxisExtent: gridExtent,
                                    ),
                                    delegate: SliverChildBuilderDelegate(
                                      (_, index) {
                                        final k = detail.kanji[index];
                                        final isDone = sectionStatus
                                                ?.masteredKanjiIds
                                                .contains(k.id) ??
                                            false;
                                        return _KanjiGridCard(
                                          kanji: k,
                                          isDone: isDone,
                                          onTap: () => _openKanjiDetail(
                                              detail, k, isDone),
                                          onPracticeWriting: () =>
                                              _openKanjiWriting(
                                                detail,
                                                initialIndex: index,
                                                includeMasteredByDefault: isDone,
                                              ),
                                          onToggleDone: () =>
                                              _toggleItemMastery(
                                                  'kanji', k.id, !isDone),
                                        );
                                      },
                                      childCount: detail.kanji.length,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),

                // TAB 4: READING (en) OR KAIWA DIALOGUE (ja)
                if (isEnglish)
                  detail.readingPassage == null
                      ? const _EmptyTabState(
                          icon: Icons.menu_book_outlined,
                          message: 'Chưa có bài đọc cho bài này.',
                        )
                      : _ReadingTab(
                          passage: detail.readingPassage!,
                          questions: detail.readingQuestions,
                          savedScore: sectionStatus?.quizScore,
                          isReadingDone: isReadingDone,
                          onSubmitQuiz: _submitReadingQuiz,
                        )
                else
                  _buildDialogueTab(
                    detail,
                    isKaiwaDone,
                    isEnglish: false,
                    languageCode: languageCode,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool _isTutorVisible(LessonDetailData detail) {
    return (widget.tutorEnabled ?? _defaultTutorEnabled) &&
        detail.lesson.language == 'ja' &&
        (detail.lesson.level == 'N5' || detail.lesson.level == 'N4');
  }

  void _openTutor(LessonDetailData detail) {
    final repo = widget.tutorRepository;
    if (repo == null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Tính năng Tutor chưa sẵn sàng.')),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TutorScreen(
          userId: widget.userId,
          lessonData: detail,
          tutorRepository: repo,
          tutorGateway: widget.tutorGateway,
          sttModelManager: widget.sttModelManager,
        ),
      ),
    );
  }

  Widget _buildDialogueTab(
    LessonDetailData detail,
    bool isKaiwaDone, {
    required bool isEnglish,
    required String languageCode,
  }) {
    if (detail.kaiwa.isEmpty) {
      return _EmptyTabState(
        icon: Icons.forum_outlined,
        message: isEnglish
            ? 'Chưa có hội thoại cho bài này.'
            : 'Chưa có hội thoại Kaiwa cho bài này.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      itemCount: detail.kaiwa.length + 1,
      itemBuilder: (_, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _toggleKaiwaPlayAll(
                          detail.kaiwa,
                          languageCode: languageCode,
                        ),
                        icon: Icon(
                          _isPlayingKaiwa
                              ? Icons.stop_rounded
                              : Icons.volume_up_rounded,
                          size: 18,
                        ),
                        label: Text(
                          _isPlayingKaiwa ? 'Dừng đọc' : 'Nghe đọc',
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
                const SizedBox(height: 10),
                _MasteryToggleChip(
                  label: 'Đã xong',
                  isDone: isKaiwaDone,
                  onTap: () => _toggleKaiwaDone(!isKaiwaDone),
                  fullWidth: true,
                ),
              ],
            ),
          );
        }
        final currentLine = detail.kaiwa[index - 1];
        final firstSpeaker = detail.kaiwa.first.speakerName;
        final isRight = currentLine.speakerName != firstSpeaker;
        final prevSpeaker =
            index > 1 ? detail.kaiwa[index - 2].speakerName : null;
        final showHeader = prevSpeaker != currentLine.speakerName;

        return Padding(
          padding: EdgeInsets.only(
            top: index == 1 ? 0 : (showHeader ? 12 : 4),
          ),
          child: _KaiwaChatBubble(
            line: currentLine,
            readings: _vocabReadings,
            isEnglish: isEnglish,
            languageCode: languageCode,
            isRight: isRight,
            showSpeakerHeader: showHeader,
            isActive: _activeKaiwaIndex == index - 1,
          ),
        );
      },
    );
  }
}

class _SectionTab extends StatelessWidget {
  final String label;
  final int? count;
  final bool isDone;
  final Color doneColor;

  const _SectionTab({
    required this.label,
    this.count,
    required this.isDone,
    required this.doneColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hasBadge = count != null || isDone;

    return Tab(
      height: 48,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label),
            if (hasBadge) ...[
              const SizedBox(width: 5),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: count != null ? 5 : 3,
                  vertical: 1.5,
                ),
                decoration: BoxDecoration(
                  color: isDone
                      ? doneColor.withValues(alpha: isDark ? 0.20 : 0.14)
                      : theme.colorScheme.outline.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isDone)
                      Icon(
                        Icons.check_rounded,
                        size: 11,
                        color: doneColor,
                      ),
                    if (isDone && count != null) const SizedBox(width: 2),
                    if (count != null)
                      Text(
                        '$count',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                          color: isDone
                              ? doneColor
                              : (isDark
                                  ? AppPalette.darkTextMuted
                                  : AppPalette.lightTextMuted),
                        ),
                      ),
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

class _MasteryToggleChip extends StatelessWidget {
  final String label;
  final bool isDone;
  final VoidCallback onTap;
  final bool fullWidth;

  const _MasteryToggleChip({
    required this.label,
    required this.isDone,
    required this.onTap,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final doneColor = isDark ? AppPalette.matchaSoft : AppPalette.matcha;
    final bgColor = isDone
        ? doneColor.withValues(alpha: 0.14)
        : colors.surface;
    final borderColor = isDone ? doneColor : colors.outline;
    final fgColor = isDone
        ? doneColor
        : (theme.textTheme.bodySmall?.color ?? colors.onSurface);

    return Semantics(
      button: true,
      toggled: isDone,
      label: label,
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Container(
              width: fullWidth ? double.infinity : null,
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isDone
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 16,
                    color: fgColor,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: fgColor,
                    ),
                  ),
                ],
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
  final _VocabFilter vocabFilter;
  final int totalVocabCount;
  final int unmasteredVocabCount;
  final int masteredVocabCount;
  final ValueChanged<_VocabFilter> onVocabFilterChanged;

  const _LessonSummaryBanner({
    required this.detail,
    required this.status,
    required this.vocabFilter,
    required this.totalVocabCount,
    required this.unmasteredVocabCount,
    required this.masteredVocabCount,
    required this.onVocabFilterChanged,
  });

  String _filterLabel(_VocabFilter filter) {
    return switch (filter) {
      _VocabFilter.all => 'Tất cả',
      _VocabFilter.unmastered => 'Chưa thuộc',
      _VocabFilter.mastered => 'Đã thuộc',
    };
  }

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

    final isFiltered = vocabFilter != _VocabFilter.all;
    final filterBg = isFiltered
        ? colors.primary.withValues(alpha: 0.12)
        : colors.surfaceContainerHighest.withValues(alpha: 0.6);
    final filterFg = isFiltered ? colors.primary : colors.onSurfaceVariant;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      detail.lesson.language == 'en'
                          ? 'CEFR ${detail.lesson.level} • Bài ${detail.lesson.lessonNumber}'
                          : 'JLPT ${detail.lesson.level} • Bài ${detail.lesson.lessonNumber}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: colors.primary,
                      ),
                    ),
                  ),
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
              if (totalVocabCount > 0)
                PopupMenuButton<_VocabFilter>(
                  tooltip: 'Lọc danh sách từ vựng',
                  initialValue: vocabFilter,
                  onSelected: onVocabFilterChanged,
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: _VocabFilter.all,
                      child: Text('Tất cả ($totalVocabCount)'),
                    ),
                    PopupMenuItem(
                      value: _VocabFilter.unmastered,
                      child: Text('Chưa thuộc ($unmasteredVocabCount)'),
                    ),
                    PopupMenuItem(
                      value: _VocabFilter.mastered,
                      child: Text('Đã thuộc ($masteredVocabCount)'),
                    ),
                  ],
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: filterBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.filter_list_rounded,
                          size: 13,
                          color: filterFg,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _filterLabel(vocabFilter),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: filterFg,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 14,
                          color: filterFg,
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

class _LessonQuickActionsRow extends StatelessWidget {
  final bool showFlashcard;
  final VoidCallback onFlashcard;
  final bool showGames;
  final VoidCallback onGames;
  final bool showTutor;
  final VoidCallback onTutor;

  const _LessonQuickActionsRow({
    required this.showFlashcard,
    required this.onFlashcard,
    required this.showGames,
    required this.onGames,
    required this.showTutor,
    required this.onTutor,
  });

  @override
  Widget build(BuildContext context) {
    final actions = <Widget>[
      if (showFlashcard)
        _QuickActionButton(
          icon: Icons.style_rounded,
          label: 'Flashcard',
          onTap: onFlashcard,
        ),
      if (showGames)
        _QuickActionButton(
          icon: Icons.sports_esports_rounded,
          label: 'Games',
          onTap: onGames,
        ),
      if (showTutor)
        _QuickActionButton(
          icon: Icons.smart_toy_outlined,
          label: 'AI Tutor',
          onTap: onTutor,
        ),
    ];
    if (actions.isEmpty) return const SizedBox.shrink();

    return Row(
      children: [
        for (var i = 0; i < actions.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: actions[i]),
        ],
      ],
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainerHighest.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: colors.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: colors.primary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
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

class _VocabCard extends StatelessWidget {
  final VocabItem item;
  final Map<String, String> readings;
  final bool isEnglish;
  final String languageCode;
  final bool isDone;
  final VoidCallback? onTap;
  final VoidCallback onToggleDone;

  const _VocabCard({
    required this.item,
    this.readings = const {},
    this.isEnglish = false,
    this.languageCode = 'ja-JP',
    required this.isDone,
    this.onTap,
    required this.onToggleDone,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final settings = DisplaySettingsScope.of(context);

    final isDark = theme.brightness == Brightness.dark;
    final doneColor = isDark ? AppPalette.matchaSoft : AppPalette.matcha;
    final cardColor = isDone
        ? Color.alphaBlend(
            doneColor.withValues(alpha: isDark ? 0.16 : 0.10),
            colors.surface,
          )
        : null;

    return Semantics(
      button: true,
      label: '${item.word}, ${item.meaning}',
      child: Card(
        color: cardColor,
        clipBehavior: Clip.antiAlias,
        shape: isDone
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: doneColor.withValues(alpha: 0.55)),
              )
            : null,
        child: InkWell(
          onTap: onTap,
          onDoubleTap: onToggleDone,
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
                        if (!isEnglish &&
                            settings.showReading &&
                            item.reading.isNotEmpty)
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
                          languageCode: languageCode,
                          tooltip: isEnglish
                              ? 'Phát âm tiếng Anh'
                              : 'Phát âm tiếng Nhật',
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
            ],
          ),
        ),
      ),
    ),
    );
  }
}

class _GrammarCard extends StatelessWidget {
  final GrammarPoint point;
  final Map<String, String> readings;
  final bool isEnglish;
  final String languageCode;
  final bool isDone;
  final VoidCallback onTap;
  final VoidCallback onToggleDone;

  const _GrammarCard({
    required this.point,
    this.readings = const {},
    this.isEnglish = false,
    this.languageCode = 'ja-JP',
    required this.isDone,
    required this.onTap,
    required this.onToggleDone,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final settings = DisplaySettingsScope.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final doneColor = isDark ? AppPalette.matchaSoft : AppPalette.matcha;
    final cardColor = isDone
        ? Color.alphaBlend(
            doneColor.withValues(alpha: isDark ? 0.16 : 0.10),
            colors.surface,
          )
        : null;

    return Semantics(
      button: true,
      label: point.pattern,
      child: Card(
        color: cardColor,
        clipBehavior: Clip.antiAlias,
        shape: isDone
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: doneColor.withValues(alpha: 0.55)),
              )
            : null,
        child: InkWell(
          onTap: onTap,
          onDoubleTap: onToggleDone,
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
                          child: isEnglish
                              ? Text(
                                  point.exampleJp,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                )
                              : FuriganaText(
                                  text: point.exampleJp,
                                  readings: readings,
                                  showFurigana: settings.showReading,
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
                          languageCode: languageCode,
                          tooltip: isEnglish
                              ? 'Phát âm tiếng Anh'
                              : 'Phát âm tiếng Nhật',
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
      ),
    ),
    );
  }
}

class _KanjiGridCard extends StatelessWidget {
  final KanjiItem kanji;
  final bool isDone;
  final VoidCallback? onTap;
  final VoidCallback? onPracticeWriting;
  final VoidCallback onToggleDone;

  const _KanjiGridCard({
    required this.kanji,
    required this.isDone,
    this.onTap,
    this.onPracticeWriting,
    required this.onToggleDone,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final settings = DisplaySettingsScope.of(context);

    final isDark = theme.brightness == Brightness.dark;
    final doneColor = isDark ? AppPalette.matchaSoft : AppPalette.matcha;
    final cardColor = isDone
        ? Color.alphaBlend(
            doneColor.withValues(alpha: isDark ? 0.16 : 0.10),
            colors.surface,
          )
        : null;

    return Semantics(
      button: true,
      label: '${kanji.character}, ${kanji.meaning}',
      child: Card(
        color: cardColor,
        clipBehavior: Clip.antiAlias,
        shape: isDone
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: doneColor.withValues(alpha: 0.55)),
              )
            : null,
        child: InkWell(
          onTap: onTap,
          onDoubleTap: onToggleDone,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (onPracticeWriting != null)
                      Semantics(
                        button: true,
                        label: 'Luyện viết ${kanji.character}',
                        child: IconButton(
                          onPressed: onPracticeWriting,
                          tooltip: 'Luyện viết chữ này',
                          icon: Icon(
                            Icons.brush_rounded,
                            size: 18,
                            color: colors.primary,
                          ),
                          padding: const EdgeInsets.all(8),
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                        ),
                      )
                    else
                      const SizedBox.shrink(),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.outline.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${kanji.strokes} nét',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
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
                color: colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: colors.outline,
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
  final Map<String, String> readings;
  final bool isEnglish;
  final String languageCode;
  final bool isRight;
  final bool showSpeakerHeader;
  final bool isActive;

  const _KaiwaChatBubble({
    required this.line,
    this.readings = const {},
    this.isEnglish = false,
    this.languageCode = 'ja-JP',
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

    final bubble = Semantics(
      button: true,
      label: '${line.speakerName}: ${line.textJp}',
      child: Material(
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
        onTap: () async {
          bool ok = false;
          try {
            ok = await JapaneseTtsService.instance.speakWithGender(
              line.textJp,
              gender: line.speakerGender,
              languageCode: languageCode,
            );
          } catch (_) {
            ok = false;
          }
          if (!ok && context.mounted) {
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
              const SnackBar(
                content: Text(
                  'Không thể phát âm thanh. Vui lòng kiểm tra gói giọng đọc TTS trên thiết bị.',
                ),
              ),
            );
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: isEnglish
                        ? Text(
                            line.textJp,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              height: 1.35,
                            ),
                          )
                        : FuriganaText(
                            text: line.textJp,
                            readings: readings,
                            fullReading: line.reading,
                            showFurigana: settings.showReading,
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

class _ReadingTab extends StatefulWidget {
  final ReadingPassage passage;
  final List<ReadingQuestion> questions;
  final int? savedScore;
  final bool isReadingDone;
  final Future<void> Function(int scorePercent) onSubmitQuiz;

  const _ReadingTab({
    required this.passage,
    required this.questions,
    required this.savedScore,
    required this.isReadingDone,
    required this.onSubmitQuiz,
  });

  @override
  State<_ReadingTab> createState() => _ReadingTabState();
}

class _ReadingTabState extends State<_ReadingTab> {
  final Map<String, int> _selectedAnswers = {};
  bool _showTranslation = false;
  bool _submitted = false;
  bool _isSubmitting = false;
  int? _lastScore;

  List<String> _decodeOptions(String optionsJson) {
    try {
      final decoded = jsonDecode(optionsJson);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList();
      }
    } catch (_) {}
    return const [];
  }

  Future<void> _submit() async {
    if (_isSubmitting || widget.questions.isEmpty) return;
    if (_selectedAnswers.length < widget.questions.length) return;

    final prevSubmitted = _submitted;
    final prevScore = _lastScore;
    var correctCount = 0;
    for (final q in widget.questions) {
      if (_selectedAnswers[q.id] == q.correctIndex) {
        correctCount++;
      }
    }
    final scorePercent = ((correctCount / widget.questions.length) * 100).round();
    setState(() {
      _isSubmitting = true;
      _submitted = true;
      _lastScore = scorePercent;
    });
    try {
      await widget.onSubmitQuiz(scorePercent);
    } catch (_) {
      if (mounted) {
        setState(() {
          _submitted = prevSubmitted;
          _lastScore = prevScore;
        });
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text('Không thể lưu kết quả bài đọc. Vui lòng thử lại.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _markRead() async {
    if (_isSubmitting || widget.isReadingDone) return;
    setState(() => _isSubmitting = true);
    try {
      await widget.onSubmitQuiz(100);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text('Không thể lưu kết quả bài đọc. Vui lòng thử lại.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _retake() {
    setState(() {
      _selectedAnswers.clear();
      _submitted = false;
      _lastScore = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final doneColor = isDark ? AppPalette.matchaSoft : AppPalette.matcha;
    final errorColor = colors.error;

    final allAnswered = widget.questions.isNotEmpty &&
        _selectedAnswers.length == widget.questions.length;
    final displayScore = _lastScore ?? widget.savedScore;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        // Passage Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        widget.passage.title,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    JapaneseAudioButton(
                      text: widget.passage.content,
                      languageCode: 'en-US',
                      tooltip: 'Nghe bài đọc',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  widget.passage.content,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    height: 1.65,
                    fontSize: 15.5,
                  ),
                ),
                if (widget.passage.translationVi.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  TextButton.icon(
                    onPressed: () =>
                        setState(() => _showTranslation = !_showTranslation),
                    icon: Icon(
                      _showTranslation
                          ? Icons.visibility_off_outlined
                          : Icons.translate_rounded,
                      size: 18,
                    ),
                    label: Text(
                      _showTranslation
                          ? 'Ẩn bản dịch tiếng Việt'
                          : 'Xem bản dịch tiếng Việt',
                    ),
                  ),
                  if (_showTranslation)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(top: 6),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        widget.passage.translationVi,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.55,
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
        if (widget.questions.isNotEmpty) ...[
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Câu hỏi đọc hiểu (${widget.questions.length})',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (displayScore != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: doneColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Điểm: $displayScore%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: doneColor,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < widget.questions.length; i++) ...[
            _buildQuestionCard(
              context,
              index: i,
              question: widget.questions[i],
              doneColor: doneColor,
              errorColor: errorColor,
            ),
            const SizedBox(height: 12),
          ],
          if (!_submitted)
            FilledButton.icon(
              onPressed: allAnswered ? _submit : null,
              icon: const Icon(Icons.check_circle_outline_rounded),
              label: const Text('Nộp bài'),
            )
          else ...[
            Card(
              color: doneColor.withValues(alpha: isDark ? 0.18 : 0.10),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.emoji_events_rounded, color: doneColor),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Kết quả: ${_lastScore ?? 0}%',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: doneColor,
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _retake,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Làm lại'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ] else ...[
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed:
                (widget.isReadingDone || _isSubmitting) ? null : _markRead,
            icon: Icon(
              widget.isReadingDone
                  ? Icons.check_circle_rounded
                  : Icons.check_circle_outline_rounded,
            ),
            label: Text(
              widget.isReadingDone ? 'Đã đọc xong' : 'Đánh dấu đã đọc',
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildQuestionCard(
    BuildContext context, {
    required int index,
    required ReadingQuestion question,
    required Color doneColor,
    required Color errorColor,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final options = _decodeOptions(question.optionsJson);
    final selectedIndex = _selectedAnswers[question.id];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Câu ${index + 1}: ${question.question}',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            for (var optIndex = 0; optIndex < options.length; optIndex++) ...[
              Builder(
                builder: (_) {
                  final isSelected = selectedIndex == optIndex;
                  final isCorrect = question.correctIndex == optIndex;

                  Color? bgColor;
                  Color borderColor = colors.outline;
                  if (_submitted) {
                    if (isCorrect) {
                      bgColor = doneColor.withValues(alpha: 0.12);
                      borderColor = doneColor;
                    } else if (isSelected && !isCorrect) {
                      bgColor = errorColor.withValues(alpha: 0.10);
                      borderColor = errorColor;
                    }
                  } else if (isSelected) {
                    bgColor = colors.primary.withValues(alpha: 0.10);
                    borderColor = colors.primary;
                  }

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Semantics(
                      button: true,
                      selected: isSelected,
                      enabled: !_submitted,
                      label: options[optIndex],
                      child: Material(
                        color: bgColor ?? colors.surface,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _submitted
                              ? null
                              : () => setState(() =>
                                  _selectedAnswers[question.id] = optIndex),
                          child: Container(
                            width: double.infinity,
                            constraints: const BoxConstraints(minHeight: 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: borderColor,
                              width: isSelected || (_submitted && isCorrect)
                                  ? 1.5
                                  : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isSelected
                                    ? Icons.radio_button_checked_rounded
                                    : Icons.radio_button_off_rounded,
                                size: 18,
                                color: _submitted && isCorrect
                                    ? doneColor
                                    : (isSelected
                                        ? colors.primary
                                        : colors.outline),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  options[optIndex],
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    ),
                  );
                },
              ),
            ],
            if (_submitted && question.explanationVi.isNotEmpty) ...[
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  question.explanationVi,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
