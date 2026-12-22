---
title: 'Remember Last Active Course Instead of Target Course'
type: feature
ticket: ''
created: '2026-12-18'
status: built
baseline_revision: 'e7064812c24f4b2a3747908c9db8b0a192981eb3'
route: oneshot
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

**Problem:** The app displays a static "target course" ("Mục tiêu") with no way to change it after registration, while switching courses in `HomeScreen` only updates local widget state and resets to the registration target course on app restart.

**Approach:** Remove the target-course concept from the UI (registration picker, AppBar/profile "Mục tiêu" labels, and course switcher "Mục tiêu" badge) and persist the user's currently selected course whenever they switch courses so reopening the app restores the last studied course.

**Success signal:** Switching to any course (e.g. N4 or CEFR B1) persists across app restarts/rebuilds, and "Mục tiêu" is no longer shown in registration, AppBar, profile settings, or the course switcher.

</frozen-after-approval>

## Implementation Notes

- **Why oneshot:** Small, low-risk change (~70–90 LOC) touching `auth_screen.dart`, `home_screen.dart`, and widget tests, with no database schema migration needed (`Users.targetLevel` already exists in Drift and `AuthRepository.updateTargetLevel` is already implemented).

## Plan Change Log

## Review Triage Log

- **Pass 1 (`quick`):** 0 high, 0 medium, 1 low, 0 false, 0 maybe-false.
  - `low` (patched): `test/english_course_test.dart:323-340` — Second `HomeScreen` pump reused the existing `_HomeScreenState` without running `initState()`; added `key: const ValueKey('reopened_home')` and re-ran `flutter test test/english_course_test.dart` (7/7 passed).

## Verification

**Commands:**
- `flutter test test/english_course_test.dart test/widget_test.dart` -- expected: all tests pass with 0 failures
