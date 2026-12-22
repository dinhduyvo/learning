import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import 'core/db/app_database.dart';
import 'core/db/seed_loader.dart';
import 'core/session/session_service.dart';
import 'core/settings/display_settings.dart';
import 'core/stt/stt_model_manager.dart';
import 'core/sync/sync_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_screen.dart';
import 'features/curriculum/course_onboarding_screen.dart';
import 'features/curriculum/home_screen.dart';
import 'repositories/auth_repository.dart';
import 'repositories/curriculum_repository.dart';
import 'repositories/game_repository.dart';
import 'repositories/study_repository.dart';
import 'repositories/tutor_repository.dart';
import 'features/tutor/data/tutor_gateway.dart';

const _themeModePrefsKey = 'theme_mode';
const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabasePublishableKey =
    String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

ThemeMode themeModeFromString(String? value) {
  return switch (value) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
}

String themeModeToString(ThemeMode mode) {
  return switch (mode) {
    ThemeMode.light => 'light',
    ThemeMode.dark => 'dark',
    ThemeMode.system => 'system',
  };
}

/// Loads the persisted [ThemeMode] from [SharedPreferences], falling back to [ThemeMode.system].
Future<ThemeMode> loadSavedThemeMode() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return themeModeFromString(prefs.getString(_themeModePrefsKey));
  } catch (_) {
    return ThemeMode.system;
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  var supabaseEnabled = false;
  if (_supabaseUrl.isNotEmpty && _supabasePublishableKey.isNotEmpty) {
    await Supabase.initialize(
      url: _supabaseUrl,
      publishableKey: _supabasePublishableKey,
    );
    supabaseEnabled = true;
  }

  final db = AppDatabase.open();
  await SeedLoader(db).seedFromAssetIfNeeded();

  final session = SessionService();
  final authRepo = AuthRepository(
    db,
    session,
    supabaseClient: supabaseEnabled ? Supabase.instance.client : null,
  );
  final curriculumRepo = CurriculumRepository(db);
  final studyRepo = StudyRepository(db);
  final gameRepo = GameRepository(db);
  final tutorRepo = TutorRepository(db);
  final tutorGateway = supabaseEnabled
      ? SupabaseTutorGateway(client: Supabase.instance.client)
      : null;
  final sttModelManager = SttModelManager(db: db);
  unawaited(sttModelManager.initialize());
  final syncService = SyncService(
    db,
    gateway: supabaseEnabled
        ? SupabaseSyncGateway(Supabase.instance.client)
        : null,
    onSyncProfile: authRepo.pushDirtyProfileIfNeeded,
  );
  final currentUser = await authRepo.getCurrentUser();
  final initialNeedsOnboarding = currentUser != null &&
      await authRepo.needsCourseOnboarding(currentUser.id);
  final displaySettings = DisplaySettingsController();
  await displaySettings.load();
  var initialThemeMode = await loadSavedThemeMode();

  if (currentUser != null) {
    await displaySettings.applyRemoteSettings(
      showReading: currentUser.showReading,
      showMeaningVi: currentUser.showMeaningVi,
    );
    initialThemeMode = themeModeFromString(currentUser.themeMode);
  }

  runApp(
    JpLearningApp(
      initialUser: currentUser,
      initialNeedsOnboarding: initialNeedsOnboarding,
      authRepository: authRepo,
      curriculumRepository: curriculumRepo,
      studyRepository: studyRepo,
      gameRepository: gameRepo,
      tutorRepository: tutorRepo,
      tutorGateway: tutorGateway,
      sttModelManager: sttModelManager,
      syncService: syncService,
      displaySettings: displaySettings,
      initialThemeMode: initialThemeMode,
    ),
  );
}

class JpLearningApp extends StatefulWidget {
  final User? initialUser;
  final bool initialNeedsOnboarding;
  final AuthRepository authRepository;
  final CurriculumRepository curriculumRepository;
  final StudyRepository studyRepository;
  final GameRepository? gameRepository;
  final TutorRepository? tutorRepository;
  final TutorGateway? tutorGateway;
  final SttModelManager? sttModelManager;
  final SyncService? syncService;
  final DisplaySettingsController displaySettings;
  final ThemeMode initialThemeMode;

  const JpLearningApp({
    super.key,
    required this.initialUser,
    this.initialNeedsOnboarding = false,
    required this.authRepository,
    required this.curriculumRepository,
    required this.studyRepository,
    this.gameRepository,
    this.tutorRepository,
    this.tutorGateway,
    this.sttModelManager,
    this.syncService,
    required this.displaySettings,
    this.initialThemeMode = ThemeMode.system,
  });

  @override
  State<JpLearningApp> createState() => _JpLearningAppState();
}

