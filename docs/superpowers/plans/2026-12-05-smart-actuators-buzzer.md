# Smart Actuators and Buzzer Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add independently controllable pump, clothesline, OLED/TV, and buzzer devices, with local rain and gas automation, to the ESP32 firmware and Flutter application.

**Architecture:** ESP32 remains the source of truth for device state and runs a non-blocking alarm state machine, so rain and gas protection works without the phone. Flutter polls the expanded `/sensor` payload and sends validated commands through a unified `/device` endpoint while `/relay` remains a pump compatibility alias.

**Tech Stack:** ESP32 Arduino C++, WebServer, Adafruit SSD1306, Flutter/Dart, `package:http`, `flutter_test`

## Global Constraints

- Pump relay is active-low on GPIO 13.
- Clothesline relay is active-low on GPIO 12 and must be set HIGH immediately during boot.
- Buzzer is active-high on GPIO 17.
- OLED/TV remains on I2C SDA GPIO 21 and SCL GPIO 22 at address `0x3C`.
- Rain is active when ADC is below 2500; automation fires only on a dry-to-rain transition.
- Gas is dangerous above the configured threshold; default threshold is 400.
- A manual clothesline-off command during continuing rain must not be undone until a new rain transition.
- Gas alarm has priority over the three-beep rain pattern.
- Existing light controls, telemetry, settings persistence, and `/relay` clients must remain compatible.
- Do not commit `secrets.h`, Firebase credentials, or generated build output.

---

## File Map

- Create `firmware/nekouse_esp32/ActuatorAutomation.h`: platform-independent rain/gas and buzzer state machine interface.
- Create `firmware/nekouse_esp32/ActuatorAutomation.cpp`: non-blocking transition and buzzer timing logic.
- Create `firmware/nekouse_esp32/automation_self_test/automation_self_test.ino`: serial assertions for rain, gas, mute, and manual override behavior.
- Modify `firmware/nekouse_esp32/nekouse_esp32.ino`: pin setup, hardware application, HTTP contract, OLED power, automation integration, and status JSON.
- Modify `lib/models/sensor_snapshot.dart`: typed pump, clothesline, OLED, and buzzer states with legacy fallbacks.
- Modify `lib/services/esp32_service.dart`: validated unified device command methods.
- Modify `lib/screens/home_shell.dart`: poll synchronization, optimistic device commands, and buzzer-setting synchronization.
- Modify `lib/screens/control_screen.dart`: clothesline and TV/OLED device cards.
- Modify `test/models/sensor_snapshot_test.dart`: status parsing and fallback coverage.
- Modify `test/services/esp32_service_test.dart`: request contract and validation coverage.
- Modify `test/screens/control_screen_test.dart`: card rendering and callback coverage.
- Modify `test/screens/settings_screen_test.dart`: retain persistent buzzer switch coverage.

---

### Task 1: Testable ESP32 automation state machine

**Files:**
- Create: `firmware/nekouse_esp32/ActuatorAutomation.h`
- Create: `firmware/nekouse_esp32/ActuatorAutomation.cpp`
- Create: `firmware/nekouse_esp32/automation_self_test/automation_self_test.ino`

**Interfaces:**
- Produces: `ActuatorAutomation::update(bool raining, bool gasDanger, uint32_t nowMs)`, `setBuzzerEnabled(bool)`, `setClothesline(bool)`, `clotheslineOn()`, and `buzzerOn()`.
- Consumes: sensor classifications calculated by the main firmware.

- [ ] **Step 1: Write the failing self-test sketch**

Create a sketch that constructs `ActuatorAutomation automation`, calls `update(false, false, 0)`, then verifies these exact sequences using serial assertions:

```cpp
automation.update(true, false, 1000);
expectTrue("rain pulls clothesline", automation.clotheslineOn());
expectTrue("rain beep 1 starts", automation.buzzerOn());
automation.update(true, false, 1200);
expectFalse("rain beep 1 stops", automation.buzzerOn());
automation.setClothesline(false);
automation.update(true, false, 1300);
expectFalse("manual off survives same rain", automation.clotheslineOn());
automation.update(true, true, 1400);
expectTrue("gas overrides rain", automation.buzzerOn());
automation.setBuzzerEnabled(false);
expectFalse("mute stops output immediately", automation.buzzerOn());
automation.update(false, false, 2000);
automation.setBuzzerEnabled(true);
automation.update(true, false, 3000);
expectTrue("new rain transition pulls again", automation.clotheslineOn());
```

