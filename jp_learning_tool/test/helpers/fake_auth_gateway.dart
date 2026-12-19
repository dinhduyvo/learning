import 'dart:io';

import 'package:jp_learning_tool/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:uuid/uuid.dart';

class _FakeAccount {
  final String id;
  final String email;
  final String password;

  _FakeAccount({
    required this.id,
    required this.email,
    required this.password,
  });
}

/// In-memory [AuthGateway] for deterministic offline unit and widget tests.
class FakeAuthGateway implements AuthGateway {
  final Uuid _uuid = const Uuid();
  final Map<String, _FakeAccount> _accountsByEmail = {};
  final Map<String, Map<String, dynamic>> _profilesById = {};

  String? _currentUserId;
  String? _currentUserEmail;

  bool failNetwork = false;
  bool failProfileUpsert = false;

  @override
  String? get currentUserId => _currentUserId;

  @override
  String? get currentUserEmail => _currentUserEmail;

  Map<String, dynamic>? profileFor(String userId) => _profilesById[userId];

  @override
  Future<AuthGatewayResult> signUp({
    required String email,
    required String password,
    required String displayName,
    required String targetLevel,
  }) async {
    if (failNetwork) {
      throw const SocketException('Network unreachable');
    }
    final normalized = email.trim().toLowerCase();
    if (_accountsByEmail.containsKey(normalized)) {
      throw const sb.AuthException(
        'User already registered',
        statusCode: '422',
      );
    }

    final userId = _uuid.v4();
    _accountsByEmail[normalized] = _FakeAccount(
      id: userId,
      email: normalized,
      password: password,
    );
    final profile = <String, dynamic>{
      'id': userId,
      'display_name': displayName,
      'target_level': targetLevel,
      'needs_onboarding': true,
      'theme_mode': 'system',
      'show_reading': true,
      'show_meaning_vi': true,
      'client_updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    _profilesById[userId] = profile;
    _currentUserId = userId;
    _currentUserEmail = normalized;

    return AuthGatewayResult(
      userId: userId,
      email: normalized,
      profile: Map<String, dynamic>.from(profile),
    );
  }

  @override
  Future<AuthGatewayResult> signInWithPassword({
    required String email,
    required String password,
  }) async {
    if (failNetwork) {
      throw const SocketException('Network unreachable');
    }
    final normalized = email.trim().toLowerCase();
    final account = _accountsByEmail[normalized];
    if (account == null || account.password != password) {
      throw const sb.AuthException(
        'Invalid login credentials',
        statusCode: '400',
      );
    }

    _currentUserId = account.id;
    _currentUserEmail = account.email;
    final profile = _profilesById[account.id];

    return AuthGatewayResult(
      userId: account.id,
      email: account.email,
      profile: profile != null ? Map<String, dynamic>.from(profile) : null,
    );
  }

  @override
  Future<Map<String, dynamic>?> fetchProfile(String userId) async {
    if (failNetwork) {
      throw const SocketException('Network unreachable');
    }
    final profile = _profilesById[userId];
    return profile != null ? Map<String, dynamic>.from(profile) : null;
  }

  @override
  Future<void> upsertProfile(Map<String, dynamic> data) async {
    if (failNetwork || failProfileUpsert) {
      throw const SocketException('Network unreachable');
    }
    final id = data['id'] as String;
    final existing = _profilesById[id] ?? <String, dynamic>{};
    _profilesById[id] = {
      ...existing,
      ...data,
    };
  }

  @override
  Future<void> signOut() async {
    _currentUserId = null;
    _currentUserEmail = null;
  }
}
