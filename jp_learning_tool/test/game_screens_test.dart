import 'dart:math';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jp_learning_tool/core/db/app_database.dart';
import 'package:jp_learning_tool/core/settings/display_settings.dart';
import 'package:jp_learning_tool/features/games/game_hub_sheet.dart';
import 'package:jp_learning_tool/features/games/match_pairs_screen.dart';
import 'package:jp_learning_tool/features/games/speed_blitz_screen.dart';
import 'package:jp_learning_tool/repositories/game_repository.dart';
import 'package:material_ui/material_ui.dart';

Future<AppDatabase> _createSeededGameDb() async {
  final db = AppDatabase(NativeDatabase.memory());
  await db.into(db.users).insert(
        UsersCompanion.insert(
          id: 'user-1',
          email: 'test@example.com',
          displayName: 'Tester',
        ),
      );

  await db.into(db.lessons).insert(
        LessonsCompanion.insert(
          id: 'ja-n5-1',
          language: const Value('ja'),
          level: 'N5',
          lessonNumber: 1,
          title: 'N5 L1',
        ),
      );
  await db.into(db.lessons).insert(
        LessonsCompanion.insert(
          id: 'en-b1-1',
          language: const Value('en'),
          level: 'B1',
          lessonNumber: 1,
          title: 'B1 L1',
        ),
      );

  await db.into(db.vocabItems).insert(
        VocabItemsCompanion.insert(
          id: 'v1',
          lessonId: 'ja-n5-1',
          word: 'ねこ',
          reading: 'ねこ',
          meaning: 'con mèo',
        ),
      );
  await db.into(db.vocabItems).insert(
        VocabItemsCompanion.insert(
          id: 'v2',
          lessonId: 'ja-n5-1',
          word: 'いぬ',
          reading: 'いぬ',
          meaning: 'con chó',
        ),
      );
  await db.into(db.vocabItems).insert(
        VocabItemsCompanion.insert(
          id: 'v3',
          lessonId: 'ja-n5-1',
          word: 'みず',
          reading: 'みず',
          meaning: 'nước',
        ),
      );
  await db.into(db.vocabItems).insert(
        VocabItemsCompanion.insert(
          id: 'v4',
          lessonId: 'ja-n5-1',
          word: 'ほん',
          reading: 'ほん',
          meaning: 'sách',
        ),
      );

  await db.into(db.vocabItems).insert(
        VocabItemsCompanion.insert(
          id: 've1',
          lessonId: 'en-b1-1',
          word: 'resilient',
          reading: '',
          meaning: 'kiên cường',
        ),
      );
  await db.into(db.vocabItems).insert(
        VocabItemsCompanion.insert(
          id: 've2',
          lessonId: 'en-b1-1',
          word: 'adapt',
          reading: '',
          meaning: 'thích nghi',
        ),
      );

  return db;
}

