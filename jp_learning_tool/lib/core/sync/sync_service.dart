import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../db/app_database.dart';
import '../../repositories/study_repository.dart';

/// Observable cloud-sync state for UI indicators.
enum SyncStatus { upToDate, pending, syncing, error }

/// Telemetry & outcome summary of a single [SyncService.syncAll] cycle.
class SyncResult {
  final int pushedCount;
  final int pulledCount;
  final int durationMs;
  final String? errorCode;
  final String? errorMessage;

  const SyncResult({
    required this.pushedCount,
    required this.pulledCount,
    required this.durationMs,
    this.errorCode,
    this.errorMessage,
  });

  bool get isSuccess => errorCode == null;
}

/// Network seam over Supabase PostgREST for bidirectional study delta sync.
abstract interface class SyncGateway {
  Future<void> upsertLessonProgress(List<Map<String, dynamic>> rows);
  Future<void> upsertSrsCards(List<Map<String, dynamic>> rows);
  Future<void> upsertItemMastery(List<Map<String, dynamic>> rows);
  Future<void> upsertUserGameStats(List<Map<String, dynamic>> rows);

  Future<List<Map<String, dynamic>>> fetchLessonProgressDelta({
    required String userId,
    DateTime? since,
  });

  Future<List<Map<String, dynamic>>> fetchSrsCardsDelta({
    required String userId,
    DateTime? since,
  });

  Future<List<Map<String, dynamic>>> fetchItemMasteryDelta({
    required String userId,
    DateTime? since,
  });

  Future<List<Map<String, dynamic>>> fetchUserGameStatsDelta({
    required String userId,
    DateTime? since,
  });
}

/// Production [SyncGateway] backed by [sb.SupabaseClient].
class SupabaseSyncGateway implements SyncGateway {
  final sb.SupabaseClient _client;

  SupabaseSyncGateway(this._client);

  void _requireSession() {
    if (_client.auth.currentSession == null) {
      throw const sb.AuthException(
        'Chưa có phiên đăng nhập Supabase hợp lệ.',
        statusCode: '401',
      );
    }
  }

  @override
  Future<void> upsertLessonProgress(List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) return;
    _requireSession();
    await _client
        .from('lesson_progress')
        .upsert(rows, onConflict: 'user_id,lesson_id');
  }

  @override
  Future<void> upsertSrsCards(List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) return;
    _requireSession();
    await _client
        .from('srs_cards')
        .upsert(rows, onConflict: 'user_id,item_type,item_id');
  }

  @override
  Future<void> upsertItemMastery(List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) return;
    _requireSession();
    await _client
        .from('item_mastery')
        .upsert(rows, onConflict: 'user_id,item_type,item_id');
  }

  @override
  Future<void> upsertUserGameStats(List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) return;
    _requireSession();
    await _client
        .from('user_game_stats')
        .upsert(rows, onConflict: 'user_id');
  }

  @override
  Future<List<Map<String, dynamic>>> fetchLessonProgressDelta({
    required String userId,
    DateTime? since,
  }) =>
      _fetchDelta(table: 'lesson_progress', userId: userId, since: since);

  @override
  Future<List<Map<String, dynamic>>> fetchSrsCardsDelta({
    required String userId,
    DateTime? since,
  }) =>
      _fetchDelta(table: 'srs_cards', userId: userId, since: since);

  @override
  Future<List<Map<String, dynamic>>> fetchItemMasteryDelta({
    required String userId,
    DateTime? since,
  }) =>
      _fetchDelta(table: 'item_mastery', userId: userId, since: since);

  @override
  Future<List<Map<String, dynamic>>> fetchUserGameStatsDelta({
    required String userId,
    DateTime? since,
  }) =>
      _fetchDelta(table: 'user_game_stats', userId: userId, since: since);

  Future<List<Map<String, dynamic>>> _fetchDelta({
    required String table,
    required String userId,
    DateTime? since,
  }) async {
    _requireSession();
    var query = _client.from(table).select().eq('user_id', userId);
    if (since != null) {
      query = query.gt('updated_at', since.toUtc().toIso8601String());
    }
    final data = await query.order('updated_at', ascending: true);
    return List<Map<String, dynamic>>.from(data);
  }
}

