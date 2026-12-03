# ESP32 Live Data and Firebase History Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox syntax for tracking.

**Goal:** Use direct ESP32 polling for every current sensor value while retaining Firebase only for historical charts and authentication.

**Architecture:** `HomeShell` owns one five-second ESP32 polling loop and distributes its latest successful snapshot. `SensorScreen` combines that live snapshot with independently queried Firebase history: live values/statuses come from ESP32, while points and statistics remain Firebase-derived.

**Tech Stack:** Flutter, Dart, ESP32 HTTP `/sensor`, Firebase Realtime Database, `flutter_test`.

**Spec:** `docs/superpowers/specs/2026-12-04-esp32-live-firebase-history-design.md`

## Global Constraints

- Do not use Firebase `latest` as a UI fallback.
- Preserve the last successful ESP32 snapshot when a later poll fails.
- Keep Firebase Authentication and Firebase history queries unchanged.
- Do not insert the live ESP32 value into Firebase chart points.
- Keep lamp and relay control on the direct ESP32 HTTP path.

### Task 1: Move current-data polling to ESP32

**Files:** Modify `lib/screens/home_shell.dart`; modify `test/widget_test.dart`.

- [ ] Add a failing integration assertion that startup/refresh calls `Esp32Service.fetchSensor()` and never calls `SensorDataService.fetchLatest()`.
- [ ] Replace the `fetchLatest()` call with `fetchSensor()`, mark online on success, stamp `_lastUpdated` locally, and retain the previous snapshot on failure.
- [ ] Pass the connection state to `SensorScreen`.
- [ ] Run analyzer and focused tests.

### Task 2: Combine ESP32 live values with Firebase history

**Files:** Modify `lib/models/sensor_history.dart`; modify `lib/screens/sensor_screen.dart`; modify `lib/widgets/sensor_history_card.dart`; modify their tests.

- [ ] Add failing model/widget tests proving a live ESP32 snapshot changes only `latest` and status, not Firebase points/minimum/average/maximum.
- [ ] Add a pure overlay operation for the five metric values and statuses.
- [ ] Rebuild displayed series when the live snapshot or gas threshold changes without refetching history.
- [ ] Display one screen-level offline notice while keeping the last live value.
- [ ] Run analyzer and focused tests.

### Task 3: Verify the complete split-source flow

**Files:** Modify integration tests as needed.

- [ ] Verify Firebase history still loads while ESP32 is offline.
- [ ] Verify history failure does not remove the ESP32 live snapshot.
- [ ] Run `flutter analyze`, `flutter test`, and `flutter build bundle`.
- [ ] Record sandbox-only failures separately from source failures.

## Review Focus

- Poll overlap and disposal during an in-flight ESP32 request.
- Last-known value must not be presented as newly updated while offline.
- Firebase history range changes must not alter the ESP32 live value.
- Gas and rain statuses must use live values while historical thresholds remain visible.
- No remaining production call to `SensorDataService.fetchLatest()`.
