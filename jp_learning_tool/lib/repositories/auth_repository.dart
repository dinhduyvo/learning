import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../core/db/app_database.dart';
import '../core/session/session_service.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);

  @override
  String toString() => message;
}

/// Handles local user registration, sign-in, and profile updates.
class AuthRepository {
  final AppDatabase _db;
  final SessionService _session;
  final Uuid _uuid = const Uuid();

  AuthRepository(this._db, this._session);

  Future<User> register({
    required String username,
    required String password,
    required String displayName,
    String targetLevel = 'N5',
  }) async {
    final normalizedUsername = username.trim().toLowerCase();
    if (normalizedUsername.isEmpty || password.length < 4) {
      throw AuthException('Tên đăng nhập không được trống và mật khẩu tối thiểu 4 ký tự.');
    }

    final existing = await (_db.select(_db.users)
          ..where((u) => u.username.equals(normalizedUsername)))
        .getSingleOrNull();
    if (existing != null) {
      throw AuthException('Tên đăng nhập đã tồn tại.');
    }

    final salt = _generateSalt();
    final hash = _hashPassword(password, salt);
    final userId = _uuid.v4();

    await _db.into(_db.users).insert(
          UsersCompanion.insert(
            id: userId,
            username: normalizedUsername,
            passwordHash: hash,
            salt: salt,
            displayName: displayName.trim().isEmpty
                ? normalizedUsername
                : displayName.trim(),
            targetLevel: Value(targetLevel),
          ),
        );

    await _session.setCurrentUserId(userId);
    await _session.setNeedsCourseOnboarding(userId, true);
    return (_db.select(_db.users)..where((u) => u.id.equals(userId))).getSingle();
  }

  Future<User> login({
    required String username,
    required String password,
  }) async {
    final normalizedUsername = username.trim().toLowerCase();
    final user = await (_db.select(_db.users)
          ..where((u) => u.username.equals(normalizedUsername)))
        .getSingleOrNull();

    if (user == null || _hashPassword(password, user.salt) != user.passwordHash) {
      throw AuthException('Sai tên đăng nhập hoặc mật khẩu.');
    }

    await _session.setCurrentUserId(user.id);
    await _session.setNeedsCourseOnboarding(user.id, false);
    return user;
  }

  Future<User?> getCurrentUser() async {
    final userId = await _session.getCurrentUserId();
    if (userId == null) return null;
    return (_db.select(_db.users)..where((u) => u.id.equals(userId)))
        .getSingleOrNull();
  }

  Future<bool> needsCourseOnboarding(String userId) =>
      _session.needsCourseOnboarding(userId);

  Future<User> completeCourseOnboarding(String userId, String level) async {
    await updateTargetLevel(userId, level);
    await _session.setNeedsCourseOnboarding(userId, false);
    return (_db.select(_db.users)..where((u) => u.id.equals(userId))).getSingle();
  }

  Future<void> updateTargetLevel(String userId, String level) async {
    await (_db.update(_db.users)..where((u) => u.id.equals(userId))).write(
      UsersCompanion(targetLevel: Value(level)),
    );
  }

  Future<void> logout() => _session.clearSession();

  String _generateSalt() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return base64UrlEncode(bytes);
  }

  String _hashPassword(String password, String salt) {
    final bytes = utf8.encode('$salt:$password');
    return sha256.convert(bytes).toString();
  }
}
