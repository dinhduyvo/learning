import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/db/app_database.dart';

/// Supported item categories for review mini-games.
enum GameItemType { vocab, kanji }

/// Normalized study item used by Match Pairs and Speed Blitz.
class GameDeckItem {
  final String id;
  final GameItemType type;
  final String prompt;
  final String reading;
  final String meaning;
  final String language;
  final String level;
  final String lessonId;
  final bool isDue;

  const GameDeckItem({
    required this.id,
    required this.type,
    required this.prompt,
    required this.reading,
    required this.meaning,
    required this.language,
    required this.level,
    required this.lessonId,
    this.isDue = false,
  });
}

/// Single 4-choice (or capped) question for Speed Blitz.
class SpeedBlitzQuestion {
  final GameDeckItem target;
  final List<String> options;
  final int correctIndex;

  const SpeedBlitzQuestion({
    required this.target,
    required this.options,
    required this.correctIndex,
  });
}

/// Outcome of comparing a completed round's elapsed time against the saved best.
class BestTimeResult {
  final int elapsedSeconds;
  final int? previousBestSeconds;
  final int bestSeconds;
  final bool isFirstRecord;
  final bool isNewRecord;

  const BestTimeResult({
    required this.elapsedSeconds,
    required this.previousBestSeconds,
    required this.bestSeconds,
    required this.isFirstRecord,
    required this.isNewRecord,
  });

  /// Formats a user-facing celebration or encouragement message.
  String toFeedbackLine() {
    if (isNewRecord && previousBestSeconds != null) {
      return 'Chúc mừng kỷ lục mới: ${elapsedSeconds}s (kỷ lục cũ ${previousBestSeconds}s)!';
    }
    if (isFirstRecord) {
      return 'Đã lưu kỷ lục đầu tiên: ${elapsedSeconds}s';
    }
    return 'Cố lên! Kỷ lục hiện tại là ${bestSeconds}s — hãy thử lại để phá kỷ lục nhé!';
  }
}

/// Manages Daily Quest deck generation, distractor fallback, XP, and daily streaks.
///
/// Keeps `SrsCards` strictly read-only: due cards are prioritized in Daily Quest
/// decks without mutating SM-2 intervals or ease factors.
class GameRepository {
  final AppDatabase _db;
  final Uuid _uuid = const Uuid();
  final DateTime Function() _nowProvider;
  final Random _random;
  VoidCallback? onDataMutated;

  GameRepository(
    this._db, {
    this.onDataMutated,
    DateTime Function()? nowProvider,
    Random? random,
  })  : _nowProvider = nowProvider ?? DateTime.now,
        _random = random ?? Random();

