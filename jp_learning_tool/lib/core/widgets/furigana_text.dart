import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Renders Japanese text with inline furigana above matched Kanji words only.
class FuriganaText extends StatelessWidget {
  static final RegExp _kanjiPattern = RegExp(r'[\u4E00-\u9FFF\u3400-\u4DBF々]');

  final String text;
  final Map<String, String> readings;
  final String? fullReading;
  final bool showFurigana;
  final TextStyle? style;
  final TextStyle? furiganaStyle;

  const FuriganaText({
    super.key,
    required this.text,
    required this.readings,
    this.fullReading,
    this.showFurigana = true,
    this.style,
    this.furiganaStyle,
  });

  /// Returns whether [value] contains at least one Kanji character.
  static bool containsKanji(String value) => _kanjiPattern.hasMatch(value);

  /// Returns whether [text] still contains Kanji characters not covered by [readings].
  static bool hasUnmatchedKanji(String text, Map<String, String> readings) {
    return segment(text, readings)
        .any((s) => s.reading == null && containsKanji(s.surface));
  }

  /// Splits [text] into plain runs and matched Kanji-word segments (longest match first).
  static List<({String surface, String? reading})> segment(
    String text,
    Map<String, String> readings,
  ) {
    if (text.isEmpty || readings.isEmpty) {
      return [(surface: text, reading: null)];
    }

    var maxLen = 0;
    for (final key in readings.keys) {
      if (key.length > maxLen) maxLen = key.length;
    }
    if (maxLen == 0) {
      return [(surface: text, reading: null)];
    }

    final segments = <({String surface, String? reading})>[];
    final plainBuffer = StringBuffer();
    var i = 0;

    while (i < text.length) {
      String? matchedWord;
      String? matchedReading;

      final remaining = text.length - i;
      final limit = math.min(maxLen, remaining);
      for (var len = limit; len >= 1; len--) {
        final candidate = text.substring(i, i + len);
        final reading = readings[candidate];
        if (reading != null && reading.isNotEmpty && containsKanji(candidate)) {
          matchedWord = candidate;
          matchedReading = reading;
          break;
        }
      }

      if (matchedWord != null && matchedReading != null) {
        if (plainBuffer.isNotEmpty) {
          segments.add((surface: plainBuffer.toString(), reading: null));
          plainBuffer.clear();
        }
        segments.add((surface: matchedWord, reading: matchedReading));
        i += matchedWord.length;
      } else {
        plainBuffer.write(text[i]);
        i++;
      }
    }

    if (plainBuffer.isNotEmpty) {
      segments.add((surface: plainBuffer.toString(), reading: null));
    }

    return segments;
  }

  static String _toHiragana(String input) {
    final buffer = StringBuffer();
    for (final code in input.runes) {
      if (code >= 0x30A1 && code <= 0x30F6) {
        buffer.writeCharCode(code - 0x60);
      } else {
        buffer.writeCharCode(code);
      }
    }
    return buffer.toString();
  }

  /// Aligns [text] against its complete [fullReading] so every Kanji run gets
  /// its exact reading, falling back to [segment] if alignment fails.
  static List<({String surface, String? reading})> segmentWithFullReading(
    String text,
    String fullReading,
    Map<String, String> readings,
  ) {
    if (text.isEmpty || fullReading.isEmpty || !containsKanji(text)) {
      return segment(text, readings);
    }

    // Tokenize into alternating Kanji runs and non-Kanji runs.
    final tokens = <({String text, bool isKanji})>[];
    final buf = StringBuffer();
    var currentIsKanji = containsKanji(text[0]);
    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      final isK = containsKanji(ch);
      if (isK != currentIsKanji && buf.isNotEmpty) {
        tokens.add((text: buf.toString(), isKanji: currentIsKanji));
        buf.clear();
        currentIsKanji = isK;
      }
      buf.write(ch);
    }
    if (buf.isNotEmpty) {
      tokens.add((text: buf.toString(), isKanji: currentIsKanji));
    }

    final normReading = _toHiragana(fullReading);
    final result = List<({String surface, String? reading})?>.filled(
      tokens.length,
      null,
    );

    bool solve(int tIdx, int rIdx) {
      if (tIdx == tokens.length) {
        return rIdx == fullReading.length;
      }
      final tok = tokens[tIdx];
      if (!tok.isKanji) {
        final normTok = _toHiragana(tok.text);
        if (rIdx + normTok.length > normReading.length) return false;
        if (normReading.substring(rIdx, rIdx + normTok.length) != normTok) {
          return false;
        }
        result[tIdx] = (surface: tok.text, reading: null);
        return solve(tIdx + 1, rIdx + normTok.length);
      }

      // Kanji run: prefer known dictionary reading if it matches at rIdx.
      final dictReading = readings[tok.text];
      if (dictReading != null && dictReading.isNotEmpty) {
        final normDict = _toHiragana(dictReading);
        if (rIdx + normDict.length <= normReading.length &&
            normReading.substring(rIdx, rIdx + normDict.length) == normDict) {
          result[tIdx] = (
            surface: tok.text,
            reading: fullReading.substring(rIdx, rIdx + normDict.length),
          );
          if (solve(tIdx + 1, rIdx + normDict.length)) return true;
        }
      }

      // Otherwise try lengths from 1 up to remaining characters.
      final maxConsume = fullReading.length - rIdx - (tokens.length - tIdx - 1);
      for (var len = 1; len <= maxConsume; len++) {
        result[tIdx] = (
          surface: tok.text,
          reading: fullReading.substring(rIdx, rIdx + len),
        );
        if (solve(tIdx + 1, rIdx + len)) return true;
      }
      return false;
    }

    if (solve(0, 0)) {
      return result.whereType<({String surface, String? reading})>().toList();
    }
    return segment(text, readings);
  }

  @override
  Widget build(BuildContext context) {
    final baseStyle = style ?? DefaultTextStyle.of(context).style;
    if (!showFurigana || !containsKanji(text)) {
      return Text(text, style: baseStyle);
    }

    final hasFull = fullReading != null && fullReading!.isNotEmpty;
    if (!hasFull && readings.isEmpty) {
      return Text(text, style: baseStyle);
    }

    final segments = hasFull
        ? segmentWithFullReading(text, fullReading!, readings)
        : segment(text, readings);
    final hasAnyReading = segments.any((s) => s.reading != null);
    if (!hasAnyReading) {
      return Text(text, style: baseStyle);
    }

    final baseFontSize = baseStyle.fontSize ?? 14;
    final defaultRubySize = math.max(11.0, baseFontSize * 0.62);
    final rubyStyle = furiganaStyle != null
        ? furiganaStyle!.copyWith(
            fontSize: math.max(11.0, furiganaStyle!.fontSize ?? defaultRubySize),
          )
        : baseStyle.copyWith(
            fontSize: defaultRubySize,
            height: 1.05,
            fontWeight: FontWeight.w500,
            color: Theme.of(context).colorScheme.primary,
          );

    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          style: baseStyle,
          children: [
            for (final seg in segments)
              if (seg.reading == null)
                TextSpan(text: seg.surface, style: baseStyle)
              else
                WidgetSpan(
                  alignment: PlaceholderAlignment.bottom,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ExcludeSemantics(
                          child: Text(
                            seg.reading!,
                            style: rubyStyle,
                          ),
                        ),
                        Text(
                          seg.surface,
                          style: baseStyle.copyWith(height: 1.15),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