/// Single-flight bidirectional delta sync engine for `lesson_progress`, `srs_cards`,
/// and `item_mastery` between local Drift SQLite and Supabase Postgres.
class SyncService {
  final AppDatabase _db;
  final SyncGateway? gateway;
  final Duration debounceDuration;
  final void Function(SyncResult result)? onSyncComplete;
  final Future<void> Function(String userId)? onSyncProfile;

  Future<SyncResult>? _inFlightSync;
  bool _pendingResync = false;
  String? _pendingUserId;
  int _mutationEpoch = 0;
  int _syncGeneration = 0;
  bool _disposed = false;
  Timer? _debounceTimer;

  /// True when Supabase returned 401/expired JWT; pauses background/manual sync
  /// until the user re-authenticates via [clearSessionExpired].
  final ValueNotifier<bool> sessionExpired = ValueNotifier<bool>(false);

  /// Current sync state exposed for UI indicators (up-to-date, pending, syncing, error).
  final ValueNotifier<SyncStatus> syncStatus =
      ValueNotifier<SyncStatus>(SyncStatus.upToDate);

  /// Incremented whenever a sync cycle pulls and merges remote rows into local DB.
  final ValueNotifier<int> pulledDataVersion = ValueNotifier<int>(0);

  SyncService(
    this._db, {
    this.gateway,
    this.debounceDuration = const Duration(seconds: 2),
    this.onSyncComplete,
    this.onSyncProfile,
  });

  static String cursorKey(String userId) => 'last_synced_at_$userId';

  /// Clears the 401 session-expired pause flag after successful re-login.
  void clearSessionExpired() {
    if (_disposed) return;
    sessionExpired.value = false;
    if (syncStatus.value == SyncStatus.error) {
      syncStatus.value = SyncStatus.pending;
    }
  }

  /// Refreshes [syncStatus] from local dirty rows when idle.
  Future<void> refreshSyncStatus(String userId) async {
    if (_disposed || _inFlightSync != null) return;
    if (sessionExpired.value) {
      syncStatus.value = SyncStatus.error;
      return;
    }
    final dirty = await hasDirtyRows(userId);
    if (_disposed || _inFlightSync != null) return;
    if (dirty) {
      if (syncStatus.value == SyncStatus.upToDate) {
        syncStatus.value = SyncStatus.pending;
      }
    } else if (syncStatus.value != SyncStatus.error) {
      syncStatus.value = SyncStatus.upToDate;
    }
  }

  /// Returns `true` if [userId] has any unsynced (`isDirty = true`) study rows.
  Future<bool> hasDirtyRows(String userId) async {
    final dirtyProgress = await (_db.select(_db.lessonProgress)
          ..where((t) => t.userId.equals(userId) & t.isDirty.equals(true))
          ..limit(1))
        .getSingleOrNull();
    if (dirtyProgress != null) return true;

    final dirtySrs = await (_db.select(_db.srsCards)
          ..where((t) => t.userId.equals(userId) & t.isDirty.equals(true))
          ..limit(1))
        .getSingleOrNull();
    if (dirtySrs != null) return true;

    final dirtyMastery = await (_db.select(_db.itemMastery)
          ..where((t) => t.userId.equals(userId) & t.isDirty.equals(true))
          ..limit(1))
        .getSingleOrNull();
    if (dirtyMastery != null) return true;

    final dirtyGameStats = await (_db.select(_db.userGameStats)
          ..where((t) => t.userId.equals(userId) & t.isDirty.equals(true))
          ..limit(1))
        .getSingleOrNull();
    return dirtyGameStats != null;
  }

  /// Attempts a best-effort push of dirty rows for [userId] before logout,
  /// bounded by [timeout]. Returns `true` if no dirty rows remain or the push
  /// succeeded; returns `false` if dirty rows could not be pushed (offline,
  /// timeout, or expired session).
  Future<bool> pushBeforeLogout(
    String userId, {
    Duration timeout = const Duration(seconds: 3),
  }) async {
    cancelPendingSync();
    if (!await hasDirtyRows(userId)) return true;
    if (sessionExpired.value) return false;

    try {
      final result = await syncAll(userId).timeout(timeout);
      if (!result.isSuccess) return false;
      return !await hasDirtyRows(userId);
    } on TimeoutException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Records a local mutation so any in-flight push knows a newer edit occurred.
  void notifyMutation() {
    _mutationEpoch++;
    if (!_disposed &&
        _inFlightSync == null &&
        syncStatus.value == SyncStatus.upToDate) {
      syncStatus.value = SyncStatus.pending;
    }
  }

  /// Schedules a debounced sync for [userId] after [debounceDuration].
  void scheduleSync(String userId) {
    notifyMutation();
    if (gateway == null || sessionExpired.value) return;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(debounceDuration, () {
      unawaited(syncAll(userId));
    });
  }

  /// Cancels any pending debounced or queued resync (e.g., on logout).
  void cancelPendingSync() {
    _syncGeneration++;
    _debounceTimer?.cancel();
    _debounceTimer = null;
    _pendingResync = false;
    _pendingUserId = null;
  }

  /// Cancels any pending debounced sync timer and disposes notifiers.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    cancelPendingSync();
    sessionExpired.dispose();
    syncStatus.dispose();
    pulledDataVersion.dispose();
  }