- [ ] **Step 2: Compile to verify the state-machine API is missing**

Run Arduino Verify for `automation_self_test.ino` with the configured ESP32 board.

Expected: compilation fails because `ActuatorAutomation.h` and its methods do not exist.

- [ ] **Step 3: Implement the minimal state machine**

Use these fixed rules in `ActuatorAutomation.cpp`:

```cpp
static constexpr uint32_t kBeepOnMs = 200;
static constexpr uint32_t kBeepOffMs = 200;

void ActuatorAutomation::update(bool raining, bool gasDanger, uint32_t nowMs) {
  if (raining && !wasRaining_) {
    clotheslineOn_ = true;
    rainBeepsRemaining_ = 3;
    rainToneOn_ = true;
    phaseStartedAt_ = nowMs;
  }
  wasRaining_ = raining;
  gasDanger_ = gasDanger;

  if (gasDanger_) {
    rainBeepsRemaining_ = 0;
    rainToneOn_ = false;
  } else if (rainBeepsRemaining_ > 0 &&
             nowMs - phaseStartedAt_ >=
                 (rainToneOn_ ? kBeepOnMs : kBeepOffMs)) {
    phaseStartedAt_ = nowMs;
    if (rainToneOn_) rainBeepsRemaining_--;
    rainToneOn_ = !rainToneOn_ && rainBeepsRemaining_ > 0;
  }
}

bool ActuatorAutomation::buzzerOn() const {
  return buzzerEnabled_ && (gasDanger_ || rainToneOn_);
}
```

`setBuzzerEnabled(false)` must clear the observable output immediately without clearing rain or clothesline state. `setClothesline(bool)` changes only `clotheslineOn_`.

- [ ] **Step 4: Verify all serial assertions pass**

Run Arduino Verify, upload the self-test sketch, and open Serial Monitor at 115200 baud.

Expected: every assertion prints `PASS` and the final line is `AUTOMATION TESTS PASSED`.

- [ ] **Step 5: Commit the isolated state machine**

```bash
git add firmware/nekouse_esp32/ActuatorAutomation.h firmware/nekouse_esp32/ActuatorAutomation.cpp firmware/nekouse_esp32/automation_self_test/automation_self_test.ino
git commit -m "feat: add rain and gas actuator automation"
```

### Task 2: Integrate actuators, OLED control, and HTTP API into firmware

**Files:**
- Modify: `firmware/nekouse_esp32/nekouse_esp32.ino`

**Interfaces:**
- Consumes: `ActuatorAutomation` from Task 1.
- Produces: `GET /device?name=<pompa|jemuran|tv|buzzer>&status=<0|1>` and expanded `GET /sensor` fields.

- [ ] **Step 1: Add compile-time pin and state declarations**

Replace the single relay declaration with:

```cpp
const uint8_t PIN_RELAY_POMPA = 13;
const uint8_t PIN_RELAY_JEMURAN = 12;
const uint8_t PIN_BUZZER = 17;
const int AMBANG_HUJAN = 2500;
int ambangGas = 400;

bool statePompa = false;
bool stateTv = true;
ActuatorAutomation automation;
```

Remove the Serial-`z` buzzer test and its timer state. Update energy input and Firebase actuator compatibility to use `statePompa` where the previous code used `stateRelay`.

- [ ] **Step 2: Initialize both relays safely before Serial and Wi-Fi**

At the start of `setup()`:

```cpp
pinMode(PIN_RELAY_POMPA, OUTPUT);
digitalWrite(PIN_RELAY_POMPA, HIGH);
pinMode(PIN_RELAY_JEMURAN, OUTPUT);
digitalWrite(PIN_RELAY_JEMURAN, HIGH);
pinMode(PIN_BUZZER, OUTPUT);
digitalWrite(PIN_BUZZER, LOW);
```

Expected: neither relay clicks on boot and the buzzer remains silent.

- [ ] **Step 3: Apply all hardware states in one function**

Extend `updateHardware()` with:

```cpp
digitalWrite(PIN_RELAY_POMPA, statePompa ? LOW : HIGH);
digitalWrite(
  PIN_RELAY_JEMURAN,
  automation.clotheslineOn() ? LOW : HIGH
);
digitalWrite(PIN_BUZZER, automation.buzzerOn() ? HIGH : LOW);
oled.ssd1306_command(stateTv ? SSD1306_DISPLAYON : SSD1306_DISPLAYOFF);
```

