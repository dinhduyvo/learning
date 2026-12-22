import 'dart:math' as math;

import '../../../core/db/app_database.dart';
import '../../../repositories/curriculum_repository.dart';
import 'kana_normalizer.dart';

/// Classification of how a learner utterance is handled.
enum RouteKind { lookup, script, ai }

/// Deterministic routing decision produced by [TutorRouter].
sealed class RouteDecision {
  final RouteKind kind;

  const RouteDecision(this.kind);
}

/// Handled locally using Drift curriculum data (0 AI calls, <= 500 ms).
class LookupRouteDecision extends RouteDecision {
  final String replyJp;
  final String reading;
  final String translationVi;
  final String matchedType; // 'vocab' | 'grammar' | 'kanji'
  final String matchedTerm;

  const LookupRouteDecision({
    required this.replyJp,
    required this.reading,
    required this.translationVi,
    required this.matchedType,
    required this.matchedTerm,
  }) : super(RouteKind.lookup);
}

/// Handled locally because the learner's utterance matched the expected
/// kaiwa script line with similarity >= [TutorRouter.scriptPassThreshold].
class ScriptRouteDecision extends RouteDecision {
  final String replyJp;
  final String reading;
  final String translationVi;
  final double score;
  final int nextCursor;
  final KaiwaLine? partnerNextLine;

  const ScriptRouteDecision({
    required this.replyJp,
    required this.reading,
    required this.translationVi,
    required this.score,
    required this.nextCursor,
    this.partnerNextLine,
  }) : super(RouteKind.script);
}

/// Delegated to Supabase Edge Function `tutor-chat` (Gemini).
class AiRouteDecision extends RouteDecision {
  final String? expectedLine;
  final KaiwaLine? partnerNextLine;
  final double? scriptScore;

  const AiRouteDecision({
    this.expectedLine,
    this.partnerNextLine,
    this.scriptScore,
  }) : super(RouteKind.ai);
}

/// Pure, deterministic router for AI Tutor turns (REQ-06, REQ-06a, OKR-2, OKR-4).
class TutorRouter {
  static const double scriptPassThreshold = 0.90;
  static const double scriptPartialThreshold = 0.50;

  const TutorRouter();

  static final List<RegExp> _jpLookupPatterns = [
    RegExp(r'^(.+?)(?:って|とは)(?:なん|何)(?:ですか|です|か)?[？?。.]*$'),
    RegExp(r'^(.+?)(?:は)?(?:どういう|どんな)?(?:いみ|意味)(?:ですか|です|か)?[？?。.]*$'),
    RegExp(r'^(.+?)(?:って)?(?:いみ|意味)(?:ですか|です|か)?[？?。.]*$'),
    RegExp(r'^(.+?)の(?:よみかた|読み方)(?:は|を)?(?:なん|何|おしえて|教えて)?(?:ですか|ください)?[？?。.]*$'),
  ];

  static final List<RegExp> _viLookupPatterns = [
    RegExp(r'^(.+?)\s+(?:có\s+)?nghĩa\s+là\s+gì[？?。.]*$'),
    RegExp(r'^(?:từ|mẫu|chữ)?\s*(.+?)\s+là\s+gì[？?。.]*$'),
    RegExp(r'^(.+?)\s+đọc\s+(?:thế\s+nào|như\s+thế\s+nào|là\s+gì)[？?。.]*$'),
    RegExp(r'^cách\s+đọc\s+(?:của\s+)?(.+?)[？?。.]*$'),
    RegExp(r'^ý\s+nghĩa\s+(?:của\s+)?(.+?)[？?。.]*$'),
  ];

