import 'package:flutter_test/flutter_test.dart';
import 'package:jp_learning_tool/core/db/app_database.dart';
import 'package:jp_learning_tool/features/tutor/logic/lesson_context_builder.dart';
import 'package:jp_learning_tool/features/tutor/logic/tutor_summary_builder.dart';
import 'package:jp_learning_tool/repositories/curriculum_repository.dart';

void main() {
  group('LessonContextBuilder & TutorSummaryBuilder (REQ-07, OKR-5)', () {
    test('LessonContextBuilder enforces <= 40 vocab, <= 8 grammar, <= 6 history, <= 400 summary, <= 300 utterance',
        () {
      const lesson = Lesson(
        id: 'ja_n5_01',
        language: 'ja',
        level: 'N5',
        lessonNumber: 1,
        title: 'Bài 1',
        description: '',
      );

      final vocab = List.generate(
        60,
        (i) => VocabItem(
          id: 'v$i',
          lessonId: 'ja_n5_01',
          word: '語$i',
          reading: 'ご$i',
          meaning: 'nghĩa $i',
          partOfSpeech: 'noun',
          exampleJp: '',
          exampleVi: '',
        ),
      );
      final grammar = List.generate(
        15,
        (i) => GrammarPoint(
          id: 'g$i',
          lessonId: 'ja_n5_01',
          pattern: 'P$i',
          explanation: 'E$i',
          exampleJp: '',
          exampleVi: '',
        ),
      );
      final turns = List.generate(
        12,
        (i) => TutorTurn(
          id: 't$i',
          sessionId: 's1',
          turnIndex: i,
          role: i.isEven ? 'learner' : 'tutor',
          source: i == 11 ? 'error' : 'ai',
          textJp: 'あ' * 350,
          reading: '',
          translationVi: '',
          correctionsJson: '[]',
          inputTokens: null,
          outputTokens: null,
          createdAt: DateTime.utc(2026),
        ),
      );

      const builder = LessonContextBuilder();
      final dto = builder.buildRequest(
        clientTurnId: 'turn-1',
        lessonData: LessonDetailData(
          lesson: lesson,
          vocab: vocab,
          grammar: grammar,
          kanji: const [],
          kaiwa: const [],
        ),
        utterance: 'い' * 400,
        historyTurns: turns,
        summary: 's' * 500,
        expectedLine: 'わたしは学生です。',
      );

      expect(dto.lesson.vocab.length, 40);
      expect(dto.lesson.grammar.length, 8);
      expect(dto.history.length, 6);
      expect(dto.history.every((h) => h.text.length <= 300), isTrue);
      expect(dto.summary.length, 400);
      expect(dto.utterance.length, 300);
      expect(dto.scenario?.expectedLine, 'わたしは学生です。');
    });

    test('TutorSummaryBuilder produces <= 400 chars with top 3 errors and used vocab',
        () {
      const builder = TutorSummaryBuilder();
      final turns = [
        TutorTurn(
          id: 't0',
          sessionId: 's1',
          turnIndex: 0,
          role: 'learner',
          source: 'typed',
          textJp: 'わたしが学生です。',
          reading: '',
          translationVi: '',
          correctionsJson: '[]',
          inputTokens: null,
          outputTokens: null,
          createdAt: DateTime.utc(2026),
        ),
        TutorTurn(
          id: 't1',
          sessionId: 's1',
          turnIndex: 1,
          role: 'tutor',
          source: 'ai',
          textJp: 'そうですか。',
          reading: '',
          translationVi: '',
          correctionsJson:
              '[{"wrong":"が","right":"は","explanation_vi":"Chủ đề dùng は"}]',
          inputTokens: 100,
          outputTokens: 50,
          createdAt: DateTime.utc(2026),
        ),
      ];

      final summary = builder.build(
        scenarioCursor: 2,
        totalKaiwaLines: 5,
        turns: turns,
        lessonVocab: const [
          VocabItem(
            id: 'v1',
            lessonId: 'ja_n5_01',
            word: '学生',
            reading: 'がくせい',
            meaning: 'sinh viên',
            partOfSpeech: 'noun',
            exampleJp: '',
            exampleVi: '',
          ),
        ],
      );

      expect(summary.length, lessThanOrEqualTo(400));
      expect(summary, contains('2/5'));
      expect(summary, contains('が→は'));
      expect(summary, contains('学生'));
    });
  });
}
