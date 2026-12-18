import 'package:drift/drift.dart';

import '../core/db/app_database.dart';

class LessonDetailData {
  final Lesson lesson;
  final List<VocabItem> vocab;
  final List<GrammarPoint> grammar;
  final List<KanjiItem> kanji;
  final List<KaiwaLine> kaiwa;

  const LessonDetailData({
    required this.lesson,
    required this.vocab,
    required this.grammar,
    required this.kanji,
    required this.kaiwa,
  });
}

/// Read-only access to bundled N5/N4 lessons, vocab, grammar, and kanji.
class CurriculumRepository {
  final AppDatabase _db;

  CurriculumRepository(this._db);

  Future<List<Lesson>> getLessonsByLevel(String level) {
    return (_db.select(_db.lessons)
          ..where((l) => l.level.equals(level))
          ..orderBy([(l) => OrderingTerm.asc(l.lessonNumber)]))
        .get();
  }

  Future<List<Lesson>> getAllLessons() {
    return (_db.select(_db.lessons)
          ..orderBy([(l) => OrderingTerm.asc(l.lessonNumber)]))
        .get();
  }

  Future<LessonDetailData?> getLessonDetail(String lessonId) async {
    final lesson = await (_db.select(_db.lessons)
          ..where((l) => l.id.equals(lessonId)))
        .getSingleOrNull();
    if (lesson == null) return null;

    final vocab = await (_db.select(_db.vocabItems)
          ..where((v) => v.lessonId.equals(lessonId)))
        .get();
    final grammar = await (_db.select(_db.grammarPoints)
          ..where((g) => g.lessonId.equals(lessonId)))
        .get();
    final kanji = await (_db.select(_db.kanjiItems)
          ..where((k) => k.lessonId.equals(lessonId)))
        .get();
    final kaiwa = await (_db.select(_db.kaiwaLines)
          ..where((k) => k.lessonId.equals(lessonId))
          ..orderBy([(k) => OrderingTerm.asc(k.lineOrder)]))
        .get();

    return LessonDetailData(
      lesson: lesson,
      vocab: vocab,
      grammar: grammar,
      kanji: kanji,
      kaiwa: kaiwa,
    );
  }
}
