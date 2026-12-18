import 'package:drift/drift.dart';

import '../core/db/app_database.dart';
import '../core/widgets/furigana_text.dart';

class LessonDetailData {
  final Lesson lesson;
  final List<VocabItem> vocab;
  final List<GrammarPoint> grammar;
  final List<KanjiItem> kanji;
  final List<KaiwaLine> kaiwa;
  final ReadingPassage? readingPassage;
  final List<ReadingQuestion> readingQuestions;

  const LessonDetailData({
    required this.lesson,
    required this.vocab,
    required this.grammar,
    required this.kanji,
    required this.kaiwa,
    this.readingPassage,
    this.readingQuestions = const [],
  });
}

/// Read-only access to bundled Japanese (N5/N4) and English (B1/B2) curriculum data.
class CurriculumRepository {
  final AppDatabase _db;
  Map<String, String>? _cachedVocabReadingMap;

  CurriculumRepository(this._db);

  /// Returns a cached map of Kanji vocabulary words to their kana readings.
  Future<Map<String, String>> getVocabReadingMap() async {
    if (_cachedVocabReadingMap != null) return _cachedVocabReadingMap!;
    final items = await _db.select(_db.vocabItems).get();
    final map = <String, String>{};
    for (final v in items) {
      if (v.reading.isNotEmpty && FuriganaText.containsKanji(v.word)) {
        map.putIfAbsent(v.word, () => v.reading);
      }
    }
    _cachedVocabReadingMap = Map.unmodifiable(map);
    return _cachedVocabReadingMap!;
  }

  Future<List<VocabItem>> findVocabExamplesForKanji(
    String character, {
    int limit = 5,
  }) {
    if (character.isEmpty) return Future.value(const []);
    return (_db.select(_db.vocabItems)
          ..where((v) =>
              v.word.contains(character) | v.exampleJp.contains(character))
          ..limit(limit))
        .get();
  }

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
    final readingPassage = await (_db.select(_db.readingPassages)
          ..where((r) => r.lessonId.equals(lessonId)))
        .getSingleOrNull();
    final readingQuestions = readingPassage == null
        ? const <ReadingQuestion>[]
        : await (_db.select(_db.readingQuestions)
              ..where((q) => q.passageId.equals(readingPassage.id))
              ..orderBy([(q) => OrderingTerm.asc(q.questionOrder)]))
            .get();

    return LessonDetailData(
      lesson: lesson,
      vocab: vocab,
      grammar: grammar,
      kanji: kanji,
      kaiwa: kaiwa,
      readingPassage: readingPassage,
      readingQuestions: readingQuestions,
    );
  }
}