Only send the OLED command when `stateTv` changes, using a remembered applied state, to avoid sending an I2C command on every loop.

- [ ] **Step 4: Add strict device request validation**

Implement `handleControlDevice()` so it rejects missing parameters and values other than literal `0` or `1`, then dispatches:

```cpp
if (name == "pompa") statePompa = status;
else if (name == "jemuran") automation.setClothesline(status);
else if (name == "tv") stateTv = status;
else if (name == "buzzer") automation.setBuzzerEnabled(status);
else {
  server.send(400, "text/plain", "Nama perangkat tidak valid");
  return;
}
updateHardware();
server.send(200, "text/plain", "OK");
```

Keep `handleControlRelay()` as a compatibility wrapper that controls `statePompa`.

- [ ] **Step 5: Register API routes and return states**

Register GET and OPTIONS handlers for `/device`. Append these exact keys to `/sensor`:

```cpp
"pompa": statePompa ? 1 : 0,
"jemuran": automation.clotheslineOn() ? 1 : 0,
"tv": stateTv ? 1 : 0,
"buzzerEnabled": automation.buzzerEnabled() ? 1 : 0
```

Retain `"relay"` as an alias of `statePompa`.

- [ ] **Step 6: Run automation from sensor updates**

Immediately after reading rain and gas ADC values:

```cpp
automation.update(
  valHujan < AMBANG_HUJAN,
  valGas > ambangGas,
  currentMillis
);
updateHardware();
```

Also call `automation.update(...)` and apply the buzzer on every loop so the 200 ms phases advance independently of the 1.5 second sensor interval.

- [ ] **Step 7: Verify firmware and HTTP behavior**

Run Arduino Verify, upload, then test:

```bash
curl 'http://<ESP32-IP>/device?name=pompa&status=1'
curl 'http://<ESP32-IP>/device?name=jemuran&status=1'
curl 'http://<ESP32-IP>/device?name=tv&status=0'
curl 'http://<ESP32-IP>/device?name=buzzer&status=0'
curl 'http://<ESP32-IP>/sensor'
```

Expected: each valid command returns `OK`; `/sensor` reports matching states; malformed status and unknown device return HTTP 400.

- [ ] **Step 8: Commit firmware integration**

```bash
git add firmware/nekouse_esp32/nekouse_esp32.ino
git commit -m "feat: expose smart actuator controls from ESP32"
```

### Task 3: Extend Flutter sensor model and ESP32 service

**Files:**
- Modify: `lib/models/sensor_snapshot.dart`
- Modify: `lib/services/esp32_service.dart`
- Modify: `test/models/sensor_snapshot_test.dart`
- Modify: `test/services/esp32_service_test.dart`

**Interfaces:**
- Produces: `SensorSnapshot.pumpOn`, `clotheslineOn`, `tvOn`, `buzzerEnabled`, and `Esp32Service.setDevice(String, bool)` plus typed wrappers.
- Consumes: firmware JSON and `/device` API from Task 2.

- [ ] **Step 1: Write failing model expectations**

Add `pompa: 1`, `jemuran: 1`, `tv: 0`, and `buzzerEnabled: 0` to the payload test and assert:

```dart
expect(snapshot.pumpOn, isTrue);
expect(snapshot.clotheslineOn, isTrue);
expect(snapshot.tvOn, isFalse);
expect(snapshot.buzzerEnabled, isFalse);
```

In the missing-value test assert pump/clothesline false, TV true, and buzzer true. Add a legacy payload containing only `relay: 1` and assert `pumpOn` is true.

- [ ] **Step 2: Run model tests and observe failure**

Run: `flutter test test/models/sensor_snapshot_test.dart`

Expected: FAIL because the four fields do not exist.

- [ ] **Step 3: Implement typed status parsing**

Add required fields and parse them with safe fallbacks:

```dart
pumpOn: json.containsKey('pompa') ? state('pompa') : state('relay'),
clotheslineOn: state('jemuran'),
tvOn: json.containsKey('tv') ? state('tv') : true,
buzzerEnabled: json.containsKey('buzzerEnabled')
    ? state('buzzerEnabled')
    : true,
```

Propagate all four fields through `recordedAtTime`.

- [ ] **Step 4: Write failing service request tests**

Capture request URLs and assert:

