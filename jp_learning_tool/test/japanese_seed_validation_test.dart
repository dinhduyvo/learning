import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jp_learning_tool/core/db/app_database.dart';
import 'package:jp_learning_tool/core/db/seed_loader.dart';
import 'package:jp_learning_tool/core/kanji/kanji_stroke_service.dart';
import 'package:jp_learning_tool/repositories/auth_repository.dart';
import 'package:jp_learning_tool/core/session/session_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_auth_gateway.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('REQ-01: SeedLoader.seedFromAssetIfNeeded seeds 25 N5, 25 N4, 14 B1, 14 B2 lessons',
      () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() => db.close());

    await SeedLoader(db).seedFromAssetIfNeeded();

    final n5 = await (db.select(db.lessons)
          ..where((l) => l.level.equals('N5')))
        .get();
    final n4 = await (db.select(db.lessons)
          ..where((l) => l.level.equals('N4')))
        .get();
    final b1 = await (db.select(db.lessons)
          ..where((l) => l.level.equals('B1')))
        .get();
    final b2 = await (db.select(db.lessons)
          ..where((l) => l.level.equals('B2')))
        .get();

    expect(n5.length, 25);
    expect(n4.length, 25);
    expect(b1.length, 14);
    expect(b2.length, 14);

    for (final key in const [
      'seed_version:ja_n5',
      'seed_version:ja_n4',
      'seed_version:en_b1',
      'seed_version:en_b2',
    ]) {
      final meta = await (db.select(db.appMetadata)
            ..where((m) => m.key.equals(key)))
          .getSingleOrNull();
      expect(meta, isNotNull, reason: 'Missing metadata key $key');
      expect(meta!.value, isNotEmpty);
    }
  });

  test('REQ-02: Upgrade from v5 seed upserts 50 Japanese lessons and preserves LessonProgress',
      () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() => db.close());

    final user = await AuthRepository(
      db,
      SessionService(),
      gateway: FakeAuthGateway(),
    ).register(
      email: 'v5_upgrader@example.com',
      password: 'password123',
      displayName: 'V5 User',
      targetLevel: 'N5',
    );

    await db.into(db.lessons).insert(
          LessonsCompanion.insert(
            id: 'n5_01',
            language: const Value('ja'),
            level: 'N5',
            lessonNumber: 1,
            title: 'Old N5 Title',
          ),
        );
    await db.into(db.lessons).insert(
          LessonsCompanion.insert(
            id: 'n4_26',
            language: const Value('ja'),
            level: 'N4',
            lessonNumber: 26,
            title: 'Old N4 Title',
          ),
        );
    await db.into(db.lessonProgress).insert(
          LessonProgressCompanion.insert(
            id: 'prog_n5_01',
            userId: user.id,
            lessonId: 'n5_01',
            status: const Value('completed'),
            quizScore: const Value(92),
            kaiwaDone: const Value(true),
          ),
        );
    await db.into(db.lessonProgress).insert(
          LessonProgressCompanion.insert(
            id: 'prog_n4_26',
            userId: user.id,
            lessonId: 'n4_26',
            status: const Value('in_progress'),
            quizScore: const Value(75),
          ),
        );
    await db.into(db.appMetadata).insert(
          AppMetadataCompanion.insert(key: 'seed_version', value: '5'),
        );

    await SeedLoader(db).seedFromAssetIfNeeded();

    final n5 = await (db.select(db.lessons)
          ..where((l) => l.level.equals('N5')))
        .get();
    final n4 = await (db.select(db.lessons)
          ..where((l) => l.level.equals('N4')))
        .get();
    expect(n5.length, 25);
    expect(n4.length, 25);

    final p1 = await (db.select(db.lessonProgress)
          ..where((p) => p.id.equals('prog_n5_01')))
        .getSingle();
    expect(p1.status, 'completed');
    expect(p1.quizScore, 92);
    expect(p1.kaiwaDone, isTrue);

    final p2 = await (db.select(db.lessonProgress)
          ..where((p) => p.id.equals('prog_n4_26')))
        .getSingle();
    expect(p2.status, 'in_progress');
    expect(p2.quizScore, 75);

    final n5Meta = await (db.select(db.appMetadata)
          ..where((m) => m.key.equals('seed_version:ja_n5')))
        .getSingleOrNull();
    final n4Meta = await (db.select(db.appMetadata)
          ..where((m) => m.key.equals('seed_version:ja_n4')))
        .getSingleOrNull();
    expect(n5Meta, isNotNull);
    expect(n4Meta, isNotNull);
  });

  test('REQ-03: N5/N4 seeds meet Minna quantities, unique IDs, and 100% KanjiVG stroke coverage',
      () async {
    final n5Json = jsonDecode(
      await File('assets/data/curriculum_ja_n5.json').readAsString(),
    ) as Map<String, dynamic>;
    final n4Json = jsonDecode(
      await File('assets/data/curriculum_ja_n4.json').readAsString(),
    ) as Map<String, dynamic>;

    final n5Lessons = n5Json['lessons'] as List<dynamic>;
    final n4Lessons = n4Json['lessons'] as List<dynamic>;
    expect(n5Lessons.length, 25);
    expect(n4Lessons.length, 25);

    await KanjiStrokeService.instance.ensureLoaded();

    final seenIds = <String>{};
    var totalN5Kanji = 0;
    var totalN4Kanji = 0;

    void validateLessons(List<dynamic> lessons, {required bool isN5}) {
      for (final raw in lessons) {
        final lesson = raw as Map<String, dynamic>;
        final lid = lesson['id'] as String;
        expect(seenIds.add(lid), isTrue, reason: 'Duplicate lesson id $lid');

        final vocab = lesson['vocab'] as List<dynamic>;
        expect(vocab.length, inInclusiveRange(35, 55), reason: '$lid vocab');
        for (final rawV in vocab) {
          final v = rawV as Map<String, dynamic>;
          final vid = v['id'] as String;
          expect(seenIds.add(vid), isTrue, reason: 'Duplicate vocab id $vid');
          expect((v['word'] as String).trim(), isNotEmpty);
          expect((v['reading'] as String).trim(), isNotEmpty);
          expect((v['meaning'] as String).trim(), isNotEmpty);
          expect((v['exampleJp'] as String).trim(), isNotEmpty);
          expect((v['exampleVi'] as String).trim(), isNotEmpty);
        }

        final grammar = lesson['grammar'] as List<dynamic>;
        expect(grammar.length, inInclusiveRange(5, 7), reason: '$lid grammar');
        for (final rawG in grammar) {
          final g = rawG as Map<String, dynamic>;
          final gid = g['id'] as String;
          expect(seenIds.add(gid), isTrue, reason: 'Duplicate grammar id $gid');
          expect((g['pattern'] as String).trim(), isNotEmpty);
          expect((g['explanation'] as String).trim(), isNotEmpty);
          expect((g['exampleJp'] as String).trim(), isNotEmpty);
          expect((g['exampleVi'] as String).trim(), isNotEmpty);
        }

        final kanji = lesson['kanji'] as List<dynamic>;
        expect(
          kanji.length,
          inInclusiveRange(isN5 ? 4 : 7, isN5 ? 5 : 9),
          reason: '$lid kanji',
        );
        if (isN5) {
          totalN5Kanji += kanji.length;
        } else {
          totalN4Kanji += kanji.length;
        }

        for (final rawK in kanji) {
          final k = rawK as Map<String, dynamic>;
          final kid = k['id'] as String;
          expect(seenIds.add(kid), isTrue, reason: 'Duplicate kanji id $kid');
          final ch = k['character'] as String;
          expect(ch.runes.length, 1, reason: '$kid character $ch');
          expect((k['meaning'] as String).trim(), isNotEmpty);
          expect(k['strokes'] as int, greaterThan(0));

          final strokes = KanjiStrokeService.instance.getStrokes(ch);
          expect(
            strokes,
            isNotNull,
            reason: 'Missing KanjiVG strokes for $ch ($kid)',
          );
          expect(
            strokes!,
            isNotEmpty,
            reason: 'Empty KanjiVG strokes for $ch ($kid)',
          );
          for (final stroke in strokes) {
            expect(stroke, isNotEmpty);
            for (final pt in stroke) {
              expect(pt.dx, inInclusiveRange(0.0, 1.0));
              expect(pt.dy, inInclusiveRange(0.0, 1.0));
            }
          }
        }
      }
    }

    validateLessons(n5Lessons, isN5: true);
    validateLessons(n4Lessons, isN5: false);

    expect(totalN5Kanji, inInclusiveRange(100, 125));
    expect(totalN4Kanji, inInclusiveRange(180, 225));
  });
}