  /// Runs a full push-dirty + delta-pull sync cycle for [userId].
  /// Concurrent calls coalesce and await the in-flight sync future.
  Future<SyncResult> syncAll(String userId) async {
    if (gateway == null) {
      return const SyncResult(pushedCount: 0, pulledCount: 0, durationMs: 0);
    }
    if (sessionExpired.value) {
      return const SyncResult(
        pushedCount: 0,
        pulledCount: 0,
        durationMs: 0,
        errorCode: 'auth_401',
        errorMessage: 'Phiên đăng nhập đã hết hạn.',
      );
    }

    if (_inFlightSync != null) {
      _pendingResync = true;
      _pendingUserId = userId;
      return _inFlightSync!;
    }

    if (!_disposed) {
      syncStatus.value = SyncStatus.syncing;
    }
    _inFlightSync = _runCoalescedSync(userId);
    try {
      return await _inFlightSync!;
    } finally {
      _inFlightSync = null;
    }
  }

  Future<SyncResult> _runCoalescedSync(String userId) async {
    var totalPushed = 0;
    var totalPulled = 0;
    var totalDurationMs = 0;
    late SyncResult lastResult;
    String? nextUserId = userId;
    do {
      _pendingResync = false;
      _pendingUserId = null;
      lastResult = await _syncOnce(nextUserId!);
      totalPushed += lastResult.pushedCount;
      totalPulled += lastResult.pulledCount;
      totalDurationMs += lastResult.durationMs;
      nextUserId = _pendingUserId ?? userId;
    } while (_pendingResync);

    if (!_disposed) {
      if (lastResult.errorCode != null || sessionExpired.value) {
        syncStatus.value = SyncStatus.error;
      } else {
        final stillDirty = await hasDirtyRows(userId);
        if (!_disposed) {
          syncStatus.value =
              stillDirty ? SyncStatus.pending : SyncStatus.upToDate;
        }
      }
    }

    return SyncResult(
      pushedCount: totalPushed,
      pulledCount: totalPulled,
      durationMs: totalDurationMs,
      errorCode: lastResult.errorCode,
      errorMessage: lastResult.errorMessage,
    );
  }