  /// Routes [utterance] using [lessonData], [learnerSpeaker], and [scenarioCursor].
  ///
  /// Evaluation order:
  /// 1. `lookup` — matches a JP/VI lookup question against items in [lessonData].
  ///    If it looks like a lookup question but matches nothing in the lesson,
  ///    it falls through to `ai` (leaving `scenarioCursor` untouched).
  /// 2. `script` — if [scenarioCursor] points to a pending [KaiwaLine] for
  ///    [learnerSpeaker]:
  ///    - score >= 0.90 -> [ScriptRouteDecision] (advances cursor)
  ///    - 0.50 <= score < 0.90 -> [AiRouteDecision] with `expectedLine`
  ///    - score < 0.50 -> [AiRouteDecision] free-form (cursor unchanged)
  /// 3. Default -> [AiRouteDecision] free-form.
  RouteDecision route({
    required String utterance,
    required LessonDetailData lessonData,
    required String learnerSpeaker,
    required int scenarioCursor,
  }) {
    final trimmed = utterance.trim();
    if (trimmed.isEmpty) {
      return const AiRouteDecision();
    }

    final wordToReading = <String, String>{
      for (final v in lessonData.vocab)
        if (v.word.isNotEmpty && v.reading.isNotEmpty) v.word: v.reading,
    };

    // 1. Lookup rule
    final queryTerm = _extractLookupTerm(trimmed);
    if (queryTerm != null) {
      final lookupDecision = _matchLessonItem(
        queryTerm: queryTerm,
        lessonData: lessonData,
        wordToReading: wordToReading,
      );
      if (lookupDecision != null) {
        return lookupDecision;
      }
      // Lookup question for something outside the lesson -> delegate to AI
      // without falsely matching against the script line.
      return const AiRouteDecision();
    }

    // 2. Script rule (only when there is a pending learner line at cursor)
    final pendingLine = _findPendingLearnerLine(
      kaiwa: lessonData.kaiwa,
      learnerSpeaker: learnerSpeaker,
      scenarioCursor: scenarioCursor,
    );

    if (pendingLine != null) {
      final normUtterance = KanaNormalizer.normalize(
        trimmed,
        wordToReading: wordToReading,
      );
      final normReading = KanaNormalizer.normalize(
        pendingLine.reading,
        wordToReading: wordToReading,
      );
      final normTextJp = KanaNormalizer.normalize(
        pendingLine.textJp,
        wordToReading: wordToReading,
      );

      final simReading = pendingLine.reading.isEmpty
          ? 0.0
          : KanaNormalizer.similarity(normUtterance, normReading);
      final simTextJp =
          KanaNormalizer.similarity(normUtterance, normTextJp);
      final score = math.max(simReading, simTextJp);

      final partnerNext = _findPartnerNextLine(
        kaiwa: lessonData.kaiwa,
        learnerSpeaker: learnerSpeaker,
        afterLineOrder: pendingLine.lineOrder,
      );

      if (score >= scriptPassThreshold) {
        final nextCursor = _computeNextCursor(
          kaiwa: lessonData.kaiwa,
          learnerSpeaker: learnerSpeaker,
          afterLineOrder: pendingLine.lineOrder,
        );

        final replyJp = partnerNext != null
            ? 'いいですね！${partnerNext.textJp}'
            : 'よくできました！会話の練習が終わりました。ほかに質問はありますか。';
        final reading = partnerNext != null
            ? 'いいですね！${partnerNext.reading.isNotEmpty ? partnerNext.reading : partnerNext.textJp}'
            : 'よくできました！かいわのれんしゅうがおわりました。ほかにしつもんはありますか。';
        final translationVi = partnerNext != null
            ? 'Tốt lắm! ${partnerNext.meaningVi}'
            : 'Làm tốt lắm! Bạn đã hoàn thành đoạn hội thoại. Bạn còn câu hỏi nào khác không?';

        return ScriptRouteDecision(
          replyJp: replyJp,
          reading: reading,
          translationVi: translationVi,
          score: score,
          nextCursor: nextCursor,
          partnerNextLine: partnerNext,
        );
      }

      if (score >= scriptPartialThreshold) {
        return AiRouteDecision(
          expectedLine: pendingLine.textJp,
          partnerNextLine: partnerNext,
          scriptScore: score,
        );
      }

      // score < 0.50 -> free-form AI, cursor stays unchanged (REQ-06a)
      return AiRouteDecision(scriptScore: score);
    }

    // 3. Default
    return const AiRouteDecision();
  }

  String? _extractLookupTerm(String raw) {
    final folded = KanaNormalizer.foldPreserveSpaces(raw);
    for (final pattern in _jpLookupPatterns) {
      final match = pattern.firstMatch(folded);
      if (match != null) {
        final extracted = _stripQuotes(match.group(1) ?? '');
        if (extracted.isNotEmpty) return extracted;
      }
    }
    for (final pattern in _viLookupPatterns) {
      final match = pattern.firstMatch(folded);
      if (match != null) {
        final extracted = _stripQuotes(match.group(1) ?? '');
        if (extracted.isNotEmpty) return extracted;
      }
    }
    return null;
  }

  String _stripQuotes(String s) {
    return s
        .trim()
        .replaceAll(RegExp(r'^[「『"(\[\x27]+|[」』")\]\x27]+$'), '')
        .trim();
  }

