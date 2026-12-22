import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../core/db/app_database.dart';

/// Local-only CRUD repository for [TutorSessions] and [TutorTurns] (INV-5).
class TutorRepository {
  final AppDatabase _db;
  final Uuid _uuid;

  TutorRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  Future<TutorSession?> getSession({
    required String userId,
    required String lessonId,
  }) {
    return (_db.select(_db.tutorSessions)
          ..where((s) => s.userId.equals(userId) & s.lessonId.equals(lessonId)))
        .getSingleOrNull();
  }

  Future<TutorSession> getOrCreateSession({
    required String userId,
    required String lessonId,
    required String learnerSpeaker,
  }) async {
    final existing = await getSession(userId: userId, lessonId: lessonId);
    if (existing != null) return existing;

    final now = DateTime.now().toUtc();
    final id = _uuid.v4();
    await _db.into(_db.tutorSessions).insert(
          TutorSessionsCompanion.insert(
            id: id,
            userId: userId,
            lessonId: lessonId,
            learnerSpeaker: learnerSpeaker,
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
    return (_db.select(_db.tutorSessions)..where((s) => s.id.equals(id)))
        .getSingle();
  }

  Future<List<TutorTurn>> getTurns(String sessionId) {
    return (_db.select(_db.tutorTurns)
          ..where((t) => t.sessionId.equals(sessionId))
          ..orderBy([(t) => OrderingTerm.asc(t.turnIndex)]))
        .get();
  }

  Future<TutorTurn> appendTurn({
    required String sessionId,
    required String role,
    required String source,
    required String textJp,
    String reading = '',
    String translationVi = '',
    String correctionsJson = '[]',
    int? inputTokens,
    int? outputTokens,
    int? turnIndex,
  }) {
    return _db.transaction(() async {
      final resolvedIndex = turnIndex ?? await _nextTurnIndex(sessionId);
      final now = DateTime.now().toUtc();
      final id = _uuid.v4();

      await _db.into(_db.tutorTurns).insert(
            TutorTurnsCompanion.insert(
              id: id,
              sessionId: sessionId,
              turnIndex: resolvedIndex,
              role: role,
              source: source,
              textJp: textJp,
              reading: Value(reading),
              translationVi: Value(translationVi),
              correctionsJson: Value(correctionsJson),
              inputTokens: Value(inputTokens),
              outputTokens: Value(outputTokens),
              createdAt: Value(now),
            ),
          );

      await (_db.update(_db.tutorSessions)
            ..where((s) => s.id.equals(sessionId)))
          .write(TutorSessionsCompanion(updatedAt: Value(now)));

      return (_db.select(_db.tutorTurns)..where((t) => t.id.equals(id)))
          .getSingle();
    });
  }

  Future<void> updateSessionState({
    required String sessionId,
    int? scenarioCursor,
    String? summary,
  }) async {
    final now = DateTime.now().toUtc();
    await (_db.update(_db.tutorSessions)..where((s) => s.id.equals(sessionId)))
        .write(
      TutorSessionsCompanion(
        scenarioCursor:
            scenarioCursor != null ? Value(scenarioCursor) : const Value.absent(),
        summary: summary != null ? Value(summary) : const Value.absent(),
        updatedAt: Value(now),
      ),
    );
  }

  /// Clears all turns for [sessionId] and resets `scenarioCursor = 0` and
  /// `summary = ''` ("Bắt đầu lại").
  Future<void> resetSession(String sessionId) {
    return _db.transaction(() async {
      final now = DateTime.now().toUtc();
      await (_db.delete(_db.tutorTurns)
            ..where((t) => t.sessionId.equals(sessionId)))
          .go();
      await (_db.update(_db.tutorSessions)
            ..where((s) => s.id.equals(sessionId)))
          .write(
        TutorSessionsCompanion(
          scenarioCursor: const Value(0),
          summary: const Value(''),
          updatedAt: Value(now),
        ),
      );
    });
  }

  Future<int> _nextTurnIndex(String sessionId) async {
    final last = await (_db.select(_db.tutorTurns)
          ..where((t) => t.sessionId.equals(sessionId))
          ..orderBy([(t) => OrderingTerm.desc(t.turnIndex)])
          ..limit(1))
        .getSingleOrNull();
    return last == null ? 0 : last.turnIndex + 1;
  }
}
