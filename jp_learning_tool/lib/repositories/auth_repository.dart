import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../core/db/app_database.dart';
import '../core/session/session_service.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);

  @override
  String toString() => message;
}

class AuthGatewayResult {
  final String userId;
  final String email;
  final Map<String, dynamic>? profile;

  const AuthGatewayResult({
    required this.userId,
    required this.email,
    this.profile,
  });
}

/// Gateway abstraction over Supabase Auth & `profiles` table for testability.
abstract interface class AuthGateway {
  String? get currentUserId;
  String? get currentUserEmail;

  Future<AuthGatewayResult> signUp({
    required String email,
    required String password,
    required String displayName,
    required String targetLevel,
  });

  Future<AuthGatewayResult> signInWithPassword({
    required String email,
    required String password,
  });

  Future<Map<String, dynamic>?> fetchProfile(String userId);

  Future<void> upsertProfile(Map<String, dynamic> data);

  Future<void> signOut();
}

/// Production [AuthGateway] backed by [sb.SupabaseClient].
class SupabaseAuthGateway implements AuthGateway {
  final sb.SupabaseClient? _explicitClient;

  SupabaseAuthGateway([this._explicitClient]);

  sb.SupabaseClient get _client {
    if (_explicitClient != null) return _explicitClient;
    try {
      return sb.Supabase.instance.client;
    } catch (_) {
      throw AuthException(
        'Ứng dụng chưa được cấu hình kết nối máy chủ (SUPABASE_URL).',
      );
    }
  }

