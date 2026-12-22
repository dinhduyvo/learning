import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Users,
    Lessons,
    VocabItems,
    GrammarPoints,
    KanjiItems,
    KaiwaLines,
    ReadingPassages,
    ReadingQuestions,
    LessonProgress,
    SrsCards,
    AppMetadata,
    ItemMastery,
    UserGameStats,
    TutorSessions,
    TutorTurns,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Opens the persistent SQLite database on Android/iOS.
  factory AppDatabase.open() => AppDatabase(_openConnection());

  @override
  int get schemaVersion => 8;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(kaiwaLines);
          }
          if (from < 3) {
            await m.createTable(itemMastery);
            await m.addColumn(lessonProgress, lessonProgress.kaiwaDone);
          } else if (from < 4) {
            await m.addColumn(itemMastery, itemMastery.isFavorite);
          }
          if (from < 5) {
            await m.addColumn(lessons, lessons.language);
            await m.addColumn(lessonProgress, lessonProgress.readingDone);
            await m.createTable(readingPassages);
            await m.createTable(readingQuestions);
          }
          if (from < 6) {
            // Clean cutover: drop child tables before Users to respect foreign keys,
            // then recreate all 4 user-owned tables with v6 sync columns.
            await m.deleteTable(itemMastery.actualTableName);
            await m.deleteTable(srsCards.actualTableName);
            await m.deleteTable(lessonProgress.actualTableName);
            await m.deleteTable(users.actualTableName);
            await m.createTable(users);
            await m.createTable(lessonProgress);
            await m.createTable(srsCards);
            await m.createTable(itemMastery);
          }
          if (from < 7) {
            await m.createTable(userGameStats);
          }
          if (from < 8) {
            await m.createTable(tutorSessions);
            await m.createTable(tutorTurns);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'jp_learning_tool.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
