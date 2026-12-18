import 'package:material_ui/material_ui.dart';

import 'core/db/app_database.dart';
import 'core/db/seed_loader.dart';
import 'core/session/session_service.dart';
import 'core/settings/display_settings.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_screen.dart';
import 'features/curriculum/home_screen.dart';
import 'repositories/auth_repository.dart';
import 'repositories/curriculum_repository.dart';
import 'repositories/study_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final db = AppDatabase.open();
  await SeedLoader(db).seedFromAssetIfNeeded();

  final session = SessionService();
  final authRepo = AuthRepository(db, session);
  final curriculumRepo = CurriculumRepository(db);
  final studyRepo = StudyRepository(db);
  final currentUser = await authRepo.getCurrentUser();
  final displaySettings = DisplaySettingsController();
  await displaySettings.load();

  runApp(
    JpLearningApp(
      initialUser: currentUser,
      authRepository: authRepo,
      curriculumRepository: curriculumRepo,
      studyRepository: studyRepo,
      displaySettings: displaySettings,
    ),
  );
}

class JpLearningApp extends StatefulWidget {
  final User? initialUser;
  final AuthRepository authRepository;
  final CurriculumRepository curriculumRepository;
  final StudyRepository studyRepository;
  final DisplaySettingsController displaySettings;

  const JpLearningApp({
    super.key,
    required this.initialUser,
    required this.authRepository,
    required this.curriculumRepository,
    required this.studyRepository,
    required this.displaySettings,
  });

  @override
  State<JpLearningApp> createState() => _JpLearningAppState();
}

class _JpLearningAppState extends State<JpLearningApp> {
  User? _currentUser;
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _currentUser = widget.initialUser;
  }

  void _toggleTheme() {
    setState(() {
      if (_themeMode == ThemeMode.dark) {
        _themeMode = ThemeMode.light;
      } else {
        _themeMode = ThemeMode.dark;
      }
    });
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
              onAuthenticated: (user) => setState(() => _currentUser = user),
              themeMode: _themeMode,
              onToggleTheme: _toggleTheme,
            )
          : HomeScreen(
              user: _currentUser!,
              authRepository: widget.authRepository,
              curriculumRepository: widget.curriculumRepository,
              studyRepository: widget.studyRepository,
              onLoggedOut: () => setState(() => _currentUser = null),
              themeMode: _themeMode,
              onToggleTheme: _toggleTheme,
            ),
      ),
    );
  }
}
