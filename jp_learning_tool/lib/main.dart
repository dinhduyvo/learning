import 'package:material_ui/material_ui.dart';

import 'core/db/app_database.dart';
import 'core/db/seed_loader.dart';
import 'core/session/session_service.dart';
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

  runApp(
    JpLearningApp(
      initialUser: currentUser,
      authRepository: authRepo,
      curriculumRepository: curriculumRepo,
      studyRepository: studyRepo,
    ),
  );
}

class JpLearningApp extends StatefulWidget {
  final User? initialUser;
  final AuthRepository authRepository;
  final CurriculumRepository curriculumRepository;
  final StudyRepository studyRepository;

  const JpLearningApp({
    super.key,
    required this.initialUser,
    required this.authRepository,
    required this.curriculumRepository,
    required this.studyRepository,
  });

  @override
  State<JpLearningApp> createState() => _JpLearningAppState();
}

class _JpLearningAppState extends State<JpLearningApp> {
  User? _currentUser;

  @override
  void initState() {
    super.initState();
    _currentUser = widget.initialUser;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'JP Learning Tool',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: _currentUser == null
          ? AuthScreen(
              authRepository: widget.authRepository,
              onAuthenticated: (user) => setState(() => _currentUser = user),
            )
          : HomeScreen(
              user: _currentUser!,
              authRepository: widget.authRepository,
              curriculumRepository: widget.curriculumRepository,
              studyRepository: widget.studyRepository,
              onLoggedOut: () => setState(() => _currentUser = null),
            ),
    );
  }
}