  Future<SyncResult> _syncOnce(String userId) async {
    final syncGen = _syncGeneration;
    final stopwatch = Stopwatch()..start();
    var pushedCount = 0;
    var pulledCount = 0;
    var reconciledCount = 0;
    String? errorCode;
    String? errorMessage;

    bool isStale() => _disposed || _syncGeneration != syncGen;

    try {
      final syncGateway = gateway!;
      final pushStartEpoch = _mutationEpoch;

      await onSyncProfile?.call(userId);

      // 1. Push local dirty rows for all user-owned sync tables.
      final dirtyProgress = await (_db.select(_db.lessonProgress)
            ..where((t) => t.userId.equals(userId) & t.isDirty.equals(true)))
          .get();
      final dirtySrs = await (_db.select(_db.srsCards)
            ..where((t) => t.userId.equals(userId) & t.isDirty.equals(true)))
          .get();
      final dirtyMastery = await (_db.select(_db.itemMastery)
            ..where((t) => t.userId.equals(userId) & t.isDirty.equals(true)))
          .get();
      final dirtyGameStats = await (_db.select(_db.userGameStats)
            ..where((t) => t.userId.equals(userId) & t.isDirty.equals(true)))
          .get();

      if (dirtyProgress.isNotEmpty) {
        await syncGateway.upsertLessonProgress(
          dirtyProgress.map(_lessonProgressToJson).toList(),
        );
      }
      if (dirtySrs.isNotEmpty) {
        await syncGateway.upsertSrsCards(
          dirtySrs.map(_srsCardToJson).toList(),
        );
      }
      if (dirtyMastery.isNotEmpty) {
        await syncGateway.upsertItemMastery(
          dirtyMastery.map(_itemMasteryToJson).toList(),
        );
      }
      if (dirtyGameStats.isNotEmpty) {
        await syncGateway.upsertUserGameStats(
          dirtyGameStats.map(_userGameStatToJson).toList(),
        );
      }

      // If a local mutation occurred while the push was in flight (even within
      // the same SQLite second), skip clearing isDirty and queue a resync.
      if (isStale()) {
        // Cancelled/disposed mid-flight (e.g., logout wipe); skip local writes.
      } else if (_mutationEpoch != pushStartEpoch) {
        _pendingResync = true;
        _pendingUserId = userId;
      } else {
        await _db.transaction(() async {
          for (final row in dirtyProgress) {
            await (_db.update(_db.lessonProgress)
                  ..where((t) =>
                      t.id.equals(row.id) & t.updatedAt.equals(row.updatedAt)))
                .write(const LessonProgressCompanion(isDirty: Value(false)));
          }
          for (final row in dirtySrs) {
            await (_db.update(_db.srsCards)
                  ..where((t) =>
                      t.id.equals(row.id) & t.updatedAt.equals(row.updatedAt)))
                .write(const SrsCardsCompanion(isDirty: Value(false)));
          }
          for (final row in dirtyMastery) {
            await (_db.update(_db.itemMastery)
                  ..where((t) =>
                      t.id.equals(row.id) & t.updatedAt.equals(row.updatedAt)))
                .write(const ItemMasteryCompanion(isDirty: Value(false)));
          }
          for (final row in dirtyGameStats) {
            await (_db.update(_db.userGameStats)
                  ..where((t) =>
                      t.id.equals(row.id) & t.updatedAt.equals(row.updatedAt)))
                .write(const UserGameStatsCompanion(isDirty: Value(false)));
          }
        });
      }

      pushedCount = dirtyProgress.length +
          dirtySrs.length +
          dirtyMastery.length +
          dirtyGameStats.length;

      // 2. Read per-user delta cursor from AppMetadata.
      final metaRow = await (_db.select(_db.appMetadata)
            ..where((m) => m.key.equals(cursorKey(userId))))
          .getSingleOrNull();
      final cursor =
          metaRow != null ? DateTime.tryParse(metaRow.value)?.toUtc() : null;

      // 3. Pull remote deltas since cursor.
      final remoteProgress = await syncGateway.fetchLessonProgressDelta(
        userId: userId,
        since: cursor,
      );
      final remoteSrs = await syncGateway.fetchSrsCardsDelta(
        userId: userId,
        since: cursor,
      );
      final remoteMastery = await syncGateway.fetchItemMasteryDelta(
        userId: userId,
        since: cursor,
      );
      final remoteGameStats = await syncGateway.fetchUserGameStatsDelta(
        userId: userId,
        since: cursor,
      );

      pulledCount = remoteProgress.length +
          remoteSrs.length +
          remoteMastery.length +
          remoteGameStats.length;

      // 4. Merge remote rows into Drift using LWW and advance cursor.
      if (!isStale()) {
        var maxServerUpdatedAt = cursor;
        await _db.transaction(() async {
          for (final row in remoteProgress) {
            maxServerUpdatedAt = _maxTimestamp(
              maxServerUpdatedAt,
              _parseUtcNullable(row['updated_at']),
            );
            await _mergeLessonProgress(userId, row);
          }
          for (final row in remoteSrs) {
            maxServerUpdatedAt = _maxTimestamp(
              maxServerUpdatedAt,
              _parseUtcNullable(row['updated_at']),
            );
            await _mergeSrsCard(userId, row);
          }
          for (final row in remoteMastery) {
            maxServerUpdatedAt = _maxTimestamp(
              maxServerUpdatedAt,
              _parseUtcNullable(row['updated_at']),
            );
            await _mergeItemMastery(userId, row);
          }
          for (final row in remoteGameStats) {
            maxServerUpdatedAt = _maxTimestamp(
              maxServerUpdatedAt,
              _parseUtcNullable(row['updated_at']),
            );
            await _mergeUserGameStat(userId, row);
          }

          if (maxServerUpdatedAt != null) {
            await _db.into(_db.appMetadata).insertOnConflictUpdate(
                  AppMetadataCompanion.insert(
                    key: cursorKey(userId),
                    value: maxServerUpdatedAt!.toUtc().toIso8601String(),
                  ),
                );
          }
        });

        if (!isStale()) {
          reconciledCount =
              await StudyRepository(_db).reconcileCompletedLessons(
            userId,
            notify: false,
          );
          if (reconciledCount > 0 && !isStale()) {
            _pendingResync = true;
            _pendingUserId = userId;
          }
        }
      }
    } on SocketException catch (e) {
      errorCode = 'network_offline';
      errorMessage = e.message;
    } on TimeoutException catch (e) {
      errorCode = 'network_timeout';
      errorMessage = e.message;
    } on sb.AuthException catch (e) {
      if (_isUnauthorizedAuth(e)) {
        errorCode = 'auth_401';
        if (!isStale()) {
          sessionExpired.value = true;
          cancelPendingSync();
        }
      } else {
        errorCode = 'auth_${e.statusCode ?? 'error'}';
      }
      errorMessage = e.message;
    } on sb.PostgrestException catch (e) {
      if (_isUnauthorizedPostgrest(e)) {
        errorCode = 'auth_401';
        if (!isStale()) {
          sessionExpired.value = true;
          cancelPendingSync();
        }
      } else {
        errorCode = 'postgrest_${e.code ?? 'error'}';
      }
      errorMessage = e.message;
    } catch (e) {
      errorCode = 'unknown_error';
      errorMessage = e.toString();
    }

    stopwatch.stop();
    final result = SyncResult(
      pushedCount: pushedCount,
      pulledCount: pulledCount,
      durationMs: stopwatch.elapsedMilliseconds,
      errorCode: errorCode,
      errorMessage: errorMessage,
    );

    debugPrint(
      '[SyncService] userId=$userId durationMs=${result.durationMs} '
      'pushed=${result.pushedCount} pulled=${result.pulledCount} '
      'reconciled=$reconciledCount errorCode=${result.errorCode ?? 'none'}',
    );
    if (!isStale()) {
      if (errorCode == null && (pulledCount > 0 || reconciledCount > 0)) {
        pulledDataVersion.value++;
      }
      onSyncComplete?.call(result);
    }
    return result;
  }

