import 'dart:math' as math;

/// Pure-Dart Japanese text normalizer and Levenshtein similarity helper
/// used by [TutorRouter] for deterministic local lookup and script matching.
class KanaNormalizer {
  const KanaNormalizer._();

  static final RegExp _punctuationAndSpaceRegex = RegExp(
    r'[\s\u3000\u3001\u3002\uff01\uff1f\u30fb\u300c\u300d\u300e\u300f'
    r'\uff08\uff09\u301c\uff5e.,!?\-_\x27"()\[\]:;/\\~～〜・。、！？「」『』（）]+',
  );

  static const Map<int, String> _halfwidthKatakanaBase = {
    0xFF66: 'ヲ',
    0xFF67: 'ァ',
    0xFF68: 'ィ',
    0xFF69: 'ゥ',
    0xFF6A: 'ェ',
    0xFF6B: 'ォ',
    0xFF6C: 'ャ',
    0xFF6D: 'ュ',
    0xFF6E: 'ョ',
    0xFF6F: 'ッ',
    0xFF70: 'ー',
    0xFF71: 'ア',
    0xFF72: 'イ',
    0xFF73: 'ウ',
    0xFF74: 'エ',
    0xFF75: 'オ',
    0xFF76: 'カ',
    0xFF77: 'キ',
    0xFF78: 'ク',
    0xFF79: 'ケ',
    0xFF7A: 'コ',
    0xFF7B: 'サ',
    0xFF7C: 'シ',
    0xFF7D: 'ス',
    0xFF7E: 'セ',
    0xFF7F: 'ソ',
    0xFF80: 'タ',
    0xFF81: 'チ',
    0xFF82: 'ツ',
    0xFF83: 'テ',
    0xFF84: 'ト',
    0xFF85: 'ナ',
    0xFF86: 'ニ',
    0xFF87: 'ヌ',
    0xFF88: 'ネ',
    0xFF89: 'ノ',
    0xFF8A: 'ハ',
    0xFF8B: 'ヒ',
    0xFF8C: 'フ',
    0xFF8D: 'ヘ',
    0xFF8E: 'ホ',
    0xFF8F: 'マ',
    0xFF90: 'ミ',
    0xFF91: 'ム',
    0xFF92: 'メ',
    0xFF93: 'モ',
    0xFF94: 'ヤ',
    0xFF95: 'ユ',
    0xFF96: 'ヨ',
    0xFF97: 'ラ',
    0xFF98: 'リ',
    0xFF99: 'ル',
    0xFF9A: 'レ',
    0xFF9B: 'ロ',
    0xFF9C: 'ワ',
    0xFF9D: 'ン',
  };

  static const Map<String, String> _dakutenMap = {
    'ウ': 'ヴ',
    'カ': 'ガ',
    'キ': 'ギ',
    'ク': 'グ',
    'ケ': 'ゲ',
    'コ': 'ゴ',
    'サ': 'ザ',
    'シ': 'ジ',
    'ス': 'ズ',
    'セ': 'ゼ',
    'ソ': 'ゾ',
    'タ': 'ダ',
    'チ': 'ヂ',
    'ツ': 'ヅ',
    'テ': 'デ',
    'ト': 'ド',
    'ハ': 'バ',
    'ヒ': 'ビ',
    'フ': 'ブ',
    'ヘ': 'ベ',
    'ホ': 'ボ',
  };

  static const Map<String, String> _handakutenMap = {
    'ハ': 'パ',
    'ヒ': 'ピ',
    'フ': 'プ',
    'ヘ': 'ペ',
    'ホ': 'ポ',
  };

