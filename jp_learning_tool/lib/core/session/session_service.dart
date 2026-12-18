import 'package:shared_preferences/shared_preferences.dart';

/// Persists the active local user session across app restarts.
class SessionService {
  static const _currentUserIdKey = 'current_user_id';
  static String _needsCourseOnboardingKey(String userId) =>
      'needs_course_onboarding_$userId';

  Future<String?> getCurrentUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_currentUserIdKey);
  }

  Future<void> setCurrentUserId(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_currentUserIdKey, userId);
  }

  Future<bool> needsCourseOnboarding(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_needsCourseOnboardingKey(userId)) ?? false;
  }

  Future<void> setNeedsCourseOnboarding(String userId, bool needed) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _needsCourseOnboardingKey(userId);
    if (needed) {
      await prefs.setBool(key, true);
    } else {
      await prefs.remove(key);
    }
  }

  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentUserIdKey);
  }
}