  Future<void> _mergeLessonProgress(
    String userId,
    Map<String, dynamic> row,
  ) async {
    final lessonId = row['lesson_id'] as String;
    final clientUpdatedAt =
        _parseUtcNullable(row['client_updated_at']) ??
            _parseUtcNullable(row['updated_at']) ??
            DateTime.now().toUtc();
    final deletedAt = _parseUtcNullable(row['deleted_at']);

    final local = await (_db.select(_db.lessonProgress)
          ..where((t) => t.userId.equals(userId) & t.lessonId.equals(lessonId)))
        .getSingleOrNull();

    if (local != null) {
      if (local.isDirty && !local.updatedAt.toUtc().isBefore(clientUpdatedAt)) {
        return;
      }
      await (_db.update(_db.lessonProgress)
            ..where((t) => t.id.equals(local.id)))
          .write(
        LessonProgressCompanion(
          status: Value(row['status'] as String? ?? 'not_started'),
          quizScore: Value((row['quiz_score'] as num?)?.toInt()),
          kaiwaDone: Value(row['kaiwa_done'] as bool? ?? false),
          readingDone: Value(row['reading_done'] as bool? ?? false),
          updatedAt: Value(clientUpdatedAt),
          isDirty: const Value(false),
          deletedAt: Value(deletedAt),
        ),
      );
      return;
    }

    await _db.into(_db.lessonProgress).insert(
          LessonProgressCompanion.insert(
            id: row['id'] as String,
            userId: userId,
            lessonId: lessonId,
            status: Value(row['status'] as String? ?? 'not_started'),
            quizScore: Value((row['quiz_score'] as num?)?.toInt()),
            kaiwaDone: Value(row['kaiwa_done'] as bool? ?? false),
            readingDone: Value(row['reading_done'] as bool? ?? false),
            updatedAt: Value(clientUpdatedAt),
            isDirty: const Value(false),
            deletedAt: Value(deletedAt),
          ),
        );
  }

