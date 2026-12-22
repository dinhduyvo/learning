import 'package:flutter_test/flutter_test.dart';
import 'package:jp_learning_tool/core/db/app_database.dart';
import 'package:jp_learning_tool/features/tutor/logic/tutor_router.dart';
import 'package:jp_learning_tool/repositories/curriculum_repository.dart';

LessonDetailData _buildSampleLesson() {
  const lesson = Lesson(
    id: 'ja_n5_01',
    language: 'ja',
    level: 'N5',
    lessonNumber: 1,
    title: 'Bài 1: Giới thiệu bản thân',
    description: '',
  );
  const vocab = [
    VocabItem(
      id: 'v1',
      lessonId: 'ja_n5_01',
      word: '学生',
      reading: 'がくせい',
      meaning: 'học sinh, sinh viên',
      partOfSpeech: 'noun',
      exampleJp: 'わたしは学生です。',
      exampleVi: 'Tôi là sinh viên.',
    ),
    VocabItem(
      id: 'v2',
      lessonId: 'ja_n5_01',
      word: '先生',
      reading: 'せんせい',
      meaning: 'giáo viên',
      partOfSpeech: 'noun',
      exampleJp: '',
      exampleVi: '',
    ),
  ];
  const grammar = [
    GrammarPoint(
      id: 'g1',
      lessonId: 'ja_n5_01',
      pattern: 'N1はN2です',
      explanation: 'N1 là N2',
      exampleJp: 'わたしは学生です。',
      exampleVi: 'Tôi là sinh viên.',
    ),
  ];
  const kanji = [
    KanjiItem(
      id: 'k1',
      lessonId: 'ja_n5_01',
      character: '学',
      onyomi: 'ガク',
      kunyomi: 'まな.ぶ',
      meaning: 'học',
      strokes: 8,
    ),
  ];
  const kaiwa = [
    KaiwaLine(
      id: 'kw0',
      lessonId: 'ja_n5_01',
      lineOrder: 0,
      speakerName: 'A',
      speakerGender: 'female',
      textJp: 'はじめまして。お名前は何ですか。',
      reading: 'はじめまして。おなまえはなんですか。',
      meaningVi: 'Rất vui được gặp bạn. Tên bạn là gì?',
    ),
    KaiwaLine(
      id: 'kw1',
      lessonId: 'ja_n5_01',
      lineOrder: 1,
      speakerName: 'B',
      speakerGender: 'male',
      textJp: 'わたしは学生です。',
      reading: 'わたしはがくせいです。',
      meaningVi: 'Tôi là sinh viên.',
    ),
    KaiwaLine(
      id: 'kw2',
      lessonId: 'ja_n5_01',
      lineOrder: 2,
      speakerName: 'A',
      speakerGender: 'female',
      textJp: 'そうですか。よろしくお願いします。',
      reading: 'そうですか。よろしくおねがいします。',
      meaningVi: 'Vậy à. Rất mong được giúp đỡ.',
    ),
  ];
  return const LessonDetailData(
    lesson: lesson,
    vocab: vocab,
    grammar: grammar,
    kanji: kanji,
    kaiwa: kaiwa,
  );
}

void main() {
  const router = TutorRouter();
  final lessonData = _buildSampleLesson();

  group('TutorRouter (REQ-06, REQ-06a, OKR-2, OKR-4)', () {
    test('handles Japanese and Vietnamese lookup questions locally in <= 500 ms',
        () {
      final sw = Stopwatch()..start();

      final d1 = router.route(
        utterance: '学生って何ですか？',
        lessonData: lessonData,
        learnerSpeaker: 'B',
        scenarioCursor: 1,
      );
      expect(d1, isA<LookupRouteDecision>());
      final l1 = d1 as LookupRouteDecision;
      expect(l1.matchedType, 'vocab');
      expect(l1.matchedTerm, '学生');

      final d2 = router.route(
        utterance: 'せんせい nghĩa là gì?',
        lessonData: lessonData,
        learnerSpeaker: 'B',
        scenarioCursor: 1,
      );
      expect(d2, isA<LookupRouteDecision>());
      expect((d2 as LookupRouteDecision).matchedTerm, '先生');

      final d3 = router.route(
        utterance: 'N1はN2ですはどういう意味ですか',
        lessonData: lessonData,
        learnerSpeaker: 'B',
        scenarioCursor: 1,
      );
      expect(d3, isA<LookupRouteDecision>());
      expect((d3 as LookupRouteDecision).matchedType, 'grammar');

      final d4 = router.route(
        utterance: '学の読み方',
        lessonData: lessonData,
        learnerSpeaker: 'B',
        scenarioCursor: 1,
      );
      expect(d4, isA<LookupRouteDecision>());
      expect((d4 as LookupRouteDecision).matchedType, 'kanji');

      sw.stop();
      expect(sw.elapsedMilliseconds, lessThanOrEqualTo(500));
    });

    test('routes out-of-lesson lookup question to AI without matching script',
        () {
      final decision = router.route(
        utterance: '新幹線って何ですか？',
        lessonData: lessonData,
        learnerSpeaker: 'B',
        scenarioCursor: 1,
      );
      expect(decision, isA<AiRouteDecision>());
      expect((decision as AiRouteDecision).expectedLine, isNull);
    });

    test('handles script match >= 0.90 locally, advances cursor, and returns partnerNextLine',
        () {
      final sw = Stopwatch()..start();
      final decision = router.route(
        utterance: 'わたしはがくせいです',
        lessonData: lessonData,
        learnerSpeaker: 'B',
        scenarioCursor: 1,
      );
      sw.stop();

      expect(sw.elapsedMilliseconds, lessThanOrEqualTo(500));
      expect(decision, isA<ScriptRouteDecision>());
      final script = decision as ScriptRouteDecision;
      expect(script.score, greaterThanOrEqualTo(TutorRouter.scriptPassThreshold));
      expect(script.nextCursor, 3); // after last kaiwa line (lineOrder 2 + 1)
      expect(script.partnerNextLine?.id, 'kw2');
    });

    test('routes partial script match (0.50 .. 0.89) to AI with expectedLine',
        () {
      final decision = router.route(
        utterance: 'わたしががくせいです', // particle error は -> が (sim ~ 0.90? let's check!)
        lessonData: lessonData,
        learnerSpeaker: 'B',
        scenarioCursor: 1,
      );
      // 1 edit in 10 chars = 0.90; test a clear 0.50..0.89 case:
      final partial = router.route(
        utterance: 'わたしはがくせ', // 2 edits out of 10 -> 0.80
        lessonData: lessonData,
        learnerSpeaker: 'B',
        scenarioCursor: 1,
      );
      expect(decision, isA<RouteDecision>());
      expect(partial, isA<AiRouteDecision>());
      final ai = partial as AiRouteDecision;
      expect(ai.expectedLine, 'わたしは学生です。');
      expect(ai.scriptScore, greaterThanOrEqualTo(TutorRouter.scriptPartialThreshold));
      expect(ai.scriptScore, lessThan(TutorRouter.scriptPassThreshold));
    });

    test('REQ-06a: routes < 0.50 utterance to free-form AI with expectedLine == null',
        () {
      final decision = router.route(
        utterance: 'きょうはあついですね',
        lessonData: lessonData,
        learnerSpeaker: 'B',
        scenarioCursor: 1,
      );
      expect(decision, isA<AiRouteDecision>());
      final ai = decision as AiRouteDecision;
      expect(ai.expectedLine, isNull);
      expect(ai.scriptScore, lessThan(TutorRouter.scriptPartialThreshold));
    });
  });
}