  /// Applies NFKC-equivalent normalization for Japanese/ASCII full-width
  /// forms, converts katakana to hiragana, optionally replaces kanji words
  /// using [wordToReading] (longest keys first), and strips punctuation/spaces.
  static String normalize(
    String input, {
    Map<String, String> wordToReading = const {},
  }) {
    if (input.isEmpty) return '';

    var text = _nfkcFold(input).toLowerCase();

    if (wordToReading.isNotEmpty) {
      final sortedEntries = wordToReading.entries
          .where((e) => e.key.isNotEmpty && e.value.isNotEmpty)
          .toList()
        ..sort((a, b) => b.key.length.compareTo(a.key.length));

      for (final entry in sortedEntries) {
        final keyFolded = _nfkcFold(entry.key).toLowerCase();
        if (text.contains(keyFolded)) {
          final readingFolded = _nfkcFold(entry.value).toLowerCase();
          text = text.replaceAll(keyFolded, readingFolded);
        }
      }
    }

    text = _katakanaToHiragana(text);
    text = text.replaceAll(_punctuationAndSpaceRegex, '');
    return text;
  }

  /// Normalizes width and katakana-to-hiragana while preserving spaces and
  /// punctuation (useful for extracting lookup patterns).
  static String foldPreserveSpaces(String input) {
    if (input.isEmpty) return '';
    return _katakanaToHiragana(_nfkcFold(input)).toLowerCase().trim();
  }

  /// Computes normalized similarity in `[0.0, 1.0]` using Levenshtein distance:
  /// `1.0 - distance / max(a.length, b.length)`.
  static double similarity(String a, String b) {
    if (a.isEmpty && b.isEmpty) return 1.0;
    if (a.isEmpty || b.isEmpty) return 0.0;
    final maxLen = math.max(a.length, b.length);
    final dist = levenshteinDistance(a, b);
    return (1.0 - (dist / maxLen)).clamp(0.0, 1.0);
  }

  /// Computes edit distance between [a] and [b] in O(min(m, n)) space.
  static int levenshteinDistance(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    final aRunes = a.runes.toList(growable: false);
    final bRunes = b.runes.toList(growable: false);

    if (aRunes.length < bRunes.length) {
      return _levenshteinRunes(bRunes, aRunes);
    }
    return _levenshteinRunes(aRunes, bRunes);
  }

  static int _levenshteinRunes(List<int> longer, List<int> shorter) {
    var prev = List<int>.generate(shorter.length + 1, (i) => i);
    var curr = List<int>.filled(shorter.length + 1, 0);

    for (var i = 1; i <= longer.length; i++) {
      curr[0] = i;
      final lc = longer[i - 1];
      for (var j = 1; j <= shorter.length; j++) {
        final cost = lc == shorter[j - 1] ? 0 : 1;
        final del = prev[j] + 1;
        final ins = curr[j - 1] + 1;
        final sub = prev[j - 1] + cost;
        curr[j] = math.min(del, math.min(ins, sub));
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[shorter.length];
  }

  static String _nfkcFold(String input) {
    final runes = input.runes.toList(growable: false);
    final buf = StringBuffer();

    for (var i = 0; i < runes.length; i++) {
      final r = runes[i];
      if (r == 0x3000) {
        buf.writeCharCode(0x20);
        continue;
      }
      if (r >= 0xFF01 && r <= 0xFF5E) {
        buf.writeCharCode(r - 0xFEE0);
        continue;
      }
      final hw = _halfwidthKatakanaBase[r];
      if (hw != null) {
        if (i + 1 < runes.length) {
          final next = runes[i + 1];
          if (next == 0xFF9E && _dakutenMap.containsKey(hw)) {
            buf.write(_dakutenMap[hw]);
            i++;
            continue;
          }
          if (next == 0xFF9F && _handakutenMap.containsKey(hw)) {
            buf.write(_handakutenMap[hw]);
            i++;
            continue;
          }
        }
        buf.write(hw);
        continue;
      }
      buf.writeCharCode(r);
    }
    return buf.toString();
  }

  static String _katakanaToHiragana(String input) {
    final buf = StringBuffer();
    for (final r in input.runes) {
      // Standard katakana block ァ (0x30A1) .. ヶ (0x30F6) -> ぁ (0x3041) .. ゖ (0x3096)
      if (r >= 0x30A1 && r <= 0x30F6) {
        buf.writeCharCode(r - 0x60);
      } else {
        buf.writeCharCode(r);
      }
    }
    return buf.toString();
  }
}