```dart
await service.setPump(true);
await service.setClothesline(false);
await service.setTv(true);
await service.setBuzzerEnabled(false);

expect(requests[0].path, '/device');
expect(requests[0].queryParameters, {'name': 'pompa', 'status': '1'});
expect(requests[1].queryParameters, {'name': 'jemuran', 'status': '0'});
expect(requests[2].queryParameters, {'name': 'tv', 'status': '1'});
expect(requests[3].queryParameters, {'name': 'buzzer', 'status': '0'});
```

- [ ] **Step 5: Implement validated typed commands**

```dart
Future<void> setDevice(String name, bool isOn) {
  const names = {'pompa', 'jemuran', 'tv', 'buzzer'};
  if (!names.contains(name)) {
    throw const Esp32Exception('Perangkat tidak valid.');
  }
  return _command('/device', {
    'name': name,
    'status': isOn ? '1' : '0',
  });
}

Future<void> setPump(bool value) => setDevice('pompa', value);
Future<void> setClothesline(bool value) => setDevice('jemuran', value);
Future<void> setTv(bool value) => setDevice('tv', value);
Future<void> setBuzzerEnabled(bool value) => setDevice('buzzer', value);
```

Keep `setRelay` as an alias to `setPump` for existing callers during migration.

- [ ] **Step 6: Run focused tests**

Run:

```bash
flutter test test/models/sensor_snapshot_test.dart test/services/esp32_service_test.dart
```

Expected: all tests pass.

- [ ] **Step 7: Commit the Flutter API contract**

```bash
git add lib/models/sensor_snapshot.dart lib/services/esp32_service.dart test/models/sensor_snapshot_test.dart test/services/esp32_service_test.dart
git commit -m "feat: model smart actuator states in Flutter"
```

### Task 4: Synchronize device state and buzzer settings in HomeShell

**Files:**
- Modify: `lib/screens/home_shell.dart`
- Test: `test/screens/control_screen_test.dart`
- Test: `test/services/app_settings_store_test.dart`

**Interfaces:**
- Consumes: Task 3 model fields and service methods.
- Produces: optimistic `_togglePump`, `_toggleClothesline`, `_toggleTv`, and `_setBuzzerEnabled` callbacks.

- [ ] **Step 1: Add independent state fields**

Replace `_relayOn` with `_pumpOn` and add:

```dart
bool _pumpOn = false;
bool _clotheslineOn = false;
bool _tvOn = true;
bool? _lastSyncedBuzzerEnabled;
```

Update energy calculations and pump detail calls to use `_pumpOn`.

- [ ] **Step 2: Synchronize poll results**

Within the successful `_poll()` state update assign:

```dart
_pumpOn = data.pumpOn;
_clotheslineOn = data.clotheslineOn;
_tvOn = data.tvOn;
```

After the state update, if `_lastSyncedBuzzerEnabled != _buzzerEnabled`, call `setBuzzerEnabled(_buzzerEnabled)` and update the remembered value only after success.

- [ ] **Step 3: Add one reusable optimistic command helper**

Implement:

```dart
Future<bool> _sendDeviceToggle({
  required bool previous,
  required bool value,
  required VoidCallback applyValue,
  required VoidCallback restorePrevious,
  required Future<void> Function(bool) send,
}) async {
  setState(applyValue);
  try {
    await send(value);
    return true;
  } catch (_) {
    if (!mounted) return false;
    setState(restorePrevious);
    _showFailure();
    return false;
  }
}
```

Use it for pump, clothesline, and TV. Pump also calls `_accrueEnergy` before changing state.

- [ ] **Step 4: Send buzzer changes to storage and ESP32**

The settings callback must update UI immediately, persist through `AppSettingsStore`, then send `service.setBuzzerEnabled(value)`. On device-command failure keep the saved user preference and clear `_lastSyncedBuzzerEnabled`, allowing the next successful poll to retry synchronization.

- [ ] **Step 5: Run focused state and settings tests**

Run:

```bash
flutter test test/services/app_settings_store_test.dart test/screens/settings_screen_test.dart test/screens/pump_detail_screen_test.dart
```

Expected: all existing persistence and pump tests pass.

- [ ] **Step 6: Commit state synchronization**

```bash
git add lib/screens/home_shell.dart test/services/app_settings_store_test.dart test/screens/settings_screen_test.dart test/screens/pump_detail_screen_test.dart
git commit -m "feat: synchronize actuator controls with ESP32"
```

