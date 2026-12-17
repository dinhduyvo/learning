import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jp_learning_tool/core/db/app_database.dart';
import 'package:jp_learning_tool/core/db/seed_loader.dart';
import 'package:jp_learning_tool/core/session/session_service.dart';
import 'package:jp_learning_tool/repositories/auth_repository.dart';
import 'package:jp_learning_tool/repositories/curriculum_repository.dart';
import 'package:jp_learning_tool/repositories/study_repository.dart';

void main() {
  late AppDatabase db;
  late AuthRepository authRepo;
  late CurriculumRepository curriculumRepo;
  late StudyRepository studyRepo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    final seedJson =
        await File('assets/data/curriculum_seed.json').readAsString();
    await SeedLoader(db).seedFromJsonString(seedJson);

    authRepo = AuthRepository(db, SessionService());
    curriculumRepo = CurriculumRepository(db);
    studyRepo = StudyRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('SeedLoader populates N5 and N4 lessons with vocab, grammar, and kanji',
      () async {
    final n5Lessons = await curriculumRepo.getLessonsByLevel('N5');
    final n4Lessons = await curriculumRepo.getLessonsByLevel('N4');

    expect(n5Lessons.length, 25);
    expect(n4Lessons.length, 25);

    final detail = await curriculumRepo.getLessonDetail('n5_01');
    expect(detail, isNotNull);
    expect(detail!.vocab.length, 4);
    expect(detail.grammar.length, 2);
    expect(detail.kanji.length, 2);
  });

  test('AuthRepository registers, rejects duplicates, logs in, and logs out',
      () async {
    final user = await authRepo.register(
      username: 'Minh',
      password: 'secret',
      displayName: 'Minh Nguyen',
      targetLevel: 'N5',
    );
    expect(user.username, 'minh');
    expect((await authRepo.getCurrentUser())?.id, user.id);

    await expectLater(
      () => authRepo.register(
        username: 'minh',
        password: 'secret',
        displayName: 'Dup',
      ),
      throwsA(isA<AuthException>()),
    );

    await authRepo.logout();
    expect(await authRepo.getCurrentUser(), isNull);

    final loggedIn = await authRepo.login(username: 'MINH', password: 'secret');
    expect(loggedIn.id, user.id);
  });

  test('StudyRepository tracks lesson progress and SRS reviews per user',
      () async {
    final user = await authRepo.register(
      username: 'learner',
      password: 'password',
      displayName: 'Learner',
    );

    await studyRepo.upsertLessonProgress(
      userId: user.id,
      lessonId: 'n5_01',
      status: 'completed',
      quizScore: 90,
    );

    final progress = await studyRepo.getProgressMap(user.id);
    expect(progress['n5_01']?.status, 'completed');
    expect(progress['n5_01']?.quizScore, 90);

    await studyRepo.recordSrsReview(
      userId: user.id,
      itemType: 'vocab',
      itemId: 'n5_01_v01',
      quality: 4,
    );
    expect(await studyRepo.getDueSrsCount(user.id), 0);
  });
}
