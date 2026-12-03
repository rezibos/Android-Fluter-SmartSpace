# Room Filter and Pull-to-Refresh Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the room selector filter device cards and add ESP32 pull-to-refresh on the Control page.

**Architecture:** Store the selected room inside a stateful `ControlScreen`, derive the displayed room list without mutating `HomeShell.rooms`, and pass it to the existing device panel. Wrap the existing sliver scroll view in `RefreshIndicator` and preserve the polling Future through an async callback.

**Tech Stack:** Flutter, Dart, Material `RefreshIndicator`, widget tests.

## Global Constraints

- Initial filter is `semua`.
- Room filters are `semua`, `tengah`, `kamar`, `dapur`, `depan`, and `art`.
- Pump is visible only for `semua`.
- Filtering never changes device state.
- Pull-to-refresh waits for the ESP32 polling Future.
- Keep the current card and maroon/ivory visual system.

---

### Task 1: Interactive room filter

**Files:**
- Modify: `test/widget_test.dart`
- Modify: `lib/screens/control_screen.dart`

**Interfaces:**
- Consumes: `List<RoomLight> rooms` from `HomeShell`.
- Produces: local `_selectedRoom`, derived `_visibleRooms`, and `_showPump`.

- [ ] **Step 1: Add failing interaction coverage**

Extend the widget test to tap the `Kamar` tooltip button, then assert `Lampu Kamar` remains while `Lampu Tengah`, `Lampu Dapur`, `Lampu Depan`, `Lampu ART`, and `Pompa air` semantics are absent. Tap `Semua` and assert all return.

- [ ] **Step 2: Run the focused test**

```bash
flutter test test/widget_test.dart
```

Expected: FAIL because the room icons have no callbacks and no selected state.

- [ ] **Step 3: Implement local filter state**

Convert `ControlScreen` to `StatefulWidget`, initialize `_selectedRoom = 'semua'`, derive:

```dart
List<RoomLight> get _visibleRooms => _selectedRoom == 'semua'
    ? widget.rooms
    : widget.rooms.where((room) => room.id == _selectedRoom).toList();
```

Make all filter controls call `setState`, style the active item, and render the pump only when `_selectedRoom == 'semua'`. Wrap the device panel in an `AnimatedSwitcher` keyed by `_selectedRoom`.

- [ ] **Step 4: Run the focused test again**

Expected: PASS unless the sandbox blocks Flutter's local test socket.

### Task 2: Pull-to-refresh

**Files:**
- Modify: `lib/screens/control_screen.dart`
- Modify: `lib/screens/home_shell.dart`
- Modify: `test/widget_test.dart`

**Interfaces:**
- Consumes: `HomeShell._poll() -> Future<void>`.
- Produces: `ControlScreen.onRetry -> Future<void> Function()` and a `RefreshIndicator` that awaits it.

- [ ] **Step 1: Add pull-to-refresh coverage**

Assert a `RefreshIndicator` exists on Control, perform a downward drag on the control scroll view, pump, and verify the fake ESP32 service fetch counter increases.

- [ ] **Step 2: Implement async refresh**

Change `onRetry` to `Future<void> Function()`. Wrap the `CustomScrollView` with:

```dart
RefreshIndicator(
  color: context.space.active,
  backgroundColor: context.space.surface,
  onRefresh: widget.onRetry,
  child: CustomScrollView(
    physics: const AlwaysScrollableScrollPhysics(),
    // existing slivers
  ),
)
```

Keep manual retry callbacks invoking `widget.onRetry()` without awaiting inside synchronous taps.

- [ ] **Step 3: Format and verify**

```bash
dart format lib test
flutter analyze
flutter test test/widget_test.dart
```

Expected analyzer output: `No issues found!`. Tests may be blocked only by the sandbox's local-socket restriction.

## Commit Note

The workspace has no local `.git` repository, so changes remain in the shared workspace for the established remote commit workflow.
