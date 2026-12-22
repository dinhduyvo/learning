import 'dart:convert';

import '../../../core/db/app_database.dart';

/// Deterministically builds a compact local conversation summary (`<= 400` chars)
/// without calling any LLM (REQ-07, OKR-5).
class TutorSummaryBuilder {
  static const int maxSummaryChars = 400;
  static const int maxTopErrors = 3;

  const TutorSummaryBuilder();

  String build({
    required int scenarioCursor,
    required int totalKaiwaLines,
    required List<TutorTurn> turns,
    required List<VocabItem> lessonVocab,
  }) {
    final parts = <String>[];

    if (totalKaiwaLines > 0) {
      final completed = scenarioCursor.clamp(0, totalKaiwaLines);
      parts.add('Kịch bản: $completed/$totalKaiwaLines dòng');
    }

    final errorCounts = <String, int>{};
    for (final turn in turns) {
      if (turn.role != 'tutor' || turn.correctionsJson.isEmpty) continue;
      try {
        final decoded = jsonDecode(turn.correctionsJson);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map<String, dynamic>) {
              final wrong = (item['wrong'] as String? ?? '').trim();
              final right = (item['right'] as String? ?? '').trim();
              if (wrong.isNotEmpty || right.isNotEmpty) {
                final key = '$wrong→$right';
                errorCounts[key] = (errorCounts[key] ?? 0) + 1;
              }
            }
          }
        }
      } catch (_) {
        // Ignore malformed local JSON when summarizing.
      }
    }

    if (errorCounts.isNotEmpty) {
      final sortedErrors = errorCounts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final topErrors = sortedErrors
          .take(maxTopErrors)
          .map((e) => e.value > 1 ? '${e.key}(x${e.value})' : e.key)
          .join(', ');
      parts.add('Lỗi: $topErrors');
    }

    final usedVocab = <String>[];
    final learnerText = turns
        .where((t) => t.role == 'learner')
        .map((t) => t.textJp)
        .join(' ');
    for (final v in lessonVocab) {
      if (v.word.isNotEmpty &&
          (learnerText.contains(v.word) ||
              (v.reading.isNotEmpty && learnerText.contains(v.reading)))) {
        usedVocab.add(v.word);
        if (usedVocab.length >= 6) break;
      }
    }
    if (usedVocab.isNotEmpty) {
      parts.add('Từ đã dùng: ${usedVocab.join(', ')}');
    }

    final joined = parts.join('; ');
    if (joined.length <= maxSummaryChars) return joined;
    return joined.substring(0, maxSummaryChars);
  }
}
