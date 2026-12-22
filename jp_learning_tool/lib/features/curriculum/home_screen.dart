import 'package:material_ui/material_ui.dart';

import '../../core/db/app_database.dart';
import '../../core/settings/display_settings.dart';
import '../../core/stt/stt_model_manager.dart';
import '../../core/sync/sync_service.dart';
import '../../core/theme/app_theme.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/curriculum_repository.dart';
import '../../repositories/game_repository.dart';
import '../../repositories/study_repository.dart';
import '../../repositories/tutor_repository.dart';
import '../games/game_hub_sheet.dart';
import '../tutor/data/tutor_gateway.dart';
import 'lesson_detail_screen.dart';
import 'widgets/kanji_flashcard_sheet.dart';
import 'widgets/kanji_writing_sheet.dart';
import 'widgets/vocab_flashcard_sheet.dart';

class HomeScreen extends StatefulWidget {
  final User user;
  final AuthRepository authRepository;
  final CurriculumRepository curriculumRepository;
  final StudyRepository studyRepository;
  final GameRepository? gameRepository;
  final TutorRepository? tutorRepository;
  final TutorGateway? tutorGateway;
  final SttModelManager? sttModelManager;
  final SyncService? syncService;
  final VoidCallback onLoggedOut;
  final ThemeMode themeMode;
  final VoidCallback onToggleTheme;

  const HomeScreen({
    super.key,
    required this.user,
    required this.authRepository,
    required this.curriculumRepository,
    required this.studyRepository,
    this.gameRepository,
    this.tutorRepository,
    this.tutorGateway,
    this.sttModelManager,
    this.syncService,
    required this.onLoggedOut,
    required this.themeMode,
    required this.onToggleTheme,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();

  String _selectedLevel = 'N5';
  String _statusFilter = 'all'; // all | not_started | in_progress | completed
  String _searchQuery = '';
  bool _isSearchExpanded = false;
  List<Lesson> _allLessons = const [];
  List<Lesson> _lessons = const [];
  Map<String, LessonProgressData> _progress = const {};
  int _dueSrsCount = 0;
  List<VocabItem> _dueVocab = const [];
  List<KanjiItem> _dueKanji = const [];
  List<VocabItem> _favoriteVocab = const [];
  List<KanjiItem> _favoriteKanji = const [];
  UserGameStat? _gameStats;
  bool _loading = true;
  String? _loadError;
  bool _syncingNow = false;
  bool _isLoggingOut = false;
  bool _isSessionExpired = false;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _selectedLevel = widget.user.targetLevel;
    _isSessionExpired = widget.syncService?.sessionExpired.value ?? false;
    widget.syncService?.sessionExpired.addListener(_onSessionExpiredChanged);
    widget.syncService?.pulledDataVersion.addListener(_onPulledDataChanged);
    _loadData();
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.syncService != widget.syncService) {
      oldWidget.syncService?.sessionExpired
          .removeListener(_onSessionExpiredChanged);
      oldWidget.syncService?.pulledDataVersion
          .removeListener(_onPulledDataChanged);
      _isSessionExpired = widget.syncService?.sessionExpired.value ?? false;
      widget.syncService?.sessionExpired.addListener(_onSessionExpiredChanged);
      widget.syncService?.pulledDataVersion.addListener(_onPulledDataChanged);
    }
  }

  @override
  void dispose() {
    widget.syncService?.sessionExpired.removeListener(_onSessionExpiredChanged);
    widget.syncService?.pulledDataVersion.removeListener(_onPulledDataChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onPulledDataChanged() {
    if (!mounted) return;
    _loadData();
  }

  void _onSessionExpiredChanged() {
    if (!mounted) return;
    final expired = widget.syncService?.sessionExpired.value ?? false;
    if (expired != _isSessionExpired) {
      setState(() {
        _isSessionExpired = expired;
      });
    }
  }

  Future<void> _loadData() async {
    final loadGen = ++_loadGeneration;
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final allLessons = await widget.curriculumRepository.getAllLessons();
      await widget.studyRepository.reconcileCompletedLessons(widget.user.id);
      final progress =
          await widget.studyRepository.getProgressMap(widget.user.id);
      final dueCount =
          await widget.studyRepository.getDueSrsCount(widget.user.id);
      final dueVocab =
          await widget.studyRepository.getDueVocabItems(widget.user.id);
      final dueKanji =
          await widget.studyRepository.getDueKanjiItems(widget.user.id);
      final favVocab =
          await widget.studyRepository.getFavoriteVocabItems(widget.user.id);
      final favKanji =
          await widget.studyRepository.getFavoriteKanjiItems(widget.user.id);
      final gameStats = widget.gameRepository != null
          ? await widget.gameRepository!.getStats(widget.user.id)
          : null;
      await widget.syncService?.refreshSyncStatus(widget.user.id);

      if (!mounted || loadGen != _loadGeneration) return;
      setState(() {
        _allLessons = allLessons;
        _lessons = allLessons.where((l) => l.level == _selectedLevel).toList();
        _progress = progress;
        _dueSrsCount = dueCount;
        _dueVocab = dueVocab;
        _dueKanji = dueKanji;
        _favoriteVocab = favVocab;
        _favoriteKanji = favKanji;
        _gameStats = gameStats;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || loadGen != _loadGeneration) return;
      setState(() {
        _loading = false;
        _loadError = 'Không thể tải dữ liệu bài học. Vui lòng thử lại.';
      });
    }
  }

  Future<void> _openLesson(Lesson lesson) async {
    final status = _progress[lesson.id]?.status ?? 'not_started';
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LessonDetailScreen(
          userId: widget.user.id,
          lessonId: lesson.id,
          initialStatus: status,
          curriculumRepository: widget.curriculumRepository,
          studyRepository: widget.studyRepository,
          gameRepository: widget.gameRepository,
          tutorRepository: widget.tutorRepository,
          tutorGateway: widget.tutorGateway,
          sttModelManager: widget.sttModelManager,
        ),
      ),
    );
    if (!mounted) return;
    await _loadData();
  }

