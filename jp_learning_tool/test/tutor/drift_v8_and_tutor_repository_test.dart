import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'package:jp_learning_tool/core/db/app_database.dart';
import 'package:jp_learning_tool/core/session/session_service.dart';
import 'package:jp_learning_tool/repositories/auth_repository.dart';
import 'package:jp_learning_tool/repositories/tutor_repository.dart';

import '../helpers/fake_auth_gateway.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('REQ-05: Drift v7 -> v8 migration creates TutorSessions and TutorTurns',
      () async {
    final tempDir = await Directory.systemTemp.createTemp('jp_v7_v8_mig_');
    final dbFile = File('${tempDir.path}/test_v7.sqlite');

    final rawDb = sqlite.sqlite3.open(dbFile.path);
    try {
      rawDb.execute('PRAGMA user_version = 7;');
      rawDb.execute('''
        CREATE TABLE users (
          id TEXT NOT NULL PRIMARY KEY,
          email TEXT NOT NULL UNIQUE,
          display_name TEXT NOT NULL,
          target_level TEXT NOT NULL DEFAULT 'N5',
          needs_onboarding INTEGER NOT NULL DEFAULT 1,
          theme_mode TEXT NOT NULL DEFAULT 'system',
          show_reading INTEGER NOT NULL DEFAULT 1,
          show_meaning_vi INTEGER NOT NULL DEFAULT 1,
          updated_at INTEGER NOT NULL DEFAULT (strftime('%s', 'now')),
          is_dirty INTEGER NOT NULL DEFAULT 0,
          created_at INTEGER NOT NULL DEFAULT (strftime('%s', 'now'))
        );
      ''');
      rawDb.execute('''
        CREATE TABLE lessons (
          id TEXT NOT NULL PRIMARY KEY,
          language TEXT NOT NULL DEFAULT 'ja',
          level TEXT NOT NULL,
          lesson_number INTEGER NOT NULL,
          title TEXT NOT NULL,
          description TEXT NOT NULL DEFAULT ''
        );
      ''');
      rawDb.execute('''
        INSERT INTO users (id, email, display_name)
        VALUES ('u1', 'u1@example.com', 'User 1');
      ''');
      rawDb.execute('''
        INSERT INTO lessons (id, language, level, lesson_number, title)
        VALUES ('ja_n5_01', 'ja', 'N5', 1, 'Bài 1');
      ''');
    } finally {
      rawDb.close();
    }

    final db = AppDatabase(NativeDatabase(dbFile));
    try {
      final users = await db.select(db.users).get();
      expect(users, hasLength(1));

      final repo = TutorRepository(db);
      final session = await repo.getOrCreateSession(
        userId: 'u1',
        lessonId: 'ja_n5_01',
        learnerSpeaker: 'B',
      );
      expect(session.userId, 'u1');
      expect(session.lessonId, 'ja_n5_01');
      expect(session.scenarioCursor, 0);

      final turn = await repo.appendTurn(
        sessionId: session.id,
        role: 'learner',
        source: 'typed',
        textJp: 'こんにちは',
      );
      expect(turn.turnIndex, 0);
    } finally {
      await db.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    }
  });

  group('TutorRepository CRUD & constraints', () {
    late AppDatabase db;
    late TutorRepository repo;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      repo = TutorRepository(db);

      await db.into(db.users).insert(
            UsersCompanion.insert(
              id: 'u1',
              email: 'u1@example.com',
              displayName: 'Tester',
            ),
          );
      await db.into(db.lessons).insert(
            LessonsCompanion.insert(
              id: 'ja_n5_01',
              level: 'N5',
              lessonNumber: 1,
              title: 'Bài 1',
            ),
          );
    });

    tearDown(() async {
      await db.close();
    });

    test('getOrCreateSession is idempotent and enforces unique (userId, lessonId)',
        () async {
      final s1 = await repo.getOrCreateSession(
        userId: 'u1',
        lessonId: 'ja_n5_01',
        learnerSpeaker: 'B',
      );
      final s2 = await repo.getOrCreateSession(
        userId: 'u1',
        lessonId: 'ja_n5_01',
        learnerSpeaker: 'A',
      );
      expect(s2.id, s1.id);

      await expectLater(
        () => db.into(db.tutorSessions).insert(
              TutorSessionsCompanion.insert(
                id: 'dup-session',
                userId: 'u1',
                lessonId: 'ja_n5_01',
                learnerSpeaker: 'A',
              ),
            ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('appendTurn increments turnIndex, enforces unique (sessionId, turnIndex), and resetSession clears turns',
        () async {
      final session = await repo.getOrCreateSession(
        userId: 'u1',
        lessonId: 'ja_n5_01',
        learnerSpeaker: 'B',
      );

      final t0 = await repo.appendTurn(
        sessionId: session.id,
        role: 'learner',
        source: 'typed',
        textJp: 'はじめまして',
      );
      final t1 = await repo.appendTurn(
        sessionId: session.id,
        role: 'tutor',
        source: 'script',
        textJp: 'はじめまして！',
      );
      expect(t0.turnIndex, 0);
      expect(t1.turnIndex, 1);

      await expectLater(
        () => repo.appendTurn(
          sessionId: session.id,
          role: 'learner',
          source: 'typed',
          textJp: 'duplicate',
          turnIndex: 0,
        ),
        throwsA(isA<SqliteException>()),
      );

      await repo.updateSessionState(
        sessionId: session.id,
        scenarioCursor: 3,
        summary: 'summary',
      );
      var updated = await repo.getSession(userId: 'u1', lessonId: 'ja_n5_01');
      expect(updated!.scenarioCursor, 3);
      expect(updated.summary, 'summary');

      await repo.resetSession(session.id);
      final turnsAfterReset = await repo.getTurns(session.id);
      expect(turnsAfterReset, isEmpty);
      updated = await repo.getSession(userId: 'u1', lessonId: 'ja_n5_01');
      expect(updated!.scenarioCursor, 0);
      expect(updated.summary, '');
    });
  });

  test('REQ-05a: AuthRepository.logout() deletes TutorTurns and TutorSessions before Users with FK ON',
      () async {
    SharedPreferences.setMockInitialValues({});
    final sessionService = SessionService();
    final db = AppDatabase(NativeDatabase.memory());
    final gateway = FakeAuthGateway();
    final authRepo = AuthRepository(db, sessionService, gateway: gateway);
    final tutorRepo = TutorRepository(db);

    try {
      final user = await authRepo.register(
        email: 'learner@example.com',
        password: 'password123',
        displayName: 'Learner',
        targetLevel: 'N5',
      );
      await db.into(db.lessons).insert(
            LessonsCompanion.insert(
              id: 'ja_n5_01',
              level: 'N5',
              lessonNumber: 1,
              title: 'Bài 1',
            ),
          );

      final tutorSession = await tutorRepo.getOrCreateSession(
        userId: user.id,
        lessonId: 'ja_n5_01',
        learnerSpeaker: 'B',
      );
      await tutorRepo.appendTurn(
        sessionId: tutorSession.id,
        role: 'learner',
        source: 'typed',
        textJp: 'わたしは がくせいです。',
      );

      expect(await db.select(db.tutorSessions).get(), hasLength(1));
      expect(await db.select(db.tutorTurns).get(), hasLength(1));

      await authRepo.logout();

      expect(await db.select(db.tutorTurns).get(), isEmpty);
      expect(await db.select(db.tutorSessions).get(), isEmpty);
      expect(await db.select(db.users).get(), isEmpty);
    } finally {
      await db.close();
    }
  });
}
