import '../../../core/db/app_database.dart';
import '../../../repositories/curriculum_repository.dart';
import '../data/tutor_gateway.dart';

/// Builds a bounded [TutorChatRequestDto] payload that respects the
/// `tutor-chat` Edge Function limits (OKR-5, REQ-07, INV-2):
/// - `lesson.vocab` <= 40 items
/// - `lesson.grammar` <= 8 items
/// - `history` <= 6 turns (each <= 300 chars)
/// - `summary` <= 400 chars
/// - `utterance` <= 300 chars
class LessonContextBuilder {
  static const int maxVocabItems = 40;
  static const int maxGrammarItems = 8;
  static const int maxHistoryItems = 6;
  static const int maxHistoryTextChars = 300;
  static const int maxSummaryChars = 400;
  static const int maxUtteranceChars = 300;

  const LessonContextBuilder();

  TutorChatRequestDto buildRequest({
    required String clientTurnId,
    required LessonDetailData lessonData,
    required String utterance,
    required List<TutorTurn> historyTurns,
    String summary = '',
    String? situationVi,
    String? expectedLine,
    String? partnerNextLine,
  }) {
    final vocab = lessonData.vocab
        .take(maxVocabItems)
        .map(
          (v) => TutorVocabContextDto(
            w: v.word,
            r: v.reading,
            m: v.meaning,
          ),
        )
        .toList(growable: false);

    final grammar = lessonData.grammar
        .take(maxGrammarItems)
        .map(
          (g) => TutorGrammarContextDto(
            p: g.pattern,
            m: g.explanation,
          ),
        )
        .toList(growable: false);

    final validHistory = historyTurns
        .where((t) => t.source != 'error' && t.textJp.trim().isNotEmpty)
        .toList(growable: false);
    final recentHistory = validHistory.length > maxHistoryItems
        ? validHistory.sublist(validHistory.length - maxHistoryItems)
        : validHistory;

    final historyDtos = recentHistory
        .map(
          (t) => TutorHistoryItemDto(
            role: t.role == 'tutor' ? 'tutor' : 'learner',
            text: _truncate(t.textJp.trim(), maxHistoryTextChars),
          ),
        )
        .toList(growable: false);

    final hasScenario = (situationVi != null && situationVi.isNotEmpty) ||
        (expectedLine != null && expectedLine.isNotEmpty) ||
        (partnerNextLine != null && partnerNextLine.isNotEmpty);

    return TutorChatRequestDto(
      clientTurnId: clientTurnId,
      lesson: TutorLessonContextDto(
        id: lessonData.lesson.id,
        level: lessonData.lesson.level,
        title: lessonData.lesson.title,
        vocab: vocab,
        grammar: grammar,
      ),
      scenario: hasScenario
          ? TutorScenarioContextDto(
              situationVi: situationVi,
              expectedLine: expectedLine,
              partnerNextLine: partnerNextLine,
            )
          : null,
      summary: _truncate(summary.trim(), maxSummaryChars),
      history: historyDtos,
      utterance: _truncate(utterance.trim(), maxUtteranceChars),
    );
  }

  static String _truncate(String text, int maxChars) {
    if (text.length <= maxChars) return text;
    return text.substring(0, maxChars);
  }
}
