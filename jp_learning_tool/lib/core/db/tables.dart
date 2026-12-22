import 'package:drift/drift.dart';

/// Local user profile cache (synced with Supabase `profiles`).
class Users extends Table {
  TextColumn get id => text()();
  TextColumn get email => text().unique()();
  TextColumn get displayName => text()();
  TextColumn get targetLevel => text().withDefault(const Constant('N5'))();
  BoolColumn get needsOnboarding => boolean().withDefault(const Constant(true))();
  TextColumn get themeMode => text().withDefault(const Constant('system'))();
  BoolColumn get showReading => boolean().withDefault(const Constant(true))();
  BoolColumn get showMeaningVi => boolean().withDefault(const Constant(true))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  BoolColumn get isDirty => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// Curriculum lessons covering Japanese (N5/N4) and English (B1/B2).
class Lessons extends Table {
  TextColumn get id => text()();
  TextColumn get language => text().withDefault(const Constant('ja'))(); // 'ja' | 'en'
  TextColumn get level => text()(); // 'N5' | 'N4' | 'B1' | 'B2'
  IntColumn get lessonNumber => integer()();
  TextColumn get title => text()();
  TextColumn get description => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Vocabulary entries belonging to a lesson.
class VocabItems extends Table {
  TextColumn get id => text()();
  TextColumn get lessonId => text().references(Lessons, #id)();
  TextColumn get word => text()();
  TextColumn get reading => text()();
  TextColumn get meaning => text()();
  TextColumn get partOfSpeech => text().withDefault(const Constant(''))();
  TextColumn get exampleJp => text().withDefault(const Constant(''))();
  TextColumn get exampleVi => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Grammar patterns belonging to a lesson.
class GrammarPoints extends Table {
  TextColumn get id => text()();
  TextColumn get lessonId => text().references(Lessons, #id)();
  TextColumn get pattern => text()();
  TextColumn get explanation => text()();
  TextColumn get exampleJp => text().withDefault(const Constant(''))();
  TextColumn get exampleVi => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Kanji characters introduced in a lesson.
class KanjiItems extends Table {
  TextColumn get id => text()();
  TextColumn get lessonId => text().references(Lessons, #id)();
  TextColumn get character => text()();
  TextColumn get onyomi => text().withDefault(const Constant(''))();
  TextColumn get kunyomi => text().withDefault(const Constant(''))();
  TextColumn get meaning => text()();
  IntColumn get strokes => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Per-user progress for each lesson.
class LessonProgress extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().references(Users, #id)();
  TextColumn get lessonId => text().references(Lessons, #id)();
  TextColumn get status =>
      text().withDefault(const Constant('not_started'))(); // not_started | in_progress | completed
  IntColumn get quizScore => integer().nullable()();
  BoolColumn get kaiwaDone => boolean().withDefault(const Constant(false))();
  BoolColumn get readingDone => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  BoolColumn get isDirty => boolean().withDefault(const Constant(false))();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
        {userId, lessonId},
      ];
}

/// Spaced repetition review state per user and study item.
class SrsCards extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().references(Users, #id)();
  TextColumn get itemType => text()(); // 'vocab' | 'grammar' | 'kanji'
  TextColumn get itemId => text()();
  RealColumn get easeFactor => real().withDefault(const Constant(2.5))();
  IntColumn get intervalDays => integer().withDefault(const Constant(0))();
  IntColumn get repetitions => integer().withDefault(const Constant(0))();
  DateTimeColumn get nextReviewAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  BoolColumn get isDirty => boolean().withDefault(const Constant(false))();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
        {userId, itemType, itemId},
      ];
}

/// Key-value metadata (e.g., seed_version).
class AppMetadata extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// Kaiwa dialogue lines belonging to a lesson.
class KaiwaLines extends Table {
  TextColumn get id => text()();
  TextColumn get lessonId => text().references(Lessons, #id)();
  IntColumn get lineOrder => integer()();
  TextColumn get speakerName => text()();
  TextColumn get speakerGender => text()(); // 'male' | 'female'
  TextColumn get textJp => text()();
  TextColumn get reading => text().withDefault(const Constant(''))();
  TextColumn get meaningVi => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Per-user manual completion state for vocab, grammar, and kanji items.
class ItemMastery extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().references(Users, #id)();
  TextColumn get itemType => text()(); // 'vocab' | 'grammar' | 'kanji'
  TextColumn get itemId => text()();
  BoolColumn get isDone => boolean().withDefault(const Constant(false))();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  BoolColumn get isDirty => boolean().withDefault(const Constant(false))();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
        {userId, itemType, itemId},
      ];
}

/// Reading comprehension passages belonging to a lesson (e.g., English CEFR courses).
class ReadingPassages extends Table {
  TextColumn get id => text()();
  TextColumn get lessonId => text().references(Lessons, #id)();
  TextColumn get title => text()();
  TextColumn get content => text()();
  TextColumn get translationVi => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Multiple-choice comprehension questions for a [ReadingPassages] entry.
class ReadingQuestions extends Table {
  TextColumn get id => text()();
  TextColumn get passageId => text().references(ReadingPassages, #id)();
  IntColumn get questionOrder => integer()();
  TextColumn get question => text()();
  TextColumn get optionsJson => text()();
  IntColumn get correctIndex => integer()();
  TextColumn get explanationVi => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Per-user game stats (XP, daily streak, daily quest tracking).
class UserGameStats extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().references(Users, #id)();
  IntColumn get xp => integer().withDefault(const Constant(0))();
  IntColumn get currentStreak => integer().withDefault(const Constant(0))();
  IntColumn get longestStreak => integer().withDefault(const Constant(0))();
  TextColumn get lastPlayedDate => text().nullable()();
  TextColumn get dailyQuestDate => text().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  BoolColumn get isDirty => boolean().withDefault(const Constant(false))();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
        {userId},
      ];
}

/// Local-only AI tutor conversation session per (user, lesson). Never synced (INV-5).
class TutorSessions extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().references(Users, #id)();
  TextColumn get lessonId => text().references(Lessons, #id)();
  TextColumn get learnerSpeaker => text()();
  IntColumn get scenarioCursor => integer().withDefault(const Constant(0))();
  TextColumn get summary => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
        {userId, lessonId},
      ];
}

/// Local-only AI tutor conversation turn belonging to a [TutorSessions] row.
class TutorTurns extends Table {
  TextColumn get id => text()();
  TextColumn get sessionId => text().references(TutorSessions, #id)();
  IntColumn get turnIndex => integer()();
  TextColumn get role => text()(); // 'learner' | 'tutor'
  TextColumn get source =>
      text()(); // 'stt_sensevoice' | 'stt_os' | 'typed' | 'lookup' | 'script' | 'ai' | 'error'
  TextColumn get textJp => text()();
  TextColumn get reading => text().withDefault(const Constant(''))();
  TextColumn get translationVi => text().withDefault(const Constant(''))();
  TextColumn get correctionsJson => text().withDefault(const Constant('[]'))();
  IntColumn get inputTokens => integer().nullable()();
  IntColumn get outputTokens => integer().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
        {sessionId, turnIndex},
      ];
}