  Future<void> _mergeSrsCard(
    String userId,
    Map<String, dynamic> row,
  ) async {
    final itemType = row['item_type'] as String;
    final itemId = row['item_id'] as String;
    final clientUpdatedAt =
        _parseUtcNullable(row['client_updated_at']) ??
            _parseUtcNullable(row['updated_at']) ??
            DateTime.now().toUtc();
    final deletedAt = _parseUtcNullable(row['deleted_at']);
    final nextReviewAt =
        _parseUtcNullable(row['next_review_at']) ?? DateTime.now().toUtc();

    final local = await (_db.select(_db.srsCards)
          ..where((t) =>
              t.userId.equals(userId) &
              t.itemType.equals(itemType) &
              t.itemId.equals(itemId)))
        .getSingleOrNull();

    if (local != null) {
      if (local.isDirty && !local.updatedAt.toUtc().isBefore(clientUpdatedAt)) {
        return;
      }
      await (_db.update(_db.srsCards)..where((t) => t.id.equals(local.id)))
          .write(
        SrsCardsCompanion(
          easeFactor: Value((row['ease_factor'] as num?)?.toDouble() ?? 2.5),
          intervalDays: Value((row['interval_days'] as num?)?.toInt() ?? 0),
          repetitions: Value((row['repetitions'] as num?)?.toInt() ?? 0),
          nextReviewAt: Value(nextReviewAt),
          updatedAt: Value(clientUpdatedAt),
          isDirty: const Value(false),
          deletedAt: Value(deletedAt),
        ),
      );
      return;
    }

    await _db.into(_db.srsCards).insert(
          SrsCardsCompanion.insert(
            id: row['id'] as String,
            userId: userId,
            itemType: itemType,
            itemId: itemId,
            easeFactor: Value((row['ease_factor'] as num?)?.toDouble() ?? 2.5),
            intervalDays: Value((row['interval_days'] as num?)?.toInt() ?? 0),
            repetitions: Value((row['repetitions'] as num?)?.toInt() ?? 0),
            nextReviewAt: nextReviewAt,
            updatedAt: Value(clientUpdatedAt),
            isDirty: const Value(false),
            deletedAt: Value(deletedAt),
          ),
        );
  }

  Future<void> _mergeItemMastery(
    String userId,
    Map<String, dynamic> row,
  ) async {
    final itemType = row['item_type'] as String;
    final itemId = row['item_id'] as String;
    final clientUpdatedAt =
        _parseUtcNullable(row['client_updated_at']) ??
            _parseUtcNullable(row['updated_at']) ??
            DateTime.now().toUtc();
    final deletedAt = _parseUtcNullable(row['deleted_at']);

    final local = await (_db.select(_db.itemMastery)
          ..where((t) =>
              t.userId.equals(userId) &
              t.itemType.equals(itemType) &
              t.itemId.equals(itemId)))
        .getSingleOrNull();

    if (local != null) {
      if (local.isDirty && !local.updatedAt.toUtc().isBefore(clientUpdatedAt)) {
        return;
      }
      await (_db.update(_db.itemMastery)..where((t) => t.id.equals(local.id)))
          .write(
        ItemMasteryCompanion(
          isDone: Value(row['is_done'] as bool? ?? false),
          isFavorite: Value(row['is_favorite'] as bool? ?? false),
          updatedAt: Value(clientUpdatedAt),
          isDirty: const Value(false),
          deletedAt: Value(deletedAt),
        ),
      );
      return;
    }

    await _db.into(_db.itemMastery).insert(
          ItemMasteryCompanion.insert(
            id: row['id'] as String,
            userId: userId,
            itemType: itemType,
            itemId: itemId,
            isDone: Value(row['is_done'] as bool? ?? false),
            isFavorite: Value(row['is_favorite'] as bool? ?? false),
            updatedAt: Value(clientUpdatedAt),
            isDirty: const Value(false),
            deletedAt: Value(deletedAt),
          ),
        );
  }