  /// Formats a local [DateTime] as `yyyy-MM-dd`.
  static String formatLocalDate(DateTime dt) {
    final local = dt.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Returns the current [UserGameStat] row for [userId], or `null` if none exists.
  Future<UserGameStat?> getStats(String userId) {
    return (_db.select(_db.userGameStats)
          ..where((t) => t.userId.equals(userId) & t.deletedAt.isNull()))
        .getSingleOrNull();
  }

  /// Returns `true` if [stats] reflects a completed Daily Quest for today's local date.
  bool isDailyQuestCompletedToday(UserGameStat? stats) {
    if (stats == null) return false;
    return stats.dailyQuestDate == formatLocalDate(_nowProvider());
  }

  String _bestTimeKey({
    required String userId,
    required String gameType,
    required String level,
    String? lessonId,
    GameItemType? itemType,
  }) {
    final scope = lessonId != null ? 'lesson_$lessonId' : 'level_$level';
    final kind = itemType?.name ?? 'all';
    return 'game_best_time:$userId:$gameType:$scope:$kind';
  }

  /// Returns the fastest recorded completion time (in seconds) for this game & scope.
  Future<int?> getBestTimeSeconds({
    required String userId,
    required String gameType,
    required String level,
    String? lessonId,
    GameItemType? itemType,
  }) async {
    final key = _bestTimeKey(
      userId: userId,
      gameType: gameType,
      level: level,
      lessonId: lessonId,
      itemType: itemType,
    );
    final row = await (_db.select(_db.appMetadata)
          ..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    if (row == null) return null;
    return int.tryParse(row.value);
  }

  /// Compares [elapsedSeconds] against the saved best time for this game & scope,
  /// saving it when it is the first or a strictly faster completion.
  Future<BestTimeResult> recordBestTimeSeconds({
    required String userId,
    required String gameType,
    required String level,
    String? lessonId,
    GameItemType? itemType,
    required int elapsedSeconds,
  }) async {
    final safeElapsed = max(0, elapsedSeconds);
    final key = _bestTimeKey(
      userId: userId,
      gameType: gameType,
      level: level,
      lessonId: lessonId,
      itemType: itemType,
    );
    final previousBest = await getBestTimeSeconds(
      userId: userId,
      gameType: gameType,
      level: level,
      lessonId: lessonId,
      itemType: itemType,
    );

    if (previousBest == null) {
      await _db.into(_db.appMetadata).insertOnConflictUpdate(
            AppMetadataCompanion.insert(
              key: key,
              value: safeElapsed.toString(),
            ),
          );
      return BestTimeResult(
        elapsedSeconds: safeElapsed,
        previousBestSeconds: null,
        bestSeconds: safeElapsed,
        isFirstRecord: true,
        isNewRecord: false,
      );
    }

    if (safeElapsed < previousBest) {
      await _db.into(_db.appMetadata).insertOnConflictUpdate(
            AppMetadataCompanion.insert(
              key: key,
              value: safeElapsed.toString(),
            ),
          );
      return BestTimeResult(
        elapsedSeconds: safeElapsed,
        previousBestSeconds: previousBest,
        bestSeconds: safeElapsed,
        isFirstRecord: false,
        isNewRecord: true,
      );
    }

    return BestTimeResult(
      elapsedSeconds: safeElapsed,
      previousBestSeconds: previousBest,
      bestSeconds: previousBest,
      isFirstRecord: false,
      isNewRecord: false,
    );
  }

  /// Records a completed game round, updating XP and (for Daily Quests) streak.
  Future<UserGameStat> recordGameResult({
    required String userId,
    required int earnedXp,
    required bool isDailyQuest,
  }) async {
    final now = _nowProvider();
    final todayStr = formatLocalDate(now);
    final yesterdayStr = formatLocalDate(
      DateTime(now.year, now.month, now.day - 1),
    );
    final safeXp = max(0, earnedXp);

    final existing = await (_db.select(_db.userGameStats)
          ..where((t) => t.userId.equals(userId)))
        .getSingleOrNull();

    final currentXp = existing?.xp ?? 0;
    final nextXp = currentXp + safeXp;

    int nextStreak = existing?.currentStreak ?? 0;
    int nextLongest = existing?.longestStreak ?? 0;
    String? nextDailyQuestDate = existing?.dailyQuestDate;
    String? nextLastPlayedDate = existing?.lastPlayedDate;

    if (isDailyQuest) {
      if (existing?.dailyQuestDate != todayStr) {
        final continuedFromYesterday =
            existing?.lastPlayedDate == yesterdayStr ||
                existing?.dailyQuestDate == yesterdayStr;
        nextStreak = continuedFromYesterday ? (existing!.currentStreak + 1) : 1;
        nextLongest = max(nextLongest, nextStreak);
        nextDailyQuestDate = todayStr;
      }
      nextLastPlayedDate = todayStr;
    } else {
      nextLastPlayedDate ??= todayStr;
    }

    final updatedAtUtc = now.toUtc();

    if (existing == null) {
      final id = _uuid.v4();
      await _db.into(_db.userGameStats).insert(
            UserGameStatsCompanion.insert(
              id: id,
              userId: userId,
              xp: Value(nextXp),
              currentStreak: Value(nextStreak),
              longestStreak: Value(nextLongest),
              lastPlayedDate: Value(nextLastPlayedDate),
              dailyQuestDate: Value(nextDailyQuestDate),
              updatedAt: Value(updatedAtUtc),
              isDirty: const Value(true),
            ),
          );
    } else {
      await (_db.update(_db.userGameStats)
            ..where((t) => t.id.equals(existing.id)))
          .write(
        UserGameStatsCompanion(
          xp: Value(nextXp),
          currentStreak: Value(nextStreak),
          longestStreak: Value(nextLongest),
          lastPlayedDate: Value(nextLastPlayedDate),
          dailyQuestDate: Value(nextDailyQuestDate),
          updatedAt: Value(updatedAtUtc),
          isDirty: const Value(true),
          deletedAt: const Value(null),
        ),
      );
    }

    onDataMutated?.call();
    return (await getStats(userId))!;
  }

  /// Builds a deduplicated deck of [GameDeckItem]s for Match Pairs or Daily Quest.
  ///
  /// When [language] is `'en'`, Kanji is excluded regardless of [itemType].
  /// Draws from [lessonId] first (if provided), then [level], then [language].
  Future<List<GameDeckItem>> buildDeck({
    required String userId,
    required String language,
    required String level,
    String? lessonId,
    GameItemType? itemType,
    int limit = 6,
    bool prioritizeDueSrs = true,
  }) async {
    final effectiveType =
        language == 'en' ? GameItemType.vocab : itemType;
    final pool = await _loadOrderedPool(
      userId: userId,
      language: language,
      level: level,
      lessonId: lessonId,
      itemType: effectiveType,
      prioritizeDueSrs: prioritizeDueSrs,
    );

    final selected = <GameDeckItem>[];
    final seenIds = <String>{};
    final seenMeanings = <String>{};

    // First pass: prefer distinct meanings for unambiguous matching.
    for (final item in pool) {
      if (selected.length >= limit) break;
      final normalizedMeaning = item.meaning.trim().toLowerCase();
      if (seenIds.contains(item.id) ||
          seenMeanings.contains(normalizedMeaning)) {
        continue;
      }
      seenIds.add(item.id);
      seenMeanings.add(normalizedMeaning);
      selected.add(item);
    }

    return selected;
  }

  /// Builds up to [count] Speed Blitz questions with up to 4 distinct choices each.
  Future<List<SpeedBlitzQuestion>> buildSpeedBlitzQuestions({
    required String userId,
    required String language,
    required String level,
    String? lessonId,
    GameItemType? itemType,
    int count = 12,
    bool prioritizeDueSrs = true,
  }) async {
    final effectiveType =
        language == 'en' ? GameItemType.vocab : itemType;
    final pool = await _loadOrderedPool(
      userId: userId,
      language: language,
      level: level,
      lessonId: lessonId,
      itemType: effectiveType,
      prioritizeDueSrs: prioritizeDueSrs,
    );
    if (pool.isEmpty) return const [];

    final targets = pool.take(count).toList();
    final allMeanings = <String>[];
    final seenMeanings = <String>{};
    for (final item in pool) {
      final m = item.meaning.trim();
      if (m.isNotEmpty && seenMeanings.add(m.toLowerCase())) {
        allMeanings.add(m);
      }
    }

    final questions = <SpeedBlitzQuestion>[];
    for (final target in targets) {
      final targetMeaning = target.meaning.trim();
      final distractors = allMeanings
          .where((m) => m.toLowerCase() != targetMeaning.toLowerCase())
          .toList()
        ..shuffle(_random);

      final choiceCount = min(4, 1 + distractors.length);
      final options = <String>[
        targetMeaning,
        ...distractors.take(choiceCount - 1),
      ]..shuffle(_random);

      final correctIndex = options.indexOf(targetMeaning);
      questions.add(
        SpeedBlitzQuestion(
          target: target,
          options: options,
          correctIndex: correctIndex,
        ),
      );
    }

    return questions;
  }

  Future<List<GameDeckItem>> _loadOrderedPool({
    required String userId,
    required String language,
    required String level,
    String? lessonId,
    GameItemType? itemType,
    required bool prioritizeDueSrs,
  }) async {
    final allLangLessons = await (_db.select(_db.lessons)
          ..where((l) => l.language.equals(language)))
        .get();
    if (allLangLessons.isEmpty) return const [];

    final lessonMap = {for (final l in allLangLessons) l.id: l};
    final langLessonIds = lessonMap.keys.toList();

    final nowUtc = _nowProvider().toUtc();
    final dueVocabIds = <String>{};
    final dueKanjiIds = <String>{};
    if (prioritizeDueSrs) {
      final dueCards = await (_db.select(_db.srsCards)
            ..where((c) =>
                c.userId.equals(userId) &
                c.deletedAt.isNull() &
                c.nextReviewAt.isSmallerOrEqualValue(nowUtc)))
          .get();
      for (final card in dueCards) {
        if (card.itemType == 'vocab') {
          dueVocabIds.add(card.itemId);
        } else if (card.itemType == 'kanji') {
          dueKanjiIds.add(card.itemId);
        }
      }
    }

    final rawItems = <GameDeckItem>[];

    if (itemType == null || itemType == GameItemType.vocab) {
      final vocabs = await (_db.select(_db.vocabItems)
            ..where((v) => v.lessonId.isIn(langLessonIds)))
          .get();
      for (final v in vocabs) {
        final lesson = lessonMap[v.lessonId];
        if (lesson == null) continue;
        rawItems.add(
          GameDeckItem(
            id: v.id,
            type: GameItemType.vocab,
            prompt: v.word,
            reading: v.reading,
            meaning: v.meaning,
            language: lesson.language,
            level: lesson.level,
            lessonId: v.lessonId,
            isDue: dueVocabIds.contains(v.id),
          ),
        );
      }
    }

    if (language != 'en' &&
        (itemType == null || itemType == GameItemType.kanji)) {
      final kanjis = await (_db.select(_db.kanjiItems)
            ..where((k) => k.lessonId.isIn(langLessonIds)))
          .get();
      for (final k in kanjis) {
        final lesson = lessonMap[k.lessonId];
        if (lesson == null) continue;
        final reading = [k.onyomi, k.kunyomi]
            .where((r) => r.trim().isNotEmpty)
            .join(' / ');
        rawItems.add(
          GameDeckItem(
            id: k.id,
            type: GameItemType.kanji,
            prompt: k.character,
            reading: reading,
            meaning: k.meaning,
            language: lesson.language,
            level: lesson.level,
            lessonId: k.lessonId,
            isDue: dueKanjiIds.contains(k.id),
          ),
        );
      }
    }

    // Partition into priority tiers:
    // Tier 0: matches lessonId (if provided)
    // Tier 1: matches level (not lessonId)
    // Tier 2: other lessons in same language
    final tier0 = <GameDeckItem>[];
    final tier1 = <GameDeckItem>[];
    final tier2 = <GameDeckItem>[];

    for (final item in rawItems) {
      if (lessonId != null && item.lessonId == lessonId) {
        tier0.add(item);
      } else if (item.level == level) {
        tier1.add(item);
      } else {
        tier2.add(item);
      }
    }

    // If neither the requested lesson nor the active level has any items,
    // return empty so the UI shows the REQ-03 empty state rather than
    // silently serving items from another level.
    if (tier0.isEmpty && tier1.isEmpty) {
      return const [];
    }

    List<GameDeckItem> sortTier(List<GameDeckItem> items) {
      final due = items.where((i) => i.isDue).toList()..shuffle(_random);
      final rest = items.where((i) => !i.isDue).toList()..shuffle(_random);
      return [...due, ...rest];
    }

    return [
      ...sortTier(tier0),
      ...sortTier(tier1),
      ...sortTier(tier2),
    ];
  }
}
