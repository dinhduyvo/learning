import 'package:flutter_test/flutter_test.dart';
import 'package:jp_learning_tool/features/tutor/logic/kana_normalizer.dart';

void main() {
  group('KanaNormalizer', () {
    test('normalizes full-width ASCII, spaces, and punctuation', () {
      expect(
        KanaNormalizer.normalize('　わたしは　がくせい　です！。？　'),
        'わたしはがくせいです',
      );
      expect(
        KanaNormalizer.normalize('ＡＢＣ　１２３！'),
        'abc123',
      );
    });

    test('converts full-width and half-width katakana to hiragana', () {
      expect(
        KanaNormalizer.normalize('カメラ・テレビ'),
        'かめらてれび',
      );
      expect(
        KanaNormalizer.normalize('ｶﾒﾗﾊﾟｿｺﾝ'),
        'かめらぱそこん',
      );
      expect(
        KanaNormalizer.normalize('ラーメン'),
        'らーめん',
      );
    });

    test('replaces kanji using longest-first wordToReading map', () {
      final map = {
        '学': 'まな',
        '学生': 'がくせい',
        '私': 'わたし',
      };
      expect(
        KanaNormalizer.normalize('私は学生です。', wordToReading: map),
        'わたしはがくせいです',
      );
    });

    test('computes Levenshtein distance and similarity accurately', () {
      expect(KanaNormalizer.levenshteinDistance('', ''), 0);
      expect(KanaNormalizer.levenshteinDistance('abc', 'abc'), 0);
      expect(KanaNormalizer.levenshteinDistance('わたしは', 'わたしが'), 1);

      expect(KanaNormalizer.similarity('がくせい', 'がくせい'), 1.0);
      expect(KanaNormalizer.similarity('', ''), 1.0);
      expect(KanaNormalizer.similarity('', 'a'), 0.0);
      expect(
        KanaNormalizer.similarity('わたしはがくせいです', 'わたしはがくせい'),
        closeTo(0.8, 0.001),
      );
    });
  });
}