  Future<void> _openCourseSwitcher() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _CourseSwitcherSheet(
        allLessons: _allLessons,
        progress: _progress,
        selectedLevel: _selectedLevel,
      ),
    );
    if (!mounted || selected == null || selected == _selectedLevel) return;
    setState(() {
      _selectedLevel = selected;
      _statusFilter = 'all';
      _lessons = _allLessons.where((l) => l.level == selected).toList();
    });
    await widget.authRepository.updateTargetLevel(widget.user.id, selected);
  }

  Future<void> _openProfileSettings() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ProfileSettingsSheet(
        user: widget.user,
        currentLevel: _selectedLevel,
        themeMode: widget.themeMode,
        onToggleTheme: widget.onToggleTheme,
        onSyncNow: widget.syncService != null ? _manualSync : null,
        syncStatus: widget.syncService?.syncStatus.value,
        sttModelManager: widget.sttModelManager,
        onLogout: _logout,
      ),
    );
  }

  bool get _isEnglishCourse => _lessons.isNotEmpty
      ? _lessons.first.language == 'en'
      : _CourseSwitcherSheet._cefrOrder.containsKey(_selectedLevel);

  Future<void> _openGameHub() async {
    final gameRepo = widget.gameRepository;
    if (gameRepo == null) return;
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => GameHubSheet(
        userId: widget.user.id,
        language: _isEnglishCourse ? 'en' : 'ja',
        level: _selectedLevel,
        gameRepository: gameRepo,
      ),
    );
    if (mounted) {
      await _loadData();
    }
  }

  Lesson? get _nextActionLesson {
    for (final lesson in _lessons) {
      if (_progress[lesson.id]?.status == 'in_progress') {
        return lesson;
      }
    }
    for (final lesson in _lessons) {
      if ((_progress[lesson.id]?.status ?? 'not_started') == 'not_started') {
        return lesson;
      }
    }
    return null;
  }

  List<VocabItem> _filterByActiveLanguage(List<VocabItem> items) {
    final targetLang = _isEnglishCourse ? 'en' : 'ja';
    final matchingLessonIds = {
      for (final l in _allLessons)
        if (l.language == targetLang) l.id,
    };
    return items.where((v) => matchingLessonIds.contains(v.lessonId)).toList();
  }

  Future<void> _openDueSrsReview() async {
    if (_dueVocab.isNotEmpty) {
      final activeDue = _filterByActiveLanguage(_dueVocab);
      final String languageCode;
      final List<VocabItem> vocabToReview;
      if (activeDue.isNotEmpty) {
        vocabToReview = activeDue;
        languageCode = _isEnglishCourse ? 'en-US' : 'ja-JP';
      } else {
        final firstLesson = _allLessons.where(
          (l) => l.id == _dueVocab.first.lessonId,
        );
        final fallbackLang =
            firstLesson.isNotEmpty ? firstLesson.first.language : 'ja';
        final sameLangLessonIds = {
          for (final l in _allLessons)
            if (l.language == fallbackLang) l.id,
        };
        vocabToReview = sameLangLessonIds.isEmpty
            ? _dueVocab
            : _dueVocab
                .where((v) => sameLangLessonIds.contains(v.lessonId))
                .toList();
        languageCode = fallbackLang == 'en' ? 'en-US' : 'ja-JP';
      }
      final lessonById = {for (final v in vocabToReview) v.id: v.lessonId};
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => VocabFlashcardSheet(
            userId: widget.user.id,
            lessonTitle: 'Ôn tập từ vựng đến hạn',
            vocab: vocabToReview,
            studyRepository: widget.studyRepository,
            languageCode: languageCode,
            favoriteIds: {for (final v in _favoriteVocab) v.id},
            onToggleMastered: (id, isDone) async {
              final lessonId = lessonById[id];
              if (lessonId != null) {
                await widget.studyRepository.setItemMastery(
                  userId: widget.user.id,
                  lessonId: lessonId,
                  itemType: 'vocab',
                  itemId: id,
                  isDone: isDone,
                );
              }
            },
          ),
        ),
      );
      if (!mounted) return;
      await _loadData();
      return;
    }
    if (!_isEnglishCourse && _dueKanji.isNotEmpty) {
      await _openDueKanjiReview();
    }
  }

  Future<void> _openDueKanjiReview() async {
    if (_dueKanji.isEmpty) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KanjiWritingSheet(
          userId: widget.user.id,
          title: 'Ôn tập Kanji đến hạn',
          kanji: _dueKanji,
          studyRepository: widget.studyRepository,
        ),
      ),
    );
    if (!mounted) return;
    await _loadData();
  }

  List<VocabItem> get _courseFavoriteVocab =>
      _filterByActiveLanguage(_favoriteVocab);

  Future<void> _openFavoriteVocabReview() async {
    final favVocab = _courseFavoriteVocab;
    if (favVocab.isEmpty) return;
    final lessonById = {for (final v in favVocab) v.id: v.lessonId};
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VocabFlashcardSheet(
          userId: widget.user.id,
          lessonTitle: 'Thẻ từ vựng yêu thích',
          vocab: favVocab,
          studyRepository: widget.studyRepository,
          languageCode: _isEnglishCourse ? 'en-US' : 'ja-JP',
          favoriteIds: {for (final v in favVocab) v.id},
          onToggleMastered: (id, isDone) async {
            final lessonId = lessonById[id];
            if (lessonId != null) {
              await widget.studyRepository.setItemMastery(
                userId: widget.user.id,
                lessonId: lessonId,
                itemType: 'vocab',
                itemId: id,
                isDone: isDone,
              );
            }
          },
        ),
      ),
    );
    if (!mounted) return;
    await _loadData();
  }

  Future<void> _openFavoriteKanjiReview() async {
    if (_favoriteKanji.isEmpty) return;
    final lessonById = {for (final k in _favoriteKanji) k.id: k.lessonId};
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KanjiFlashcardSheet(
          userId: widget.user.id,
          lessonTitle: 'Thẻ Kanji yêu thích',
          kanji: _favoriteKanji,
          studyRepository: widget.studyRepository,
          favoriteIds: {for (final k in _favoriteKanji) k.id},
          onToggleMastered: (id, isDone) async {
            final lessonId = lessonById[id];
            if (lessonId != null) {
              await widget.studyRepository.setItemMastery(
                userId: widget.user.id,
                lessonId: lessonId,
                itemType: 'kanji',
                itemId: id,
                isDone: isDone,
              );
            }
          },
        ),
      ),
    );
    if (!mounted) return;
    await _loadData();
  }

  Future<void> _manualSync() async {
    final syncService = widget.syncService;
    if (syncService == null || _syncingNow) return;

    setState(() {
      _syncingNow = true;
    });
    final result = await syncService.syncAll(widget.user.id);
    if (!mounted) return;
    setState(() {
      _syncingNow = false;
    });

    if (result.isSuccess) {
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Đã đồng bộ (đẩy ${result.pushedCount}, tải ${result.pulledCount})',
            ),
          ),
        );
      return;
    }

    final message = result.errorCode == 'auth_401'
        ? 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.'
        : 'Không thể đồng bộ lúc này. Dữ liệu vẫn được lưu trên máy.';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showReLoginDialog() async {
    final synced = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ReLoginDialog(
        email: widget.user.email,
        userId: widget.user.id,
        authRepository: widget.authRepository,
        syncService: widget.syncService,
      ),
    );

    if (synced != null && mounted) {
      await _loadData();
      if (!mounted) return;
      final message = synced
          ? 'Đã đăng nhập lại và đồng bộ dữ liệu.'
          : 'Đã đăng nhập lại, nhưng chưa thể đồng bộ lúc này. Dữ liệu vẫn được giữ trên máy.';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _logout() async {
    if (_isLoggingOut) return;
    _isLoggingOut = true;
    try {
      final syncService = widget.syncService;
      if (syncService != null) {
        final pushedCleanly = await syncService.pushBeforeLogout(
          widget.user.id,
          timeout: const Duration(seconds: 3),
        );
        if (!mounted) return;
        if (!pushedCleanly) {
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (dialogContext) {
              final colors = Theme.of(dialogContext).colorScheme;
              return AlertDialog(
                title: const Text('Dữ liệu chưa được đồng bộ'),
                content: const Text(
                  'Không thể đẩy các thay đổi chưa đồng bộ lên máy chủ (đang ngoại tuyến hoặc hết phiên). Nếu đăng xuất ngay, dữ liệu chưa đồng bộ trên thiết bị này sẽ bị xóa.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                    child: const Text('Hủy'),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.error,
                      foregroundColor: colors.onError,
                    ),
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                    child: const Text('Đăng xuất và xóa'),
                  ),
                ],
              );
            },
          );
          if (confirmed != true || !mounted) return;
        }
        syncService.cancelPendingSync();
        syncService.clearSessionExpired();
      }

      await widget.authRepository.logout();
      widget.onLoggedOut();
    } finally {
      _isLoggingOut = false;
    }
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
    final nextLesson = _nextActionLesson;
    final nextLessonIsResume =
        nextLesson != null && _progress[nextLesson.id]?.status == 'in_progress';

    final initials = widget.user.displayName.trim().isNotEmpty
        ? widget.user.displayName.trim().substring(0, 1).toUpperCase()
        : 'U';

    final courseFavVocab = _courseFavoriteVocab;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: Row(
          children: [
            Semantics(
              button: true,
              label: 'Mở cài đặt hồ sơ',
              child: Tooltip(
                message: 'Cài đặt hồ sơ',
                child: InkWell(
                  onTap: _openProfileSettings,
                  borderRadius: BorderRadius.circular(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    child: Center(
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: colors.primary.withValues(alpha: 0.14),
                        foregroundColor: colors.primary,
                        child: Text(
                          initials,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Semantics(
                button: true,
                label: 'Chuyển khóa học: ${_formatCourseLevel(_selectedLevel)}',
                child: InkWell(
                  onTap: _openCourseSwitcher,
                  borderRadius: BorderRadius.circular(12),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_isEnglishCourse ? 'Hello' : 'こんにちは'}, ${widget.user.displayName}',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  'Đang học: ${_formatCourseLevel(_selectedLevel)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 12,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 16,
                                color: theme.textTheme.bodySmall?.color,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (widget.syncService != null)
            ValueListenableBuilder<SyncStatus>(
              valueListenable: widget.syncService!.syncStatus,
              builder: (context, status, _) {
                final isBusy = _syncingNow || status == SyncStatus.syncing;
                final (Widget iconWidget, String label) = isBusy
                    ? (
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        'Đang đồng bộ',
                      )
                    : switch (status) {
                        SyncStatus.syncing => (
                            const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            'Đang đồng bộ',
                          ),
                        SyncStatus.upToDate => (
                            Icon(
                              Icons.cloud_done_outlined,
                              color: colors.primary,
                            ),
                            'Đã đồng bộ',
                          ),
                        SyncStatus.pending => (
                            Badge(
                              backgroundColor: Colors.amber.shade700,
                              smallSize: 8,
                              child: const Icon(Icons.cloud_upload_outlined),
                            ),
                            'Có dữ liệu chưa đồng bộ',
                          ),
                        SyncStatus.error => (
                            Badge(
                              backgroundColor: colors.error,
                              smallSize: 8,
                              child: Icon(
                                Icons.cloud_off_outlined,
                                color: colors.error,
                              ),
                            ),
                            'Chưa thể đồng bộ',
                          ),
                      };
                return Semantics(
                  label: 'Đồng bộ ngay: $label',
                  child: IconButton(
                    tooltip: 'Đồng bộ ngay',
                    onPressed: isBusy ? null : _manualSync,
                    icon: iconWidget,
                  ),
                );
              },
            ),
          const DisplayToggleButtons(),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Column(
            children: [
              if (_isSessionExpired)
                _SessionExpiredBanner(onReLogin: _showReLoginDialog),
              Expanded(
                child: RefreshIndicator(
            onRefresh: _loadData,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                // Hero Progress Dashboard + Continue CTA
                _ProgressHeroCard(
                  completedCount: completedCount,
                  inProgressCount: inProgressCount,
                  totalCount: totalCount,
                  dueSrsCount: _dueSrsCount,
                  completionRatio: completionRatio,
                  onTapDueSrs: _dueSrsCount > 0 ? _openDueSrsReview : null,
                  nextLesson: nextLesson,
                  nextLessonIsResume: nextLessonIsResume,
                  onTapNextLesson:
                      nextLesson != null ? () => _openLesson(nextLesson) : null,
                ),
                if (widget.gameRepository != null) ...[
                  const SizedBox(height: 8),
                  _DailyGameStatsCard(
                    streak: _gameStats?.currentStreak ?? 0,
                    xp: _gameStats?.xp ?? 0,
                    dailyDone: widget.gameRepository!
                        .isDailyQuestCompletedToday(_gameStats),
                    onTap: _openGameHub,
                  ),
                ],
                // Due Kanji Writing Review CTA (only shown on Japanese courses when due Kanji exist)
                if (!_isEnglishCourse && _dueKanji.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _DueKanjiReviewCard(
                    dueCount: _dueKanji.length,
                    onTap: _openDueKanjiReview,
                  ),
                ],
                if (courseFavVocab.isNotEmpty ||
                    (!_isEnglishCourse && _favoriteKanji.isNotEmpty)) ...[
                  const SizedBox(height: 8),
                  _FavoriteReviewCard(
                    vocabCount: courseFavVocab.length,
                    kanjiCount: _isEnglishCourse ? 0 : _favoriteKanji.length,
                    onTapVocab: courseFavVocab.isNotEmpty
                        ? _openFavoriteVocabReview
                        : null,
                    onTapKanji: !_isEnglishCourse && _favoriteKanji.isNotEmpty
                        ? _openFavoriteKanjiReview
                        : null,
                  ),
                ],
                const SizedBox(height: 10),

                // Combined 1-row Filter Chips + Expandable Search Bar
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: _isSearchExpanded
                      ? TextField(
                          key: const ValueKey('lesson-search-expanded'),
                          controller: _searchController,
                          focusNode: _searchFocusNode,
                          onChanged: (val) =>
                              setState(() => _searchQuery = val),
                          decoration: InputDecoration(
                            hintText: 'Tìm bài học theo tên hoặc số bài...',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: IconButton(
                              tooltip: _searchQuery.isNotEmpty
                                  ? 'Xóa & đóng tìm kiếm'
                                  : 'Đóng tìm kiếm',
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _searchController.clear();
                                _searchFocusNode.unfocus();
                                setState(() {
                                  _searchQuery = '';
                                  _isSearchExpanded = false;
                                });
                              },
                            ),
                          ),
                        )
                      : Row(
                          key: const ValueKey('lesson-filter-row'),
                          children: [
                            Expanded(
                              child: _FilterChipItem(
                                icon: Icons.apps_rounded,
                                count: totalCount,
                                tooltip: 'Tất cả',
                                accentColor: colors.primary,
                                selected: _statusFilter == 'all',
                                onTap: () =>
                                    setState(() => _statusFilter = 'all'),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: _FilterChipItem(
                                icon: Icons.timelapse_rounded,
                                count: inProgressCount,
                                tooltip: 'Đang học',
                                accentColor: isDark
                                    ? AppPalette.amberSoft
                                    : AppPalette.amber,
                                selected: _statusFilter == 'in_progress',
                                onTap: () => setState(
                                    () => _statusFilter = 'in_progress'),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: _FilterChipItem(
                                icon: Icons.check_circle_rounded,
                                count: completedCount,
                                tooltip: 'Hoàn thành',
                                accentColor: isDark
                                    ? AppPalette.matchaSoft
                                    : AppPalette.matcha,
                                selected: _statusFilter == 'completed',
                                onTap: () =>
                                    setState(() => _statusFilter = 'completed'),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: _FilterChipItem(
                                icon: Icons.radio_button_unchecked_rounded,
                                count: totalCount -
                                    completedCount -
                                    inProgressCount,
                                tooltip: 'Chưa học',
                                accentColor: theme.textTheme.bodySmall?.color ??
                                    colors.outline,
                                selected: _statusFilter == 'not_started',
                                onTap: () => setState(
                                    () => _statusFilter = 'not_started'),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Semantics(
                              button: true,
                              label: 'Tìm kiếm bài học',
                              child: Tooltip(
                                message: 'Tìm kiếm bài học',
                                child: Material(
                                  color: colors.surfaceContainerLow,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(color: colors.outline),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    onTap: () {
                                      setState(() => _isSearchExpanded = true);
                                      WidgetsBinding.instance
                                          .addPostFrameCallback((_) {
                                        if (mounted) {
                                          _searchFocusNode.requestFocus();
                                        }
                                      });
                                    },
                                    child: SizedBox(
                                      width: 48,
                                      height: 48,
                                      child: Icon(
                                        Icons.search_rounded,
                                        size: 20,
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 10),

                // Lesson List
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_loadError != null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 32,
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            size: 42,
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
                            onPressed: _loadData,
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Thử lại'),
                          ),
                        ],
                      ),
                    ),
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
                        onTap: () => _openLesson(lesson),
                      ),
                    );
                  }),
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

String _formatCourseLevel(String level) =>
    _CourseSwitcherSheet._cefrOrder.containsKey(level)
        ? 'CEFR $level'
        : 'JLPT $level';

String _stripLessonPrefix(Lesson lesson) {
  final pattern = RegExp('^Bài\\s*${lesson.lessonNumber}\\s*[:\\-]\\s*',
      caseSensitive: false);
  final stripped = lesson.title.replaceFirst(pattern, '').trim();
  return stripped.isEmpty ? lesson.title : stripped;
}

class _ProgressHeroCard extends StatelessWidget {
  final int completedCount;
  final int inProgressCount;
  final int totalCount;
  final int dueSrsCount;
  final double completionRatio;
  final VoidCallback? onTapDueSrs;
  final Lesson? nextLesson;
  final bool nextLessonIsResume;
  final VoidCallback? onTapNextLesson;

  const _ProgressHeroCard({
    required this.completedCount,
    required this.inProgressCount,
    required this.totalCount,
    required this.dueSrsCount,
    required this.completionRatio,
    this.onTapDueSrs,
    required this.nextLesson,
    required this.nextLessonIsResume,
    required this.onTapNextLesson,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final percent = (completionRatio * 100).round();

    final cardGradient = isDark
        ? const [
            Color(0xFF1D2235),
            AppPalette.darkSurface,
          ]
        : const [
            AppPalette.lightSurface,
            Color(0xFFF6F5FA),
          ];

    final badgeBg = isDark
        ? AppPalette.sakura.withValues(alpha: 0.18)
        : AppPalette.sakura.withValues(alpha: 0.10);
    final badgeFg = isDark ? AppPalette.sakuraSoft : AppPalette.sakura;

    final primaryText = isDark ? AppPalette.darkText : AppPalette.lightText;
    final secondaryText =
        isDark ? AppPalette.darkTextMuted : AppPalette.lightTextMuted;

    final ctaBg = isDark
        ? AppPalette.darkSurfaceMuted
        : AppPalette.indigo.withValues(alpha: 0.06);
    final ctaBadgeBg = isDark
        ? AppPalette.indigoSoft.withValues(alpha: 0.18)
        : AppPalette.indigo.withValues(alpha: 0.12);
    final ctaAccent = isDark ? AppPalette.indigoSoft : AppPalette.indigo;
    final ctaTitleColor = isDark ? AppPalette.darkText : AppPalette.lightText;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: cardGradient,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark
              ? AppPalette.indigoSoft.withValues(alpha: 0.22)
              : AppPalette.lightBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.32)
                : Colors.black.withValues(alpha: 0.04),
            blurRadius: isDark ? 16 : 12,
            offset: Offset(0, isDark ? 8 : 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (dueSrsCount > 0) ...[
            Align(
              alignment: Alignment.centerRight,
              child: Semantics(
                button: true,
                label: 'Ôn tập $dueSrsCount thẻ đến hạn',
                child: Material(
                  color: badgeBg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                    color: isDark
                        ? AppPalette.sakuraSoft.withValues(alpha: 0.35)
                        : AppPalette.sakura.withValues(alpha: 0.25),
                  ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: onTapDueSrs,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.auto_awesome,
                              size: 13,
                              color: badgeFg,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                'Cần ôn: $dueSrsCount thẻ',
                                style: TextStyle(
                                  color: badgeFg,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                                overflow: TextOverflow.ellipsis,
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
            const SizedBox(height: 8),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$percent%',
                style: TextStyle(
                  color: primaryText,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  height: 1.0,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    '$completedCount / $totalCount bài hoàn thành',
                    style: TextStyle(
                      color: secondaryText,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: completionRatio),
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return LinearProgressIndicator(
                  value: value,
                  minHeight: 6,
                  backgroundColor: isDark
                      ? Colors.white.withValues(alpha: 0.10)
                      : AppPalette.indigo.withValues(alpha: 0.10),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isDark ? AppPalette.indigoSoft : AppPalette.indigo,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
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
          if (nextLesson != null && onTapNextLesson != null) ...[
            const SizedBox(height: 10),
            Semantics(
              button: true,
              label:
                  '${nextLessonIsResume ? 'Tiếp tục' : 'Bắt đầu'}: ${_stripLessonPrefix(nextLesson!)}',
              child: Material(
                color: ctaBg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: isDark
                        ? AppPalette.indigoSoft.withValues(alpha: 0.25)
                        : AppPalette.indigo.withValues(alpha: 0.14),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onTapNextLesson,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: ctaBadgeBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              nextLesson!.lessonNumber
                                  .toString()
                                  .padLeft(2, '0'),
                              style: TextStyle(
                                color: ctaAccent,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${nextLessonIsResume ? 'Tiếp tục' : 'Bắt đầu'}: ${_stripLessonPrefix(nextLesson!)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: ctaTitleColor,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                            color: ctaAccent,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FavoriteReviewCard extends StatelessWidget {
  final int vocabCount;
  final int kanjiCount;
  final VoidCallback? onTapVocab;
  final VoidCallback? onTapKanji;

  const _FavoriteReviewCard({
    required this.vocabCount,
    required this.kanjiCount,
    this.onTapVocab,
    this.onTapKanji,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final favColor = isDark ? AppPalette.sakuraSoft : AppPalette.sakura;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: favColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.favorite_rounded, color: favColor, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Thẻ yêu thích • Học lại các thẻ đã đánh dấu',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (onTapVocab != null)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  onPressed: onTapVocab,
                  child: Text('Từ vựng ($vocabCount)'),
                ),
              if (onTapKanji != null)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  onPressed: onTapKanji,
                  child: Text('Kanji ($kanjiCount)'),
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

    if (!hasDue) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: doneColor.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: doneColor.withValues(alpha: 0.22)),
        ),
        child: Row(
          children: [
            Icon(Icons.check_circle_rounded, color: doneColor, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Đã ôn hết Kanji đến hạn',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              'SRS cập nhật',
              style: theme.textTheme.bodySmall?.copyWith(
                color: doneColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    return Semantics(
      button: true,
      label: 'Ôn viết Kanji ($dueCount chữ đến hạn)',
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: colors.secondary.withValues(alpha: 0.35),
            width: 1.2,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colors.secondary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.draw_rounded,
                      color: colors.secondary,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Ôn viết Kanji ($dueCount chữ đến hạn)',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: colors.secondary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Ôn ngay',
                      style: TextStyle(
                        color: colors.onSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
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

class _HeroStat extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeroStat({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 15,
          color: isDark
              ? AppPalette.indigoSoft.withValues(alpha: 0.90)
              : AppPalette.indigo.withValues(alpha: 0.72),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            color: isDark
                ? AppPalette.darkText.withValues(alpha: 0.88)
                : AppPalette.lightTextMuted,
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

    return Semantics(
      button: true,
      selected: selected,
      label: '$tooltip ($count)',
      child: Tooltip(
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
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 6,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 16, color: fg),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        '$count',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w600,
                          color: fg,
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
    final displayTitle = _stripLessonPrefix(lesson);

    return Semantics(
      button: true,
      label: '$displayTitle, $statusLabel',
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: status == 'in_progress'
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                  color: statusColor.withValues(alpha: 0.45),
                  width: 1.2,
                ),
              )
            : null,
        child: InkWell(
          onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              // Stylized Lesson Number Badge
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Text(
                  lesson.lessonNumber.toString().padLeft(2, '0'),
                  style: TextStyle(
                    color: badgeFg,
                    fontSize: 16,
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
                      displayTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      lesson.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 7),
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
    ),
    );
  }
}

class _CourseSwitcherSheet extends StatelessWidget {
  final List<Lesson> allLessons;
  final Map<String, LessonProgressData> progress;
  final String selectedLevel;

  const _CourseSwitcherSheet({
    required this.allLessons,
    required this.progress,
    required this.selectedLevel,
  });

  static const _jlptOrder = {'N5': 1, 'N4': 2, 'N3': 3, 'N2': 4, 'N1': 5};
  static const _cefrOrder = {'A1': 1, 'A2': 2, 'B1': 3, 'B2': 4, 'C1': 5};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final jaGrouped = <String, List<Lesson>>{};
    final enGrouped = <String, List<Lesson>>{};
    for (final lesson in allLessons) {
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

    final entries = <({String? header, String? level, List<Lesson>? lessons, bool isEnglish})>[
      if (jaLevels.isNotEmpty) (header: 'Tiếng Nhật', level: null, lessons: null, isEnglish: false),
      for (final level in jaLevels)
        (header: null, level: level, lessons: jaGrouped[level]!, isEnglish: false),
      if (enLevels.isNotEmpty) (header: 'Tiếng Anh', level: null, lessons: null, isEnglish: true),
      for (final level in enLevels)
        (header: null, level: level, lessons: enGrouped[level]!, isEnglish: true),
    ];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.outline,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Chọn khóa học',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Chuyển lộ trình học tập bất cứ lúc nào',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: entries.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  if (entry.header != null) {
                    return Padding(
                      padding: EdgeInsets.only(top: index == 0 ? 0 : 6, bottom: 2),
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
                  final completed = lessons
                      .where((l) => progress[l.id]?.status == 'completed')
                      .length;
                  final total = lessons.length;
                  final ratio = total == 0 ? 0.0 : completed / total;
                  final percent = (ratio * 100).round();
                  final isSelected = level == selectedLevel;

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
                      onTap: () => Navigator.of(context).pop(level),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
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
                                  color: isSelected
                                      ? colors.onPrimary
                                      : colors.primary,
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
                                  Row(
                                    children: [
                                      Text(
                                        entry.isEnglish
                                            ? 'CEFR $level'
                                            : 'JLPT $level',
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Bài $minNum–$maxNum • $completed/$total bài ($percent%)',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 8),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: LinearProgressIndicator(
                                      value: ratio,
                                      minHeight: 5,
                                      backgroundColor:
                                          colors.outline.withValues(alpha: 0.5),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            if (isSelected)
                              Icon(
                                Icons.check_circle_rounded,
                                color: colors.primary,
                              )
                            else
                              Icon(
                                Icons.chevron_right_rounded,
                                color: theme.textTheme.bodySmall?.color,
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReLoginDialog extends StatefulWidget {
  final String email;
  final String userId;
  final AuthRepository authRepository;
  final SyncService? syncService;

  const _ReLoginDialog({
    required this.email,
    required this.userId,
    required this.authRepository,
    required this.syncService,
  });

  @override
  State<_ReLoginDialog> createState() => _ReLoginDialogState();
}

class _ReLoginDialogState extends State<_ReLoginDialog> {
  final _passwordController = TextEditingController();
  String? _errorText;
  bool _submitting = false;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final password = _passwordController.text;
    if (password.isEmpty) {
      setState(() {
        _errorText = 'Vui lòng nhập mật khẩu.';
      });
      return;
    }
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    try {
      await widget.authRepository.login(
        email: widget.email,
        password: password,
      );
      widget.syncService?.clearSessionExpired();
      final result = await widget.syncService?.syncAll(widget.userId);
      if (mounted) {
        Navigator.of(context).pop(result?.isSuccess ?? true);
      }
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _errorText = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _errorText = 'Đăng nhập lại thất bại. Vui lòng thử lại.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Đăng nhập lại'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Phiên đăng nhập đã hết hạn. Nhập mật khẩu cho ${widget.email} để tiếp tục đồng bộ.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passwordController,
            obscureText: true,
            enabled: !_submitting,
            decoration: InputDecoration(
              labelText: 'Mật khẩu',
              errorText: _errorText,
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Đăng nhập'),
        ),
      ],
    );
  }
}

class _SessionExpiredBanner extends StatelessWidget {
  final VoidCallback onReLogin;

  const _SessionExpiredBanner({required this.onReLogin});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Material(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: colors.onErrorContainer,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Phiên đăng nhập đã hết hạn. Dữ liệu học tập chưa đồng bộ vẫn được giữ an toàn.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onErrorContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonal(
                onPressed: onReLogin,
                child: const Text('Đăng nhập lại'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileSettingsSheet extends StatelessWidget {
  final User user;
  final String currentLevel;
  final ThemeMode themeMode;
  final VoidCallback onToggleTheme;
  final Future<void> Function()? onSyncNow;
  final SyncStatus? syncStatus;
  final SttModelManager? sttModelManager;
  final Future<void> Function() onLogout;

  const _ProfileSettingsSheet({
    required this.user,
    required this.currentLevel,
    required this.themeMode,
    required this.onToggleTheme,
    this.onSyncNow,
    this.syncStatus,
    this.sttModelManager,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final settings = DisplaySettingsScope.of(context);
    final initials = user.displayName.trim().isNotEmpty
        ? user.displayName.trim().substring(0, 1).toUpperCase()
        : 'U';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colors.outline,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: colors.primary.withValues(alpha: 0.14),
                  foregroundColor: colors.primary,
                  child: Text(
                    initials,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.displayName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Đang học: ${_formatCourseLevel(currentLevel)}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: Icon(
                isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
              ),
              title: const Text('Chế độ tối'),
              value: isDark,
              onChanged: (_) => onToggleTheme(),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: Icon(
                settings.showReading
                    ? Icons.subtitles_outlined
                    : Icons.subtitles_off_outlined,
              ),
              title: const Text('Hiển thị phiên âm (Furigana)'),
              value: settings.showReading,
              onChanged: (_) => settings.toggleReading(),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.translate_rounded),
              title: const Text('Hiển thị nghĩa tiếng Việt'),
              value: settings.showMeaningVi,
              onChanged: (_) => settings.toggleMeaningVi(),
            ),
            if (onSyncNow != null)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  switch (syncStatus) {
                    SyncStatus.upToDate => Icons.cloud_done_outlined,
                    SyncStatus.pending => Icons.cloud_upload_outlined,
                    SyncStatus.error => Icons.cloud_off_outlined,
                    _ => Icons.sync_rounded,
                  },
                  color: syncStatus == SyncStatus.error
                      ? colors.error
                      : syncStatus == SyncStatus.upToDate
                          ? colors.primary
                          : null,
                ),
                title: const Text('Đồng bộ ngay'),
                subtitle: Text(
                  switch (syncStatus) {
                    SyncStatus.upToDate => 'Đã đồng bộ',
                    SyncStatus.pending => 'Có thay đổi chưa đồng bộ',
                    SyncStatus.syncing => 'Đang đồng bộ...',
                    SyncStatus.error => 'Chưa thể đồng bộ (ngoại tuyến hoặc lỗi)',
                    null => 'Kiểm tra đồng bộ',
                  },
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  onSyncNow!();
                },
              ),
            if (sttModelManager != null)
              ListenableBuilder(
                listenable: sttModelManager!,
                builder: (context, _) {
                  final manager = sttModelManager!;
                  final isReady = manager.isReady;
                  final isDownloading =
                      manager.status == SttModelStatus.downloading;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.record_voice_over_outlined),
                    title: const Text('Xóa model nhận giọng nói'),
                    subtitle: Text(
                      isReady
                          ? 'Đã tải (${manager.spec.version})'
                          : isDownloading
                              ? 'Đang tải model...'
                              : 'Chưa tải model',
                    ),
                    trailing: isReady
                        ? Icon(
                            Icons.delete_outline_rounded,
                            color: colors.error,
                          )
                        : null,
                    enabled: isReady,
                    onTap: isReady
                        ? () async {
                            final messenger = ScaffoldMessenger.maybeOf(context);
                            await manager.deleteModel();
                            messenger
                              ?..hideCurrentSnackBar()
                              ..showSnackBar(
                                const SnackBar(
                                  content:
                                      Text('Đã xóa model nhận giọng nói.'),
                                ),
                              );
                          }
                        : null,
                  );
                },
              ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.error,
                  side: BorderSide(color: colors.error.withValues(alpha: 0.4)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () async {
                  Navigator.of(context).pop();
                  await onLogout();
                },
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text('Đăng xuất'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyGameStatsCard extends StatelessWidget {
  final int streak;
  final int xp;
  final bool dailyDone;
  final VoidCallback onTap;

  const _DailyGameStatsCard({
    required this.streak,
    required this.xp,
    required this.dailyDone,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final brightness = theme.brightness;
    final accent = dailyDone
        ? AppPalette.matchaFor(brightness)
        : AppPalette.amberFor(brightness);

    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    dailyDone
                        ? Icons.verified_rounded
                        : Icons.local_fire_department_rounded,
                    color: accent,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Chuỗi $streak ngày • $xp XP',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        dailyDone
                            ? 'Daily Quest đã xong • Chơi thêm để nhận XP'
                            : 'Daily Quest hôm nay • Ghép cặp & Speed Blitz',
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Chơi',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: colors.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