  sb.SupabaseClient? get _clientOrNull {
    if (_explicitClient != null) return _explicitClient;
    try {
      return sb.Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  @override
  String? get currentUserId => _clientOrNull?.auth.currentUser?.id;

  @override
  String? get currentUserEmail => _clientOrNull?.auth.currentUser?.email;

  @override
  Future<AuthGatewayResult> signUp({
    required String email,
    required String password,
    required String displayName,
    required String targetLevel,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {
        'display_name': displayName,
        'target_level': targetLevel,
      },
    );
    final user = response.user;
    if (user == null) {
      throw AuthException('Không thể tạo tài khoản. Vui lòng thử lại.');
    }

    Map<String, dynamic>? profile;
    if (response.session != null) {
      profile = await fetchProfile(user.id);
      if (targetLevel != 'N5' &&
          (profile == null || profile['target_level'] != targetLevel)) {
        await upsertProfile({
          'id': user.id,
          'display_name': displayName,
          'target_level': targetLevel,
          'needs_onboarding': true,
          'client_updated_at': DateTime.now().toUtc().toIso8601String(),
        });
        profile = await fetchProfile(user.id);
      }
    }

    return AuthGatewayResult(
      userId: user.id,
      email: user.email ?? email,
      profile: profile,
    );
  }

  @override
  Future<AuthGatewayResult> signInWithPassword({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    final user = response.user;
    if (user == null) {
      throw AuthException('Email hoặc mật khẩu không đúng.');
    }

    Map<String, dynamic>? profile;
    try {
      profile = await fetchProfile(user.id);
    } catch (_) {
      // Allow sign-in to proceed with local cache if profile fetch fails transiently.
    }

    return AuthGatewayResult(
      userId: user.id,
      email: user.email ?? email,
      profile: profile,
    );
  }

  @override
  Future<Map<String, dynamic>?> fetchProfile(String userId) async {
    return await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
  }

  @override
  Future<void> upsertProfile(Map<String, dynamic> data) async {
    await _client.from('profiles').upsert(data, onConflict: 'id');
  }

  @override
  Future<void> signOut() async {
    await _client.auth.signOut();
  }
}

/// Handles Supabase Email + Password authentication and local Drift `Users` profile caching.
class AuthRepository {
  final AppDatabase _db;
  final SessionService _session;
  final AuthGateway _gateway;

  AuthRepository(
    this._db,
    this._session, {
    sb.SupabaseClient? supabaseClient,
    AuthGateway? gateway,
  }) : _gateway = gateway ?? SupabaseAuthGateway(supabaseClient);

  static bool _isValidEmail(String email) {
    final trimmed = email.trim();
    final atIndex = trimmed.indexOf('@');
    if (atIndex <= 0) return false;
    final domain = trimmed.substring(atIndex + 1);
    return domain.contains('.') && !domain.startsWith('.') && !domain.endsWith('.');
  }

  Future<User> register({
    required String email,
    required String password,
    required String displayName,
    String targetLevel = 'N5',
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!_isValidEmail(normalizedEmail)) {
      throw AuthException('Vui lòng nhập địa chỉ email hợp lệ.');
    }
    if (password.length < 6) {
      throw AuthException('Mật khẩu phải có ít nhất 6 ký tự.');
    }

    final resolvedName = displayName.trim().isEmpty
        ? normalizedEmail.split('@').first
        : displayName.trim();

    try {
      final result = await _gateway.signUp(
        email: normalizedEmail,
        password: password,
        displayName: resolvedName,
        targetLevel: targetLevel,
      );

      final user = await _cacheProfileInDrift(
        userId: result.userId,
        email: result.email.isEmpty ? normalizedEmail : result.email,
        fallbackDisplayName: resolvedName,
        fallbackTargetLevel: targetLevel,
        fallbackNeedsOnboarding: true,
        profile: result.profile,
      );

      await _session.setCurrentUserId(user.id);
      await _session.setNeedsCourseOnboarding(user.id, user.needsOnboarding);
      return user;
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException(_mapAuthError(e, isRegister: true));
    }
  }

  Future<User> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!_isValidEmail(normalizedEmail)) {
      throw AuthException('Vui lòng nhập địa chỉ email hợp lệ.');
    }
    if (password.isEmpty) {
      throw AuthException('Vui lòng nhập mật khẩu.');
    }

    try {
      final result = await _gateway.signInWithPassword(
        email: normalizedEmail,
        password: password,
      );

      final existingLocal = await (_db.select(_db.users)
            ..where((u) => u.id.equals(result.userId)))
          .getSingleOrNull();

      final user = await _cacheProfileInDrift(
        userId: result.userId,
        email: result.email.isEmpty ? normalizedEmail : result.email,
        fallbackDisplayName:
            existingLocal?.displayName ?? normalizedEmail.split('@').first,
        fallbackTargetLevel: existingLocal?.targetLevel ?? 'N5',
        fallbackNeedsOnboarding: existingLocal?.needsOnboarding ?? false,
        existingLocal: existingLocal,
        profile: result.profile,
      );

      await _session.setCurrentUserId(user.id);
      await _session.setNeedsCourseOnboarding(user.id, user.needsOnboarding);
      return user;
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException(_mapAuthError(e, isRegister: false));
    }
  }

  Future<User?> getCurrentUser() async {
    final userId = _gateway.currentUserId ?? await _session.getCurrentUserId();
    if (userId == null) return null;

    var user = await (_db.select(_db.users)..where((u) => u.id.equals(userId)))
        .getSingleOrNull();

    if (user == null && _gateway.currentUserId != null) {
      user = await refreshProfileFromCloud(userId);
    }
    return user;
  }

  /// Pushes local dirty `Users` row to Supabase `profiles` when an active
  /// session exists for [userId].
  Future<void> pushDirtyProfileIfNeeded(String userId) async {
    if (_gateway.currentUserId != userId) return;
    final local = await (_db.select(_db.users)..where((u) => u.id.equals(userId)))
        .getSingleOrNull();
    if (local == null || !local.isDirty) return;

    await _gateway.upsertProfile({
      'id': local.id,
      'display_name': local.displayName,
      'target_level': local.targetLevel,
      'needs_onboarding': local.needsOnboarding,
      'theme_mode': local.themeMode,
      'show_reading': local.showReading,
      'show_meaning_vi': local.showMeaningVi,
      'client_updated_at': local.updatedAt.toUtc().toIso8601String(),
    });
    await (_db.update(_db.users)
          ..where((u) => u.id.equals(userId) & u.updatedAt.equals(local.updatedAt)))
        .write(const UsersCompanion(isDirty: Value(false)));
  }

  /// Fetches the latest `profiles` row from Supabase and updates local Drift cache
  /// when local state is not dirty. Returns `null` on network/auth failure (INV-1).
  Future<User?> refreshProfileFromCloud(String userId) async {
    try {
      await pushDirtyProfileIfNeeded(userId);
      final profile = await _gateway.fetchProfile(userId);
      if (profile == null) return null;

      final existing = await (_db.select(_db.users)
            ..where((u) => u.id.equals(userId)))
          .getSingleOrNull();
      if (existing != null && existing.isDirty) {
        return existing;
      }

      final email = _gateway.currentUserEmail ??
          existing?.email ??
          '$userId@local.invalid';
      final user = await _cacheProfileInDrift(
        userId: userId,
        email: email,
        fallbackDisplayName:
            existing?.displayName ?? email.split('@').first,
        fallbackTargetLevel: existing?.targetLevel ?? 'N5',
        fallbackNeedsOnboarding: existing?.needsOnboarding ?? false,
        existingLocal: existing,
        profile: profile,
      );
      await _session.setCurrentUserId(user.id);
      await _session.setNeedsCourseOnboarding(user.id, user.needsOnboarding);
      return user;
    } catch (_) {
      return null;
    }
  }

  Future<bool> needsCourseOnboarding(String userId) async {
    final user = await (_db.select(_db.users)..where((u) => u.id.equals(userId)))
        .getSingleOrNull();
    if (user != null) {
      return user.needsOnboarding;
    }
    return _session.needsCourseOnboarding(userId);
  }

  Future<User> completeCourseOnboarding(String userId, String level) async {
    await _session.setNeedsCourseOnboarding(userId, false);
    return syncProfilePreferences(
      userId,
      targetLevel: level,
      needsOnboarding: false,
    );
  }

  Future<void> updateTargetLevel(String userId, String level) async {
    await syncProfilePreferences(userId, targetLevel: level);
  }

  /// Persists profile/display preferences to local Drift immediately (INV-1),
  /// then upserts `profiles` on Supabase. Keeps `isDirty = true` on network failure.
  Future<User> syncProfilePreferences(
    String userId, {
    String? targetLevel,
    bool? needsOnboarding,
    String? themeMode,
    bool? showReading,
    bool? showMeaningVi,
  }) async {
    final now = DateTime.now().toUtc();
    await (_db.update(_db.users)..where((u) => u.id.equals(userId))).write(
      UsersCompanion(
        targetLevel:
            targetLevel != null ? Value(targetLevel) : const Value.absent(),
        needsOnboarding: needsOnboarding != null
            ? Value(needsOnboarding)
            : const Value.absent(),
        themeMode:
            themeMode != null ? Value(themeMode) : const Value.absent(),
        showReading:
            showReading != null ? Value(showReading) : const Value.absent(),
        showMeaningVi:
            showMeaningVi != null ? Value(showMeaningVi) : const Value.absent(),
        updatedAt: Value(now),
        isDirty: const Value(true),
      ),
    );

    final updated = await (_db.select(_db.users)
          ..where((u) => u.id.equals(userId)))
        .getSingle();

    try {
      await _gateway.upsertProfile({
        'id': updated.id,
        'display_name': updated.displayName,
        'target_level': updated.targetLevel,
        'needs_onboarding': updated.needsOnboarding,
        'theme_mode': updated.themeMode,
        'show_reading': updated.showReading,
        'show_meaning_vi': updated.showMeaningVi,
        'client_updated_at': updated.updatedAt.toUtc().toIso8601String(),
      });
      await (_db.update(_db.users)
            ..where((u) => u.id.equals(userId) & u.updatedAt.equals(now)))
          .write(
        const UsersCompanion(isDirty: Value(false)),
      );
      return await (_db.select(_db.users)..where((u) => u.id.equals(userId)))
          .getSingle();
    } catch (_) {
      // INV-1: Keep local changes & isDirty = true on offline/network errors.
      return updated;
    }
  }

  Future<void> logout() async {
    try {
      await _gateway.signOut();
    } catch (_) {
      // Allow local logout even if offline.
    }
    await _db.transaction(() async {
      await _db.delete(_db.tutorTurns).go();
      await _db.delete(_db.tutorSessions).go();
      await _db.delete(_db.userGameStats).go();
      await _db.delete(_db.itemMastery).go();
      await _db.delete(_db.srsCards).go();
      await _db.delete(_db.lessonProgress).go();
      await _db.delete(_db.users).go();
      await (_db.delete(_db.appMetadata)
            ..where((m) => m.key.like('last_synced_at_%')))
          .go();
    });
    await _session.clearSession();
  }

  Future<User> _cacheProfileInDrift({
    required String userId,
    required String email,
    required String fallbackDisplayName,
    required String fallbackTargetLevel,
    required bool fallbackNeedsOnboarding,
    User? existingLocal,
    Map<String, dynamic>? profile,
  }) async {
    if (existingLocal != null && existingLocal.isDirty) {
      return existingLocal;
    }

    final now = DateTime.now().toUtc();
    final displayName = (profile?['display_name'] as String?)?.trim();
    final targetLevel = profile?['target_level'] as String?;
    final needsOnboarding = profile?['needs_onboarding'] as bool?;
    final themeMode = profile?['theme_mode'] as String?;
    final showReading = profile?['show_reading'] as bool?;
    final showMeaningVi = profile?['show_meaning_vi'] as bool?;

    await _db.into(_db.users).insertOnConflictUpdate(
          UsersCompanion.insert(
            id: userId,
            email: email.trim().toLowerCase(),
            displayName: (displayName != null && displayName.isNotEmpty)
                ? displayName
                : fallbackDisplayName,
            targetLevel: Value(targetLevel ?? fallbackTargetLevel),
            needsOnboarding:
                Value(needsOnboarding ?? fallbackNeedsOnboarding),
            themeMode:
                Value(themeMode ?? existingLocal?.themeMode ?? 'system'),
            showReading: Value(showReading ?? existingLocal?.showReading ?? true),
            showMeaningVi:
                Value(showMeaningVi ?? existingLocal?.showMeaningVi ?? true),
            updatedAt: Value(now),
            isDirty: Value(
              profile == null ? (existingLocal?.isDirty ?? false) : false,
            ),
          ),
        );

    return (_db.select(_db.users)..where((u) => u.id.equals(userId)))
        .getSingle();
  }

  String _mapAuthError(Object error, {required bool isRegister}) {
    if (error is SocketException || error is TimeoutException) {
      return 'Không có kết nối mạng. Vui lòng kiểm tra Internet và thử lại.';
    }

    if (error is sb.AuthException) {
      final msg = error.message.toLowerCase();
      final status = error.statusCode;

      if (msg.contains('invalid login credentials') ||
          msg.contains('invalid_credentials')) {
        return 'Email hoặc mật khẩu không đúng.';
      }
      if (msg.contains('already registered') ||
          msg.contains('already been registered') ||
          msg.contains('user_already_exists')) {
        return 'Email này đã được đăng ký.';
      }
      if (msg.contains('password') &&
          (msg.contains('at least') ||
              msg.contains('weak') ||
              msg.contains('6'))) {
        return 'Mật khẩu phải có ít nhất 6 ký tự.';
      }
      if (msg.contains('unable to validate email') ||
          msg.contains('invalid email') ||
          msg.contains('email_address_invalid')) {
        return 'Địa chỉ email không hợp lệ.';
      }
      if (status == '429' || msg.contains('rate limit')) {
        return 'Bạn thao tác quá nhanh. Vui lòng thử lại sau.';
      }
      if (msg.contains('email not confirmed')) {
        return 'Email chưa được xác nhận. Vui lòng kiểm tra hộp thư.';
      }
      if (msg.contains('network') ||
          msg.contains('socket') ||
          msg.contains('timeout') ||
          msg.contains('failed host lookup')) {
        return 'Không có kết nối mạng. Vui lòng kiểm tra Internet và thử lại.';
      }
    }

    final text = error.toString().toLowerCase();
    if (text.contains('socketexception') ||
        text.contains('clientexception') ||
        text.contains('failed host lookup') ||
        text.contains('timed out') ||
        text.contains('connection refused')) {
      return 'Không có kết nối mạng. Vui lòng kiểm tra Internet và thử lại.';
    }

    return isRegister
        ? 'Đăng ký thất bại. Vui lòng thử lại.'
        : 'Đăng nhập thất bại. Vui lòng thử lại.';
  }
}
