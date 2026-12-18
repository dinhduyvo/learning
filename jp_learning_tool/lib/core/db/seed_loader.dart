import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'app_database.dart';

/// Loads bundled curriculum JSON into the local Drift database when seed version changes.
class SeedLoader {
  static const _seedVersionKey = 'seed_version';
  static const defaultAssetPaths = [
    'assets/data/curriculum_ja_n5.json',
    'assets/data/curriculum_ja_n4.json',
    'assets/data/curriculum_en_b1.json',
    'assets/data/curriculum_en_b2.json',
  ];
  static const _assetVersionKeys = <String, String>{
    'assets/data/curriculum_ja_n5.json': 'seed_version:ja_n5',
    'assets/data/curriculum_ja_n4.json': 'seed_version:ja_n4',
    'assets/data/curriculum_en_b1.json': 'seed_version:en_b1',
    'assets/data/curriculum_en_b2.json': 'seed_version:en_b2',
  };

  final AppDatabase _db;

  SeedLoader(this._db);

  Future<void> seedFromAssetIfNeeded({
    List<String> assetPaths = defaultAssetPaths,
  }) async {
    final keyedJsons = <String, String>{};
    for (final path in assetPaths) {
      final versionKey = _assetVersionKeys[path] ?? 'seed_version:$path';
      keyedJsons[versionKey] = await rootBundle.loadString(path);
    }
    await seedFromJsonStrings(keyedJsons);
  }

  Future<void> seedFromJsonString(String jsonString) async {
    await seedFromJsonStrings({_seedVersionKey: jsonString});
  }

  Future<void> seedFromJsonStrings(Map<String, String> keyedJsons) async {
    final pending = <String, Map<String, dynamic>>{};

    for (final entry in keyedJsons.entries) {
      final data = jsonDecode(entry.value) as Map<String, dynamic>;
      final version = data['version']?.toString() ?? '1';

      final existingMeta = await (_db.select(_db.appMetadata)
            ..where((t) => t.key.equals(entry.key)))
          .getSingleOrNull();

      if (existingMeta != null && existingMeta.value == version) {
        continue;
      }
      pending[entry.key] = data;
    }

    if (pending.isEmpty) {
      return;
    }

    await _db.transaction(() async {
      for (final entry in pending.entries) {
        await _upsertSeedData(entry.key, entry.value);
      }
    });
  }

  Future<void> _upsertSeedData(
    String versionKey,
    Map<String, dynamic> data,
  ) async {
    final version = data['version']?.toString() ?? '1';
    final lessonsJson = (data['lessons'] as List<dynamic>? ?? const []);

    for (final rawLesson in lessonsJson) {
        final lesson = rawLesson as Map<String, dynamic>;
        final lessonId = lesson['id'] as String;

        await _db.into(_db.lessons).insertOnConflictUpdate(
              LessonsCompanion.insert(
                id: lessonId,
                language: Value((lesson['language'] as String?) ?? 'ja'),
                level: lesson['level'] as String,
                lessonNumber: lesson['lessonNumber'] as int,
                title: lesson['title'] as String,
                description: Value((lesson['description'] as String?) ?? ''),
              ),
            );

        for (final rawVocab in (lesson['vocab'] as List<dynamic>? ?? const [])) {
          final v = rawVocab as Map<String, dynamic>;
          await _db.into(_db.vocabItems).insertOnConflictUpdate(
                VocabItemsCompanion.insert(
                  id: v['id'] as String,
                  lessonId: lessonId,
                  word: v['word'] as String,
                  reading: v['reading'] as String,
                  meaning: v['meaning'] as String,
                  partOfSpeech: Value((v['partOfSpeech'] as String?) ?? ''),
                  exampleJp: Value((v['exampleJp'] as String?) ?? ''),
                  exampleVi: Value((v['exampleVi'] as String?) ?? ''),
                ),
              );
        }

        for (final rawGrammar
            in (lesson['grammar'] as List<dynamic>? ?? const [])) {
          final g = rawGrammar as Map<String, dynamic>;
          await _db.into(_db.grammarPoints).insertOnConflictUpdate(
                GrammarPointsCompanion.insert(
                  id: g['id'] as String,
                  lessonId: lessonId,
                  pattern: g['pattern'] as String,
                  explanation: g['explanation'] as String,
                  exampleJp: Value((g['exampleJp'] as String?) ?? ''),
                  exampleVi: Value((g['exampleVi'] as String?) ?? ''),
                ),
              );
        }

        for (final rawKanji in (lesson['kanji'] as List<dynamic>? ?? const [])) {
          final k = rawKanji as Map<String, dynamic>;
          await _db.into(_db.kanjiItems).insertOnConflictUpdate(
                KanjiItemsCompanion.insert(
                  id: k['id'] as String,
                  lessonId: lessonId,
                  character: k['character'] as String,
                  onyomi: Value((k['onyomi'] as String?) ?? ''),
                  kunyomi: Value((k['kunyomi'] as String?) ?? ''),
                  meaning: k['meaning'] as String,
                  strokes: Value((k['strokes'] as int?) ?? 0),
                ),
              );
        }

        for (final rawKaiwa in (lesson['kaiwa'] as List<dynamic>? ?? const [])) {
          final kw = rawKaiwa as Map<String, dynamic>;
          await _db.into(_db.kaiwaLines).insertOnConflictUpdate(
                KaiwaLinesCompanion.insert(
                  id: kw['id'] as String,
                  lessonId: lessonId,
                  lineOrder: kw['lineOrder'] as int,
                  speakerName: kw['speakerName'] as String,
                  speakerGender: kw['speakerGender'] as String,
                  textJp: kw['textJp'] as String,
                  reading: Value((kw['reading'] as String?) ?? ''),
                  meaningVi: kw['meaningVi'] as String,
                ),
              );
        }

        final reading = lesson['reading'] as Map<String, dynamic>?;
        if (reading != null) {
          final passageId =
              (reading['id'] as String?) ?? '${lessonId}_reading';
          await _db.into(_db.readingPassages).insertOnConflictUpdate(
                ReadingPassagesCompanion.insert(
                  id: passageId,
                  lessonId: lessonId,
                  title: reading['title'] as String,
                  content: reading['passage'] as String,
                  translationVi:
                      Value((reading['translationVi'] as String?) ?? ''),
                ),
              );

          final questions =
              (reading['questions'] as List<dynamic>? ?? const []);
          for (var i = 0; i < questions.length; i++) {
            final q = questions[i] as Map<String, dynamic>;
            await _db.into(_db.readingQuestions).insertOnConflictUpdate(
                  ReadingQuestionsCompanion.insert(
                    id: q['id'] as String,
                    passageId: passageId,
                    questionOrder: (q['questionOrder'] as int?) ?? (i + 1),
                    question: q['question'] as String,
                    optionsJson: jsonEncode(q['options'] as List<dynamic>),
                    correctIndex: q['correctIndex'] as int,
                    explanationVi:
                        Value((q['explanationVi'] as String?) ?? ''),
                  ),
                );
          }
        }
      }

    await _db.into(_db.appMetadata).insertOnConflictUpdate(
          AppMetadataCompanion.insert(
            key: versionKey,
            value: version,
          ),
        );
  }
}
