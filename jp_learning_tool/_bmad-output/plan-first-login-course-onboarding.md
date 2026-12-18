---
title: 'First-Login Course Selection Onboarding Screen'
type: feature
ticket: ''
created: '2026-12-18'
status: built
baseline_revision: '4640cebd0b72e304e5175573b629a6e3e186fd73'
route: full
route_source: auto
risk: low
review: quick
review_source: pinned
lenses_ran: ['quick']
review_loop_iteration: 0
context: []
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** After removing the target-course picker from registration, newly registered users are dropped directly into `HomeScreen` on the default `N5` course without being asked which language or level they want to start learning.

**Approach:** Flag newly registered users as needing initial course selection in `SessionService`, route them from `JpLearningApp` to a dedicated full-screen `CourseOnboardingScreen` listing all available Japanese (JLPT) and English (CEFR) courses, and persist their chosen starting course before entering `HomeScreen`.

**Success signal:** Registering a new account displays `CourseOnboardingScreen`; selecting a course (e.g., `CEFR B1` or `JLPT N4`) saves it as the active course, clears the onboarding flag, and opens `HomeScreen` on that exact course (and persists across app restarts), while existing users logging in bypass onboarding.

## Boundaries & Constraints

**Always:**
- Persist the onboarding-pending state per `userId` in `SessionService` (`SharedPreferences`) so closing the app before choosing a course resumes `CourseOnboardingScreen` on next launch, and existing users without the flag go straight to `HomeScreen`.
- Reuse `CurriculumRepository.getAllLessons()` and `AuthRepository.updateTargetLevel(userId, level)` to list available courses and persist the selected starting course.
- Follow the existing `AppTheme` styling and course grouping (`Tiếng Nhật` ordered by JLPT `N5`–`N1`, `Tiếng Anh` ordered by CEFR `A1`–`C1`).

**Never:**
- Modify the Drift `Users` table schema or require a database migration.
- Show `CourseOnboardingScreen` to existing users who sign in via `AuthRepository.login()`.
- Reintroduce any "Mục tiêu" (target course) wording or badges.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| REQ-01 | New user registers | User completes registration via `AuthRepository.register()` | `needsCourseOnboarding(userId)` is `true`; `JpLearningApp` renders `CourseOnboardingScreen` | Show error if `getAllLessons()` fails |
| REQ-02 | User selects starting course | User taps a course card (e.g., `CEFR B1`) and taps "Bắt đầu học" | `updateTargetLevel(userId, 'B1')` persists `'B1'`, `setNeedsCourseOnboarding(userId, false)` clears flag, `HomeScreen` opens on `CEFR B1` | Disable button while saving; surface error if save fails |
| REQ-03 | App restarted before picking course | `needsCourseOnboarding(userId)` is still `true` on `main()` startup | `JpLearningApp` renders `CourseOnboardingScreen` instead of `HomeScreen` | Fallback to `AuthScreen` if `getCurrentUser()` is null |
| REQ-04 | Existing user logs in | User signs in via `AuthRepository.login()` | `needsCourseOnboarding(userId)` is `false`; `JpLearningApp` opens `HomeScreen` directly | Standard `AuthException` handling |

</frozen-after-approval>

## Code Map

- `lib/core/session/session_service.dart` -- Add per-user `needsCourseOnboarding(String userId)` and `setNeedsCourseOnboarding(String userId, bool needed)` backed by `SharedPreferences`.
- `lib/repositories/auth_repository.dart` -- Mark `setNeedsCourseOnboarding(userId, true)` inside `register()`; expose `needsCourseOnboarding(String userId)` and `completeCourseOnboarding(String userId, String level)` (returning updated `User`).
- `lib/features/curriculum/course_onboarding_screen.dart` -- New `CourseOnboardingScreen` widget displaying grouped Japanese/English courses from `CurriculumRepository.getAllLessons()` and a "Bắt đầu học" CTA.
- `lib/main.dart` -- Check `needsCourseOnboarding` at startup in `main()` and after `onAuthenticated` in `_JpLearningAppState`; render `CourseOnboardingScreen` before `HomeScreen` when pending.
- `test/course_onboarding_test.dart` -- Widget tests covering REQ-01 through REQ-04.

## Tasks & Acceptance

**Execution:**
- [x] `lib/core/session/session_service.dart` -- Add `needsCourseOnboarding` and `setNeedsCourseOnboarding` per-user `SharedPreferences` helpers -- Tracks onboarding completion across app restarts without DB migration.
- [x] `lib/repositories/auth_repository.dart` -- Set onboarding flag in `register()` and add `needsCourseOnboarding` + `completeCourseOnboarding` returning updated `User` -- Keeps onboarding state encapsulated in repository/session layer.
- [x] `lib/features/curriculum/course_onboarding_screen.dart` -- Create `CourseOnboardingScreen` with language-grouped course cards and "Bắt đầu học" button -- Gives new users a clear first-run course selection UI.
- [x] `lib/main.dart` -- Pass `initialNeedsOnboarding` into `JpLearningApp` and gate `HomeScreen` behind `CourseOnboardingScreen` when `true` -- Routes both fresh registrations and interrupted onboardings cleanly.
- [x] `test/course_onboarding_test.dart` -- Add widget tests for registration onboarding, course selection persistence, app restart resume, and existing-user login bypass -- Proves all matrix scenarios end-to-end.

**Acceptance Criteria:**
- REQ-01: WHEN a new user registers, the system shall display `CourseOnboardingScreen` listing available Japanese and English courses before `HomeScreen`.
- REQ-02: WHEN the user selects a course and confirms on `CourseOnboardingScreen`, the system shall persist that course, clear the onboarding flag, and open `HomeScreen` on the selected course.
- REQ-03: WHEN the app restarts while `needsCourseOnboarding` is `true`, the system shall resume at `CourseOnboardingScreen`.
- REQ-04: WHEN an existing user signs in via `login()`, the system shall bypass `CourseOnboardingScreen` and open `HomeScreen`.

## Implementation Notes

## Plan Change Log

## Review Triage Log

- **Pass 1 (`quick`):** 0 high, 0 medium, 0 low, 0 false, 0 maybe-false. Clean by inspection.

## Verification

**Commands:**
- `flutter analyze lib/core/session/session_service.dart lib/repositories/auth_repository.dart lib/features/curriculum/course_onboarding_screen.dart lib/main.dart test/course_onboarding_test.dart` -- expected: 0 issues
- `flutter test test/course_onboarding_test.dart test/english_course_test.dart` -- expected: all tests pass with 0 failures