  LookupRouteDecision? _matchLessonItem({
    required String queryTerm,
    required LessonDetailData lessonData,
    required Map<String, String> wordToReading,
  }) {
    final normQuery = KanaNormalizer.normalize(
      queryTerm,
      wordToReading: wordToReading,
    );
    final rawNormQuery = KanaNormalizer.normalize(queryTerm);
    if (normQuery.isEmpty && rawNormQuery.isEmpty) return null;

    // 1) Vocab exact match (word or reading)
    for (final v in lessonData.vocab) {
      final normWord = KanaNormalizer.normalize(
        v.word,
        wordToReading: wordToReading,
      );
      final rawWord = KanaNormalizer.normalize(v.word);
      final normReading = KanaNormalizer.normalize(v.reading);

      if (normQuery == normWord ||
          rawNormQuery == rawWord ||
          (normReading.isNotEmpty && normQuery == normReading)) {
        final readingPart = v.reading.isNotEmpty ? '（${v.reading}）' : '';
        final examplePart =
            v.exampleJp.isNotEmpty ? '\n例：${v.exampleJp}' : '';
        return LookupRouteDecision(
          replyJp: '「${v.word}$readingPart」は「${v.meaning}」という意味です。$examplePart',
          reading:
              '「${v.reading.isNotEmpty ? v.reading : v.word}」は「${v.meaning}」といういみです。',
          translationVi:
              '「${v.word}$readingPart」 có nghĩa là: ${v.meaning}.${v.exampleVi.isNotEmpty ? '\nVí dụ: ${v.exampleVi}' : ''}',
          matchedType: 'vocab',
          matchedTerm: v.word,
        );
      }
    }

    // 2) Grammar exact match
    for (final g in lessonData.grammar) {
      final normPattern = KanaNormalizer.normalize(
        g.pattern,
        wordToReading: wordToReading,
      );
      final rawPattern = KanaNormalizer.normalize(g.pattern);
      if (normQuery == normPattern || rawNormQuery == rawPattern) {
        final examplePart =
            g.exampleJp.isNotEmpty ? '\n例：${g.exampleJp}' : '';
        return LookupRouteDecision(
          replyJp: '文法「${g.pattern}」は「${g.explanation}」という意味です。$examplePart',
          reading: 'ぶんぽう「${g.pattern}」は「${g.explanation}」といういみです。',
          translationVi:
              'Ngữ pháp 「${g.pattern}」: ${g.explanation}.${g.exampleVi.isNotEmpty ? '\nVí dụ: ${g.exampleVi}' : ''}',
          matchedType: 'grammar',
          matchedTerm: g.pattern,
        );
      }
    }

    // 3) Kanji exact match
    for (final k in lessonData.kanji) {
      final rawChar = KanaNormalizer.normalize(k.character);
      if (rawNormQuery == rawChar || normQuery == rawChar) {
        final onyomi = k.onyomi.isEmpty ? 'なし' : k.onyomi;
        final kunyomi = k.kunyomi.isEmpty ? 'なし' : k.kunyomi;
        return LookupRouteDecision(
          replyJp:
              '漢字「${k.character}」の意味は「${k.meaning}」です。音読み：$onyomi、訓読み：$kunyomi。',
          reading:
              'かんじ「${k.character}」のいみは「${k.meaning}」です。おんよみ：$onyomi、くんよみ：$kunyomi。',
          translationVi:
              'Kanji 「${k.character}」 nghĩa là: ${k.meaning}. Onyomi: $onyomi, Kunyomi: $kunyomi.',
          matchedType: 'kanji',
          matchedTerm: k.character,
        );
      }
    }

    return null;
  }

  KaiwaLine? _findPendingLearnerLine({
    required List<KaiwaLine> kaiwa,
    required String learnerSpeaker,
    required int scenarioCursor,
  }) {
    for (final line in kaiwa) {
      if (line.lineOrder >= scenarioCursor &&
          line.speakerName == learnerSpeaker) {
        return line;
      }
    }
    return null;
  }

  KaiwaLine? _findPartnerNextLine({
    required List<KaiwaLine> kaiwa,
    required String learnerSpeaker,
    required int afterLineOrder,
  }) {
    for (final line in kaiwa) {
      if (line.lineOrder > afterLineOrder &&
          line.speakerName != learnerSpeaker) {
        return line;
      }
    }
    return null;
  }

  int _computeNextCursor({
    required List<KaiwaLine> kaiwa,
    required String learnerSpeaker,
    required int afterLineOrder,
  }) {
    for (final line in kaiwa) {
      if (line.lineOrder > afterLineOrder &&
          line.speakerName == learnerSpeaker) {
        return line.lineOrder;
      }
    }
    if (kaiwa.isEmpty) return afterLineOrder + 1;
    return kaiwa.last.lineOrder + 1;
  }
}
