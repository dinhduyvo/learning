import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';

/// Result of grading a single user-drawn stroke against a reference stroke.
class StrokeMatchResult {
  final bool isMatch;
  final String? feedback;
  final double? accuracy;

  const StrokeMatchResult({
    required this.isMatch,
    this.feedback,
    this.accuracy,
  });
}

/// Loads KanjiVG normalized stroke-order polylines and grades freehand strokes.
class KanjiStrokeService {
  KanjiStrokeService._();

  static final KanjiStrokeService instance = KanjiStrokeService._();

  Map<String, List<List<Offset>>>? _cache;

  /// Whether stroke data has already been loaded into memory.
  bool get isLoaded => _cache != null;

  /// Loads stroke data from [assetPath] once and caches it in memory.
  Future<void> ensureLoaded({
    String assetPath = 'assets/data/kanji_strokes.json',
  }) async {
    if (_cache != null) return;
    final raw = await rootBundle.loadString(assetPath);
    loadFromJsonString(raw);
  }

  /// Parses and caches stroke data from a JSON string (useful for tests).
  void loadFromJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final strokesMap = decoded['strokes'] as Map<String, dynamic>? ?? {};
    final parsed = <String, List<List<Offset>>>{};

    for (final entry in strokesMap.entries) {
      final rawStrokes = entry.value as List<dynamic>;
      parsed[entry.key] = rawStrokes.map((stroke) {
        final pts = stroke as List<dynamic>;
        return pts.map((pt) {
          final pair = pt as List<dynamic>;
          return Offset(
            (pair[0] as num).toDouble(),
            (pair[1] as num).toDouble(),
          );
        }).toList(growable: false);
      }).toList(growable: false);
    }

    _cache = parsed;
  }

  /// Returns ordered normalized (`0..1`) strokes for [character], if available.
  List<List<Offset>>? getStrokes(String character) => _cache?[character];

  /// Evaluates whether [userStroke] matches [referenceStroke] in position,
  /// direction, and overall shape (both in normalized `0..1` coordinates).
  static StrokeMatchResult evaluateStroke({
    required List<Offset> userStroke,
    required List<Offset> referenceStroke,
  }) {
    if (userStroke.isEmpty || referenceStroke.isEmpty) {
      return const StrokeMatchResult(
        isMatch: false,
        feedback: 'Nét vẽ quá ngắn, hãy thử lại.',
      );
    }

    final refLength = _polylineLength(referenceStroke);
    final userLength = _polylineLength(userStroke);

    // Handle very short / dot strokes (e.g. '丶').
    if (refLength < 0.08) {
      final dStart = (userStroke.first - referenceStroke.first).distance;
      if (dStart <= 0.25 && userLength <= 0.25) {
        final pStart = (dStart / 0.25).clamp(0.0, 1.0);
        final pLen = ((userLength - refLength).abs() / 0.25).clamp(0.0, 1.0);
        final accuracy =
            (1.0 - (0.65 * pStart + 0.35 * pLen) * 0.6).clamp(0.0, 1.0);
        return StrokeMatchResult(isMatch: true, accuracy: accuracy);
      }
      return const StrokeMatchResult(
        isMatch: false,
        feedback: 'Vị trí nét chấm chưa đúng — hãy xem gợi ý số thứ tự nét.',
      );
    }

    if (userLength < 0.04) {
      return const StrokeMatchResult(
        isMatch: false,
        feedback: 'Nét vẽ quá ngắn so với nét mẫu.',
      );
    }

    final sampleCount = referenceStroke.length;
    final resampledUser = _resample(userStroke, sampleCount);

    final dStart = (resampledUser.first - referenceStroke.first).distance;
    if (dStart > 0.30) {
      return const StrokeMatchResult(
        isMatch: false,
        feedback: 'Điểm bắt đầu chưa đúng nét tiếp theo — xem số thứ tự gợi ý.',
      );
    }

    // Check overall stroke direction for strokes with clear start->end span.
    var cosSim = 1.0;
    final uVec = resampledUser.last - resampledUser.first;
    final rVec = referenceStroke.last - referenceStroke.first;
    if (uVec.distance > 0.05 && rVec.distance > 0.05) {
      cosSim =
          (uVec.dx * rVec.dx + uVec.dy * rVec.dy) /
          (uVec.distance * rVec.distance);
      if (cosSim < 0.25) {
        return const StrokeMatchResult(
          isMatch: false,
          feedback: 'Chưa đúng hướng viết — hãy viết theo chiều mũi tên gợi ý.',
        );
      }
    }

    final dEnd = (resampledUser.last - referenceStroke.last).distance;
    if (dEnd > 0.32) {
      return const StrokeMatchResult(
        isMatch: false,
        feedback: 'Điểm kết thúc chưa khớp nét mẫu — thử viết lại nét này.',
      );
    }

    var totalDist = 0.0;
    for (var i = 0; i < sampleCount; i++) {
      totalDist += (resampledUser[i] - referenceStroke[i]).distance;
    }
    final meanDist = totalDist / sampleCount;
    if (meanDist > 0.22) {
      return const StrokeMatchResult(
        isMatch: false,
        feedback: 'Hình dạng nét chưa khớp — hãy xem gợi ý và viết lại.',
      );
    }

    final pStart = (dStart / 0.30).clamp(0.0, 1.0);
    final pEnd = (dEnd / 0.32).clamp(0.0, 1.0);
    final pMean = (meanDist / 0.22).clamp(0.0, 1.0);
    final pDir = ((1.0 - cosSim) / 0.75).clamp(0.0, 1.0);
    final accuracy = (1.0 -
            (0.20 * pStart + 0.20 * pEnd + 0.40 * pMean + 0.20 * pDir) * 0.65)
        .clamp(0.0, 1.0);

    return StrokeMatchResult(isMatch: true, accuracy: accuracy);
  }

  static double _polylineLength(List<Offset> pts) {
    var total = 0.0;
    for (var i = 1; i < pts.length; i++) {
      total += (pts[i] - pts[i - 1]).distance;
    }
    return total;
  }

  static List<Offset> _resample(List<Offset> pts, int count) {
    if (pts.length == 1 || count <= 1) {
      return List<Offset>.filled(count, pts.first);
    }

    final dists = <double>[0.0];
    for (var i = 1; i < pts.length; i++) {
      dists.add(dists.last + (pts[i] - pts[i - 1]).distance);
    }
    final total = dists.last;
    if (total < 1e-6) {
      return List<Offset>.filled(count, pts.first);
    }

    final out = <Offset>[];
    for (var k = 0; k < count; k++) {
      final target = total * k / (count - 1);
      for (var i = 1; i < dists.length; i++) {
        if (dists[i] >= target - 1e-9) {
          final seg = dists[i] - dists[i - 1];
          final t = seg < 1e-9 ? 0.0 : (target - dists[i - 1]) / seg;
          final x =
              pts[i - 1].dx + t * (pts[i].dx - pts[i - 1].dx);
          final y =
              pts[i - 1].dy + t * (pts[i].dy - pts[i - 1].dy);
          out.add(Offset(
            math.max(0.0, math.min(1.0, x)),
            math.max(0.0, math.min(1.0, y)),
          ));
          break;
        }
      }
    }
    return out;
  }
}