void main() {
  testWidgets('MatchPairsScreen completes round, awards XP, and handles exit',
      (tester) async {
    final db = await _createSeededGameDb();
    addTearDown(db.close);
    final repo = GameRepository(db, random: Random(1));

    await tester.pumpWidget(
      MaterialApp(
        home: MatchPairsScreen(
          userId: 'user-1',
          language: 'en',
          level: 'B1',
          gameRepository: repo,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('resilient'), findsOneWidget);
    expect(find.text('kiên cường'), findsOneWidget);

    // REQ-05: Tapping close mid-game opens confirmation dialog without awarding XP
    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();
    expect(find.text('Thoát trò chơi?'), findsOneWidget);

    // Cancel exit and finish matching pairs
    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('resilient'));
    await tester.tap(find.text('kiên cường'));
    await tester.pump();

    await tester.tap(find.text('adapt'));
    await tester.tap(find.text('thích nghi'));
    await tester.pumpAndSettle();

    expect(find.text('Hoàn thành Ghép cặp!'), findsOneWidget);
    final stats = await repo.getStats('user-1');
    expect(stats?.xp, greaterThan(0));
  });

  testWidgets('SpeedBlitzScreen plays through questions and awards XP',
      (tester) async {
    final db = await _createSeededGameDb();
    addTearDown(db.close);
    final repo = GameRepository(db, random: Random(2));

    await tester.pumpWidget(
      MaterialApp(
        home: SpeedBlitzScreen(
          userId: 'user-1',
          language: 'en',
          level: 'B1',
          isDailyQuest: true,
          gameRepository: repo,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Answer both B1 questions
    await tester.tap(find.text('kiên cường'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    await tester.tap(find.text('thích nghi'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('Hoàn thành Speed Blitz!'), findsOneWidget);
    final stats = await repo.getStats('user-1');
    expect(stats?.currentStreak, 1);
    expect(stats?.xp, greaterThanOrEqualTo(10));
  });

  testWidgets('REQ-03: GameHubSheet hides Kanji option on English courses',
      (tester) async {
    final db = await _createSeededGameDb();
    addTearDown(db.close);
    final repo = GameRepository(db);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GameHubSheet(
            userId: 'user-1',
            language: 'en',
            level: 'B1',
            gameRepository: repo,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ghép cặp (Match Pairs)'), findsOneWidget);
    expect(find.text('Speed Blitz (60s)'), findsOneWidget);
    expect(find.text('Kanji'), findsNothing);
  });

  testWidgets('Game screens show display toggle and hide/show reading',
      (tester) async {
    final db = await _createSeededGameDb();
    addTearDown(db.close);
    final repo = GameRepository(db, random: Random(3));
    final settings = DisplaySettingsController();

    await tester.pumpWidget(
      DisplaySettingsScope(
        controller: settings,
        child: MaterialApp(
          home: MatchPairsScreen(
            userId: 'user-1',
            language: 'ja',
            level: 'N5',
            gameRepository: repo,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Ẩn/Hiện phiên âm'), findsOneWidget);
    expect(find.text('ねこ'), findsWidgets);

    await tester.tap(find.byTooltip('Ẩn/Hiện phiên âm'));
    await tester.pumpAndSettle();
    expect(settings.showReading, isFalse);
  });

  testWidgets(
      'MatchPairsScreen celebrates new record and encourages when slower',
      (tester) async {
    final db = await _createSeededGameDb();
    addTearDown(db.close);
    final repo = GameRepository(db, random: Random(1));

    // Pre-seed a faster 10s record for en-b1-1
    await repo.recordBestTimeSeconds(
      userId: 'user-1',
      gameType: 'match_pairs',
      level: 'B1',
      lessonId: 'en-b1-1',
      elapsedSeconds: 10,
    );

    // Run 1: takes 15s (slower than 10s) -> encouragement message
    await tester.pumpWidget(
      MaterialApp(
        home: MatchPairsScreen(
          userId: 'user-1',
          language: 'en',
          level: 'B1',
          lessonId: 'en-b1-1',
          gameRepository: repo,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.pump(const Duration(seconds: 15));
    await tester.tap(find.text('resilient'));
    await tester.tap(find.text('kiên cường'));
    await tester.pump();
    await tester.tap(find.text('adapt'));
    await tester.tap(find.text('thích nghi'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Cố lên! Kỷ lục hiện tại là 10s'), findsOneWidget);

    // Run 2: replay and finish in 2s (faster than 10s) -> new record!
    await tester.tap(find.text('Chơi lại'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text('resilient'));
    await tester.tap(find.text('kiên cường'));
    await tester.pump();
    await tester.tap(find.text('adapt'));
    await tester.tap(find.text('thích nghi'));
    await tester.pumpAndSettle();

    expect(find.text('Kỷ lục mới! 🎉'), findsOneWidget);
    expect(find.textContaining('Chúc mừng kỷ lục mới: 2s'), findsOneWidget);
  });
}