### Task 5: Add clothesline and OLED/TV cards to the Control screen

**Files:**
- Modify: `lib/screens/control_screen.dart`
- Modify: `test/screens/control_screen_test.dart`

**Interfaces:**
- Consumes: `clotheslineOn`, `tvOn`, `onClotheslineToggle`, and `onTvToggle` from HomeShell.
- Produces: visible, independently enabled controls on the All-room device grid.

- [ ] **Step 1: Write failing widget tests**

Pump a connected `ControlScreen`, then assert:

```dart
expect(find.text('Pompa Air'), findsOneWidget);
expect(find.text('Penarik Jemuran'), findsOneWidget);
expect(find.text('TV LCD'), findsOneWidget);
```

Tap switches identified by `ValueKey('clothesline-toggle')` and `ValueKey('tv-toggle')`, then verify the corresponding callbacks receive `true`. Pump disconnected state and verify all device toggles are disabled.

- [ ] **Step 2: Run the widget test to verify failure**

Run: `flutter test test/screens/control_screen_test.dart`

Expected: FAIL because the new constructor fields and cards do not exist.

- [ ] **Step 3: Extend the ControlScreen contract**

Add these required constructor fields:

```dart
final bool clotheslineOn;
final bool tvOn;
final ValueChanged<bool> onClotheslineToggle;
final ValueChanged<bool> onTvToggle;
```

Pass them from `HomeShell` and update every test fixture.

- [ ] **Step 4: Build reusable actuator cards**

Generalize the pump card into `_PanelActuatorCard` with `label`, `IconData icon`, `bool isOn`, `bool enabled`, `Key toggleKey`, `VoidCallback? onTap`, and `ValueChanged<bool> onToggle`. Use:

```dart
_PanelActuatorCard(
  label: 'Penarik Jemuran',
  icon: Icons.blinds_closed_rounded,
  isOn: clotheslineOn,
  enabled: connected,
  toggleKey: const ValueKey('clothesline-toggle'),
  onToggle: onClotheslineToggle,
),
_PanelActuatorCard(
  label: 'TV LCD',
  icon: Icons.tv_rounded,
  isOn: tvOn,
  enabled: connected,
  toggleKey: const ValueKey('tv-toggle'),
  onToggle: onTvToggle,
),
```

Show these cards only for the `semua` room filter, matching existing pump behavior.

- [ ] **Step 5: Run widget and analyzer checks**

Run:

```bash
flutter test test/screens/control_screen_test.dart
flutter analyze lib test
```

Expected: tests pass and analyzer reports no issues.

- [ ] **Step 6: Commit UI controls**

```bash
git add lib/screens/control_screen.dart lib/screens/home_shell.dart test/screens/control_screen_test.dart
git commit -m "feat: add clothesline and OLED controls"
```

### Task 6: Full regression and physical acceptance

**Files:**
- Modify only if a regression is discovered in files already listed above.

**Interfaces:**
- Consumes: all preceding tasks.
- Produces: verified Flutter build and a physical-device checklist result.

- [ ] **Step 1: Run the complete Flutter test suite**

Run: `flutter test`

Expected: all tests pass. If an environment socket restriction prevents the runner, rerun outside the restricted sandbox and record the exact result.

- [ ] **Step 2: Run static analysis and Android compilation**

Run:

```bash
flutter analyze lib test
JAVA_HOME=/opt/android-studio/jbr flutter build apk --debug
```

Expected: no analyzer issues and a successful debug APK build.

- [ ] **Step 3: Verify ESP32 hardware behavior**

With relay loads disconnected first, power-cycle ESP32 at least three times and confirm both relays stay inactive during boot. Reconnect loads and verify pump GPIO 13, clothesline GPIO 12, OLED on/off, three rain beeps, long gas alarm, mute, and Flutter manual overrides.

- [ ] **Step 4: Inspect the final diff and secrets**

Run:

```bash
git diff --check
git status --short
git diff -- firmware/nekouse_esp32 lib test
git status --short --ignored | rg 'secrets|google-services|build/'
```

Expected: no whitespace errors, no accidental credentials, and only intended files changed.

- [ ] **Step 5: Commit any verification-only correction**

Stage only the exact corrected source/test files and commit:

```bash
git commit -m "fix: complete smart actuator verification"
```

Skip this commit when verification required no corrections.
