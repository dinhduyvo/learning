import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/db/app_database.dart';
import 'core/db/seed_loader.dart';
import 'core/session/session_service.dart';
import 'core/settings/display_settings.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_screen.dart';
import 'features/curriculum/course_onboarding_screen.dart';
import 'features/curriculum/home_screen.dart';
import 'repositories/auth_repository.dart';
import 'repositories/curriculum_repository.dart';
import 'repositories/study_repository.dart';

const _themeModePrefsKey = 'theme_mode';

/// Loads the persisted [ThemeMode] from [SharedPreferences], falling back to [ThemeMode.system].
Future<ThemeMode> loadSavedThemeMode() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_themeModePrefsKey);
    return switch (saved) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  } catch (_) {
    return ThemeMode.system;
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final db = AppDatabase.open();
  await SeedLoader(db).seedFromAssetIfNeeded();

  final session = SessionService();
  final authRepo = AuthRepository(db, session);
  final curriculumRepo = CurriculumRepository(db);
  final studyRepo = StudyRepository(db);
  final currentUser = await authRepo.getCurrentUser();
  final initialNeedsOnboarding = currentUser != null &&
      await authRepo.needsCourseOnboarding(currentUser.id);
  final displaySettings = DisplaySettingsController();
  await displaySettings.load();
  final initialThemeMode = await loadSavedThemeMode();

  runApp(
    JpLearningApp(
      initialUser: currentUser,
      initialNeedsOnboarding: initialNeedsOnboarding,
      authRepository: authRepo,
      curriculumRepository: curriculumRepo,
      studyRepository: studyRepo,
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
  final DisplaySettingsController displaySettings;
  final ThemeMode initialThemeMode;

  const JpLearningApp({
    super.key,
    required this.initialUser,
    this.initialNeedsOnboarding = false,
    required this.authRepository,
    required this.curriculumRepository,
    required this.studyRepository,
    required this.displaySettings,
    this.initialThemeMode = ThemeMode.system,
  });

  @override
  State<JpLearningApp> createState() => _JpLearningAppState();
}

class _JpLearningAppState extends State<JpLearningApp> {
  User? _currentUser;
  bool _needsOnboarding = false;
  late ThemeMode _themeMode;

  @override
  void initState() {
    super.initState();
    _currentUser = widget.initialUser;
    _needsOnboarding =
        widget.initialUser != null && widget.initialNeedsOnboarding;
    _themeMode = widget.initialThemeMode;
  }

  Future<void> _handleAuthenticated(User user) async {
    final needsOnboarding =
        await widget.authRepository.needsCourseOnboarding(user.id);
    if (!mounted) return;
    setState(() {
      _currentUser = user;
      _needsOnboarding = needsOnboarding;
    });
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
    _persistThemeMode(nextMode);
  }

  Future<void> _persistThemeMode(ThemeMode mode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _themeModePrefsKey,
        mode == ThemeMode.dark ? 'dark' : 'light',
      );
    } catch (_) {
      // Keep in-memory state if disk write fails.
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
                  onLoggedOut: () => setState(() {
                    _currentUser = null;
                    _needsOnboarding = false;
                  }),
                  themeMode: _themeMode,
                  onToggleTheme: _toggleTheme,
                ),
      ),
    );
  }
}
