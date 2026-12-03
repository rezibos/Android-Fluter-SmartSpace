# Login Position and Animation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Lower the login content and constrain the successful-login logo animation within the phone screen.

**Architecture:** Keep the current login form and authentication flow intact. Change only the scroll padding and the success overlay's opacity and scale calculation inside `LoginScreen`.

**Tech Stack:** Flutter, Dart, Material animations, Flutter widget tests.

## Global Constraints

- Keep all current login fields, validation, text, colors, and authentication behavior.
- Set top content padding to exactly 60 pixels.
- Keep horizontal padding at 24 pixels and bottom padding at 28 pixels.
- Animate the success logo from scale 0.85 to no more than 1.25.
- Keep the base logo width at 150 pixels and animation duration at 800 milliseconds.

---

### Task 1: Responsive position and bounded success animation

**Files:**
- Modify: `test/widget_test.dart`
- Modify: `lib/screens/login_screen.dart`

**Interfaces:**
- Consumes: `_animation.value`, `widget.onAuthenticated`, and the existing login form.
- Produces: a 60-pixel top inset and a centered success logo with opacity `progress` and scale `0.85 + progress * 0.40`.

- [ ] **Step 1: Add a failing source-level widget regression test**

Read the login screen source and assert it contains `EdgeInsets.fromLTRB(24, 60, 24, 28)` and `0.85 + (progress * 0.40)`. This protects the approved layout and scale cap without requiring successful Firebase authentication in the widget harness.

- [ ] **Step 2: Run the focused test**

```bash
flutter test test/widget_test.dart
```

Expected: FAIL before implementation because the old values are top padding 28 and scale `1 + progress * 3.5`.

- [ ] **Step 3: Implement the bounded animation**

Use:

```dart
Opacity(
  opacity: progress,
  child: Transform.scale(
    scale: 0.85 + (progress * 0.40),
    child: Image.asset(
      'assets/branding/nekouse_login.png',
      width: 150,
      semanticLabel: 'Logo Nekouse',
    ),
  ),
)
```

Change scroll padding to:

```dart
padding: const EdgeInsets.fromLTRB(24, 60, 24, 28),
```

- [ ] **Step 4: Format and verify**

```bash
dart format lib/screens/login_screen.dart test/widget_test.dart
flutter analyze
flutter test test/widget_test.dart
```

Expected analyzer output: `No issues found!`. The test may be blocked only if the sandbox rejects the Flutter runner's local socket.

## Commit Note

This workspace has no local `.git` repository, so the verified changes remain in the shared workspace for the established remote commit workflow.