class _JpLearningAppState extends State<JpLearningApp>
    with WidgetsBindingObserver {
  User? _currentUser;
  bool _needsOnboarding = false;
  late ThemeMode _themeMode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _currentUser = widget.initialUser;
    _needsOnboarding =
        widget.initialUser != null && widget.initialNeedsOnboarding;
    _themeMode = widget.initialThemeMode;
    widget.displaySettings.onSettingsChanged = _handleDisplaySettingsChanged;
    widget.studyRepository.onDataMutated = _handleStudyDataMutated;
    widget.gameRepository?.onDataMutated = _handleStudyDataMutated;
    if (_currentUser != null) {
      unawaited(_refreshUserProfileInBackground(_currentUser!.id));
      unawaited(_syncUserDataInBackground(_currentUser!.id));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (widget.displaySettings.onSettingsChanged ==
        _handleDisplaySettingsChanged) {
      widget.displaySettings.onSettingsChanged = null;
    }
    if (widget.studyRepository.onDataMutated == _handleStudyDataMutated) {
      widget.studyRepository.onDataMutated = null;
    }
    if (widget.gameRepository?.onDataMutated == _handleStudyDataMutated) {
      widget.gameRepository?.onDataMutated = null;
    }
    widget.syncService?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final user = _currentUser;
      if (user != null) {
        unawaited(_syncUserDataInBackground(user.id));
      }
    }
  }

  void _handleStudyDataMutated() {
    final user = _currentUser;
    if (user == null) return;
    widget.syncService?.scheduleSync(user.id);
  }

  Future<void> _syncUserDataInBackground(String userId) async {
    await widget.syncService?.syncAll(userId);
  }

  Future<void> _refreshUserProfileInBackground(String userId) async {
    final refreshed = await widget.authRepository.refreshProfileFromCloud(userId);
    if (!mounted || refreshed == null || _currentUser?.id != userId) return;
    await _applyProfilePreferencesLocally(refreshed);
    if (!mounted) return;
    setState(() {
      _currentUser = refreshed;
      _needsOnboarding = refreshed.needsOnboarding;
    });
  }

  void _handleDisplaySettingsChanged(bool showReading, bool showMeaningVi) {
    final user = _currentUser;
    if (user == null) return;
    unawaited(
      widget.authRepository.syncProfilePreferences(
        user.id,
        showReading: showReading,
        showMeaningVi: showMeaningVi,
      ),
    );
  }

  Future<void> _applyProfilePreferencesLocally(User user) async {
    await widget.displaySettings.applyRemoteSettings(
      showReading: user.showReading,
      showMeaningVi: user.showMeaningVi,
    );
    final profileTheme = themeModeFromString(user.themeMode);
    if (mounted) {
      setState(() {
        _themeMode = profileTheme;
      });
    } else {
      _themeMode = profileTheme;
    }
    await _persistThemeMode(profileTheme, syncToProfile: false);
  }

  Future<void> _handleAuthenticated(User user) async {
    widget.syncService?.clearSessionExpired();
    await _applyProfilePreferencesLocally(user);
    final needsOnboarding =
        await widget.authRepository.needsCourseOnboarding(user.id);
    if (!mounted) return;
    setState(() {
      _currentUser = user;
      _needsOnboarding = needsOnboarding;
    });
    unawaited(_syncUserDataInBackground(user.id));
  }

  void _toggleTheme() {
    final isCurrentlyDark = _themeMode == ThemeMode.dark ||
        (_themeMode == ThemeMode.system &&
            WidgetsBinding.instance.platformDispatcher.platformBrightness ==
                Brightness.dark);
    final nextMode = isCurrentlyDark ? ThemeMode.light : ThemeMode.dark;
    setState(() {
      _themeMode = nextMode;
    });
    unawaited(_persistThemeMode(nextMode));
  }

  Future<void> _persistThemeMode(
    ThemeMode mode, {
    bool syncToProfile = true,
  }) async {
    final modeString = themeModeToString(mode);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_themeModePrefsKey, modeString);
    } catch (_) {
      // Keep in-memory state if disk write fails.
    }

    final user = _currentUser;
    if (syncToProfile && user != null) {
      await widget.authRepository.syncProfilePreferences(
        user.id,
        themeMode: modeString,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DisplaySettingsScope(
      controller: widget.displaySettings,
      child: MaterialApp(
        title: 'JP Learning Tool',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: _themeMode,
        home: _currentUser == null
            ? AuthScreen(
                authRepository: widget.authRepository,
                onAuthenticated: _handleAuthenticated,
                themeMode: _themeMode,
                onToggleTheme: _toggleTheme,
              )
            : _needsOnboarding
                ? CourseOnboardingScreen(
                    user: _currentUser!,
                    authRepository: widget.authRepository,
                    curriculumRepository: widget.curriculumRepository,
                    onCompleted: (updatedUser) => setState(() {
                      _currentUser = updatedUser;
                      _needsOnboarding = false;
                    }),
                    themeMode: _themeMode,
                    onToggleTheme: _toggleTheme,
                  )
                : HomeScreen(
                    user: _currentUser!,
                    authRepository: widget.authRepository,
                    curriculumRepository: widget.curriculumRepository,
                    studyRepository: widget.studyRepository,
                    gameRepository: widget.gameRepository,
                    tutorRepository: widget.tutorRepository,
                    tutorGateway: widget.tutorGateway,
                    sttModelManager: widget.sttModelManager,
                    syncService: widget.syncService,
                    onLoggedOut: () {
                      widget.syncService?.cancelPendingSync();
                      widget.syncService?.clearSessionExpired();
                      setState(() {
                        _currentUser = null;
                        _needsOnboarding = false;
                      });
                    },
                    themeMode: _themeMode,
                    onToggleTheme: _toggleTheme,
                  ),
      ),
    );
  }
}
