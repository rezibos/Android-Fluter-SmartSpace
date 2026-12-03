# ART Room Light Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a fully controllable ART room light card to the Flutter Smart Space application using the existing ESP32 `art` channel.

**Architecture:** ART joins the existing `RoomLight` collection so the current grid, detail screen, energy calculation, and all-lights action can reuse the established flow. `SensorSnapshot` parses the ESP32 state, `Esp32Service` validates and sends ART commands, and `ControlScreen` resolves a dedicated transparent product asset.

**Tech Stack:** Flutter, Dart, Material, ESP32 HTTP JSON API, Flutter tests, generated transparent PNG asset.

## Global Constraints

- Keep the existing maroon and ivory device-card design unchanged.
- Place ART after Depan and keep Pompa as the final card.
- Use `art` for both the JSON property and `/lampu` room argument.
- Keep the existing bedroom-only status inversion unchanged and do not apply it to ART.
- Use an ART-specific transparent decorative-lamp image.

---

### Task 1: ART data contract

**Files:**
- Modify: `test/models/sensor_snapshot_test.dart`
- Modify: `test/models/room_mapping_test.dart`
- Modify: `lib/models/sensor_snapshot.dart`
- Modify: `lib/services/esp32_service.dart`

**Interfaces:**
- Consumes: ESP32 JSON property `art` and `Esp32Service.setLight(String room, bool isOn, int brightness)`.
- Produces: `SensorSnapshot.lightStates['art']` and accepted service room ID `art`.

- [ ] **Step 1: Write failing parser and mapping tests**

Add an `art: 1` fixture and assert `snapshot.lightStates['art'] == true`. Assert `esp32RoomFor('art') == 'art'`, `uiRoomFor('art') == 'art'`, and normal non-inverted ART status in both directions.

- [ ] **Step 2: Run tests and verify the new expectation fails**

Run:

```bash
flutter test test/models/sensor_snapshot_test.dart test/models/room_mapping_test.dart
```

Expected: the ART parser assertion fails because ART is absent from `lightStates`.

- [ ] **Step 3: Add ART to parsing and service validation**

Extend the parser source list and room allow-list:

```dart
const ['kamar', 'tengah', 'dapur', 'depan', 'art']
```

```dart
const rooms = {'kamar', 'tengah', 'dapur', 'depan', 'art', 'semua'};
```

- [ ] **Step 4: Run focused tests**

Run the same test command. Expected: PASS, unless the sandbox blocks Flutter's local test socket.

### Task 2: ART room and UI card

**Files:**
- Modify: `test/widget_test.dart`
- Modify: `lib/screens/home_shell.dart`
- Modify: `lib/screens/control_screen.dart`
- Create: `assets/devices/lamp_art.png`

**Interfaces:**
- Consumes: ART state from Task 1 and the existing generic light callbacks.
- Produces: an ART `RoomLight`, filter entry, product card, and reusable light-detail route.

- [ ] **Step 1: Add a failing widget expectation**

Add `art: 0` to the fake sensor payload and assert `find.text('ART')` finds the card.

- [ ] **Step 2: Generate the ART lamp asset**

Generate one transparent PNG showing a distinctive sculptural art-room pendant lamp, without text, border, room background, or watermark. Save the final asset as `assets/devices/lamp_art.png`.

- [ ] **Step 3: Add the ART room model**

Append after Depan:

```dart
RoomLight(
  id: 'art',
  name: 'ART',
  icon: Icons.palette_outlined,
  isOn: false,
  brightness: 80,
),
```

- [ ] **Step 4: Add ART filter and asset resolution**

Add a filter button using `Icons.palette_outlined` and tooltip `Ruang ART`. Extend `_assetForRoom` with:

```dart
'art' => 'assets/devices/lamp_art.png',
```

- [ ] **Step 5: Run widget test**

Run:

```bash
flutter test test/widget_test.dart
```

Expected: PASS, unless the sandbox blocks Flutter's local test socket.

### Task 3: Verification

**Files:**
- Verify all modified Dart files and `assets/devices/lamp_art.png`.

**Interfaces:**
- Consumes: completed ART data and UI integration.
- Produces: analyzed source and a manual-device verification checklist.

- [ ] **Step 1: Format Dart sources**

```bash
dart format lib test
```

- [ ] **Step 2: Run static analysis**

```bash
flutter analyze
```

Expected: `No issues found!`

- [ ] **Step 3: Run focused tests**

```bash
flutter test test/models/room_mapping_test.dart test/models/sensor_snapshot_test.dart test/widget_test.dart
```

- [ ] **Step 4: Verify on Android hardware**

Confirm ART appears after Depan, toggles the ESP32 `art` channel, follows polling, opens `Lampu ART`, changes brightness, participates in the all-lights command, and updates active-device and energy totals.

## Commit Note

This workspace currently has no local `.git` repository, so no local commit command is included. Commit through the established remote repository workflow after verification if requested.