  Future<void> _mergeUserGameStat(
    String userId,
    Map<String, dynamic> row,
  ) async {
    final clientUpdatedAt =
        _parseUtcNullable(row['client_updated_at']) ??
            _parseUtcNullable(row['updated_at']) ??
            DateTime.now().toUtc();
    final deletedAt = _parseUtcNullable(row['deleted_at']);

    final local = await (_db.select(_db.userGameStats)
          ..where((t) => t.userId.equals(userId)))
        .getSingleOrNull();

    if (local != null) {
      if (local.isDirty && !local.updatedAt.toUtc().isBefore(clientUpdatedAt)) {
        return;
      }
      await (_db.update(_db.userGameStats)
            ..where((t) => t.id.equals(local.id)))
          .write(
        UserGameStatsCompanion(
          xp: Value((row['xp'] as num?)?.toInt() ?? 0),
          currentStreak: Value((row['current_streak'] as num?)?.toInt() ?? 0),
          longestStreak: Value((row['longest_streak'] as num?)?.toInt() ?? 0),
          lastPlayedDate: Value(row['last_played_date'] as String?),
          dailyQuestDate: Value(row['daily_quest_date'] as String?),
          updatedAt: Value(clientUpdatedAt),
          isDirty: const Value(false),
          deletedAt: Value(deletedAt),
        ),
      );
      return;
    }

    await _db.into(_db.userGameStats).insert(
          UserGameStatsCompanion.insert(
            id: row['id'] as String,
            userId: userId,
            xp: Value((row['xp'] as num?)?.toInt() ?? 0),
            currentStreak: Value((row['current_streak'] as num?)?.toInt() ?? 0),
            longestStreak: Value((row['longest_streak'] as num?)?.toInt() ?? 0),
            lastPlayedDate: Value(row['last_played_date'] as String?),
            dailyQuestDate: Value(row['daily_quest_date'] as String?),
            updatedAt: Value(clientUpdatedAt),
            isDirty: const Value(false),
            deletedAt: Value(deletedAt),
          ),
        );
  }

  Map<String, dynamic> _lessonProgressToJson(LessonProgressData row) => {
        'id': row.id,
        'user_id': row.userId,
        'lesson_id': row.lessonId,
        'status': row.status,
        'quiz_score': row.quizScore,
        'kaiwa_done': row.kaiwaDone,
        'reading_done': row.readingDone,
        'client_updated_at': row.updatedAt.toUtc().toIso8601String(),
        'deleted_at': row.deletedAt?.toUtc().toIso8601String(),
      };

  Map<String, dynamic> _srsCardToJson(SrsCard row) => {
        'id': row.id,
        'user_id': row.userId,
        'item_type': row.itemType,
        'item_id': row.itemId,
        'ease_factor': row.easeFactor,
        'interval_days': row.intervalDays,
        'repetitions': row.repetitions,
        'next_review_at': row.nextReviewAt.toUtc().toIso8601String(),
        'client_updated_at': row.updatedAt.toUtc().toIso8601String(),
        'deleted_at': row.deletedAt?.toUtc().toIso8601String(),
      };

  Map<String, dynamic> _itemMasteryToJson(ItemMasteryData row) => {
        'id': row.id,
        'user_id': row.userId,
        'item_type': row.itemType,
        'item_id': row.itemId,
        'is_done': row.isDone,
        'is_favorite': row.isFavorite,
        'client_updated_at': row.updatedAt.toUtc().toIso8601String(),
        'deleted_at': row.deletedAt?.toUtc().toIso8601String(),
      };

  Map<String, dynamic> _userGameStatToJson(UserGameStat row) => {
        'id': row.id,
        'user_id': row.userId,
        'xp': row.xp,
        'current_streak': row.currentStreak,
        'longest_streak': row.longestStreak,
        'last_played_date': row.lastPlayedDate,
        'daily_quest_date': row.dailyQuestDate,
        'client_updated_at': row.updatedAt.toUtc().toIso8601String(),
        'deleted_at': row.deletedAt?.toUtc().toIso8601String(),
      };

  DateTime? _parseUtcNullable(dynamic value) {
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value)?.toUtc();
  }

  DateTime? _maxTimestamp(DateTime? current, DateTime? candidate) {
    if (candidate == null) return current;
    if (current == null || candidate.isAfter(current)) return candidate;
    return current;
  }

  bool _isUnauthorizedAuth(sb.AuthException e) {
    final status = e.statusCode?.trim();
    final msg = e.message.toLowerCase();
    return status == '401' ||
        msg.contains('401') ||
        msg.contains('jwt expired') ||
        msg.contains('token has expired');
  }

  bool _isUnauthorizedPostgrest(sb.PostgrestException e) {
    final code = e.code?.trim().toUpperCase();
    final msg = e.message.toLowerCase();
    return code == '401' ||
        code == 'PGRST301' ||
        msg.contains('401') ||
        msg.contains('jwt expired');
  }
}
