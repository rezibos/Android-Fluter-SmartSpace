# ESP32 Firebase Telemetry Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Send five ESP32 sensor readings directly to Firebase Realtime Database, retain permanent 60-second history with a 12-hour offline queue, and make the Android Flutter app read live sensor state from Firebase while preserving local actuator control.

**Architecture:** The ESP32 keeps 1.5-second hardware sampling and its local HTTP server, writes `/devices/hub-utama/latest` every 5 seconds, and pushes `/devices/hub-utama/history` every 60 seconds using authenticated FirebaseClient requests. Android exposes authenticated Realtime Database reads through a small platform channel; Flutter maps those reads to `SensorSnapshot`, while `Esp32Service` remains responsible for `/lampu`, `/relay`, and explicit local connection tests.

**Tech Stack:** ESP32 Arduino Core 3.x, FirebaseClient by Mobizt, LittleFS, NTP (`time.h`), Firebase Authentication, Firebase Realtime Database Android SDK, Kotlin platform channels, Flutter/Dart, `flutter_test`.

## Global Constraints

- Sensor sampling stays at `1500 ms`; `latest` writes use `5000 ms`; `history` writes use `60000 ms`.
- The device ID is exactly `hub-utama`; history has no automatic deletion.
- The LittleFS circular queue holds exactly 720 records (12 hours).
- `/sensor`, `/lampu`, `/relay`, OLED, PWM, active-low behavior, and Wi-Fi reconnect must keep working.
- Firebase work must not add long `delay()` calls or starve `server.handleClient()`.
- Android reads sensors from Firebase; ESP32 HTTP remains the lamp/pump command path.
- Linux is a development host, not an authenticated runtime target in this phase.
- No secret may be printed, documented, committed, or placed in a fixture.
- Rotate the Wi-Fi password currently embedded in the firmware before deployment.
- This workspace currently lacks usable Git metadata. Restore the intended repository before execution if commits are required; otherwise record verified task checkpoints without claiming commits.

## File Map

- Create `firmware/nekouse_esp32/secrets.example.h`: empty secret template.
- Create locally `firmware/nekouse_esp32/secrets.h`: real credentials; Git-ignored.
- Create `firmware/nekouse_esp32/TelemetryRecord.h`: compact record and JSON interface.
- Create `firmware/nekouse_esp32/OfflineTelemetryQueue.{h,cpp}`: LittleFS ring buffer.
- Create `firmware/nekouse_esp32/FirebaseTelemetry.{h,cpp}`: authentication, writes, replay.
- Modify `firmware/nekouse_esp32/nekouse_esp32.ino`: integrate telemetry without changing hardware/HTTP behavior.
- Create `firebase/database.rules.json` and `firebase/firebase.json`: database access contract.
- Create `docs/FIREBASE_TELEMETRY_SETUP.md`: operator setup and verification.
- Create `android/app/src/main/kotlin/com/example/witdget/FirebaseTelemetryChannel.kt`: native database reads.
- Modify `MainActivity.kt` and `android/app/build.gradle.kts`: register channel and database SDK.
- Create `lib/services/sensor_data_service.dart`: sensor source abstraction and platform adapter.
- Modify `SensorSnapshot`, `AuthGate`, `HomeShell`, and `main.dart`: Firebase sensor reads with local controls.
- Add/update Flutter model, service, and widget tests.

---

### Task 1: Remove Embedded Secrets

**Files:**
- Create: `firmware/nekouse_esp32/secrets.example.h`
- Create locally: `firmware/nekouse_esp32/secrets.h`
- Modify: `.gitignore`
- Modify: `firmware/nekouse_esp32/nekouse_esp32.ino:1-16`

**Interfaces:**
- Produces macros `WIFI_SSID`, `WIFI_PASSWORD`, `FIREBASE_API_KEY`, `FIREBASE_DATABASE_URL`, `FIREBASE_DEVICE_EMAIL`, `FIREBASE_DEVICE_PASSWORD`.

- [ ] **Step 1: Rotate the current Wi-Fi password**

Change it at the router/hotspot. Store the replacement only in local `secrets.h` and a password manager.

- [ ] **Step 2: Run the failing secret scan**

```bash
rg -n 'const char\* (ssid|password)' firmware/nekouse_esp32/nekouse_esp32.ino
```

Expected before editing: two inline credential declarations are reported.

- [ ] **Step 3: Create `secrets.example.h`**

```cpp
#pragma once
#define WIFI_SSID ""
#define WIFI_PASSWORD ""
#define FIREBASE_API_KEY ""
#define FIREBASE_DATABASE_URL ""
#define FIREBASE_DEVICE_EMAIL ""
#define FIREBASE_DEVICE_PASSWORD ""
```

- [ ] **Step 4: Create and ignore the real header**

```bash
cp firmware/nekouse_esp32/secrets.example.h firmware/nekouse_esp32/secrets.h
```

Add to `.gitignore`:

```gitignore
# Local ESP32 credentials
/firmware/nekouse_esp32/secrets.h
```

- [ ] **Step 5: Replace inline credentials**

Add `#include "secrets.h"`, delete inline `ssid`/`password`, and use:

```cpp
Serial.println(WIFI_SSID);
WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
```

- [ ] **Step 6: Verify and checkpoint**

```bash
rg -n 'const char\* (ssid|password)' firmware/nekouse_esp32/nekouse_esp32.ino
rg -n '^/firmware/nekouse_esp32/secrets\.h$' .gitignore
git add .gitignore firmware/nekouse_esp32/nekouse_esp32.ino firmware/nekouse_esp32/secrets.example.h
git commit -m "chore: move ESP32 credentials out of firmware"
```

Expected: the first scan is empty and `secrets.h` is not staged. Run commit commands only after Git metadata is restored.

---

### Task 2: Configure Secure Realtime Database Access

**Files:**
- Create: `firebase/database.rules.json`
- Create: `firebase/firebase.json`
- Create: `docs/FIREBASE_TELEMETRY_SETUP.md`

**Interfaces:**
- Produces `/deviceWriters/{uid}: true`, `/devices/hub-utama/latest`, and `/devices/hub-utama/history` access contract.

- [ ] **Step 1: Create the dedicated device account**

In Firebase Console → Authentication → Users, create a dedicated ESP32 Email/Password account with a long random password. Store it only in `secrets.h` and the password manager. Copy its UID locally.

- [ ] **Step 2: Create Realtime Database in locked mode**

Copy the exact console database URL into `FIREBASE_DATABASE_URL`. Copy the Web API key, device email, and password into their corresponding local macros.

- [ ] **Step 3: Add strict rules**

Create `firebase/database.rules.json`:

```json
{
  "rules": {
    ".read": false,
    ".write": false,
    "deviceWriters": { ".read": false, ".write": false },
    "devices": {
      "$deviceId": {
        ".read": "auth !== null",
        ".write": "auth !== null && root.child('deviceWriters').child(auth.uid).val() === true && $deviceId === 'hub-utama'",
        "latest": {
          ".validate": "newData.hasChildren(['suhu','udara','tanah','hujan','gas','kamar','tengah','dapur','depan','art','relay','timestamp'])",
          "suhu": { ".validate": "newData.isNumber() && newData.val() >= -20 && newData.val() <= 80" },
          "udara": { ".validate": "newData.isNumber() && newData.val() >= 0 && newData.val() <= 100" },
          "tanah": { ".validate": "newData.isNumber() && newData.val() >= 0 && newData.val() <= 4095" },
          "hujan": { ".validate": "newData.isNumber() && newData.val() >= 0 && newData.val() <= 4095" },
          "gas": { ".validate": "newData.isNumber() && newData.val() >= 0 && newData.val() <= 4095" },
          "kamar": { ".validate": "newData.isBoolean()" },
          "tengah": { ".validate": "newData.isBoolean()" },
          "dapur": { ".validate": "newData.isBoolean()" },
          "depan": { ".validate": "newData.isBoolean()" },
          "art": { ".validate": "newData.isBoolean()" },
          "relay": { ".validate": "newData.isBoolean()" },
          "timestamp": { ".validate": "newData.isNumber() && newData.val() > 1700000000000" },
          "$other": { ".validate": false }
        },
        "history": {
          ".indexOn": ["timestamp"],
          "$recordId": {
            ".validate": "newData.hasChildren(['suhu','udara','tanah','hujan','gas','timestamp'])",
            "suhu": { ".validate": "newData.isNumber() && newData.val() >= -20 && newData.val() <= 80" },
            "udara": { ".validate": "newData.isNumber() && newData.val() >= 0 && newData.val() <= 100" },
            "tanah": { ".validate": "newData.isNumber() && newData.val() >= 0 && newData.val() <= 4095" },
            "hujan": { ".validate": "newData.isNumber() && newData.val() >= 0 && newData.val() <= 4095" },
            "gas": { ".validate": "newData.isNumber() && newData.val() >= 0 && newData.val() <= 4095" },
            "timestamp": { ".validate": "newData.isNumber() && newData.val() > 1700000000000" },
            "$other": { ".validate": false }
          }
        },
        "$other": { ".validate": false }
      }
    }
  }
}
```

- [ ] **Step 4: Add CLI mapping, validate, and deploy**

Create `firebase/firebase.json`:

```json
{ "database": { "rules": "database.rules.json" } }
```

Run:

```bash
jq empty firebase/database.rules.json firebase/firebase.json
cd firebase
firebase use smartspace-61853
firebase deploy --only database
```

Expected: valid JSON and successful rules deployment. If Firebase CLI is absent, paste the same rules into Console → Realtime Database → Rules.

- [ ] **Step 5: Seed and verify the writer allowlist**

As project owner, create `deviceWriters/{device-account-uid}: true` using the UID from Step 1. Rules Playground must produce:

```text
anonymous read/write: DENY
normal signed-in user read: ALLOW
normal signed-in user write: DENY
device account write hub-utama: ALLOW
device account write another ID: DENY
```

- [ ] **Step 6: Document setup and checkpoint**

Create `docs/FIREBASE_TELEMETRY_SETUP.md` with headings for prerequisites, device account, database, allowlist, rule deployment/testing, Arduino libraries, local secrets, verification, and credential rotation. Never include real values.

```bash
git add firebase docs/FIREBASE_TELEMETRY_SETUP.md
git commit -m "feat: define secure Firebase telemetry database"
```

---

### Task 3: Add the Telemetry Record and Persistent Circular Queue

**Files:**
- Create: `firmware/nekouse_esp32/TelemetryRecord.h`
- Create: `firmware/nekouse_esp32/OfflineTelemetryQueue.h`
- Create: `firmware/nekouse_esp32/OfflineTelemetryQueue.cpp`
- Create: `firmware/nekouse_esp32/queue_self_test/queue_self_test.ino`

**Interfaces:**
- Produces `TelemetryRecord`, `historyJson`, `latestJson`, and `OfflineTelemetryQueue::{begin,clear,enqueue,peek,pop,size}`.

- [ ] **Step 1: Write the failing device self-test**

The test sketch must mount LittleFS, clear the queue, enqueue timestamps `1700000000001` and `1700000000002`, reconstruct the queue object, verify persistence/FIFO, pop once, and print only `QUEUE_SELF_TEST_PASS` on success. Every failure prints `QUEUE_SELF_TEST_FAIL:<reason>`.

```bash
arduino-cli compile --fqbn esp32:esp32:esp32 firmware/nekouse_esp32/queue_self_test
```

Expected: FAIL because the types do not exist.

- [ ] **Step 2: Define the compact record**

Create `TelemetryRecord.h`:

```cpp
#pragma once
#include <Arduino.h>
struct TelemetryRecord {
  float suhu;
  float udara;
  uint16_t tanah;
  uint16_t hujan;
  uint16_t gas;
  int64_t timestampMs;
};
static_assert(sizeof(TelemetryRecord) <= 32, "TelemetryRecord must stay compact");
String historyJson(const TelemetryRecord& value);
String latestJson(const TelemetryRecord& value, bool kamar, bool tengah,
                  bool dapur, bool depan, bool art, bool relay);
```

- [ ] **Step 3: Define the queue contract**

Create `OfflineTelemetryQueue.h`:

```cpp
#pragma once
#include <Arduino.h>
#include <FS.h>
#include "TelemetryRecord.h"
class OfflineTelemetryQueue {
 public:
  static constexpr uint16_t kCapacity = 720;
  OfflineTelemetryQueue(fs::FS& fs, const char* dataPath, const char* metaPath);
  bool begin();
  bool clear();
  bool enqueue(const TelemetryRecord& value);
  bool peek(TelemetryRecord& value);
  bool pop();
  uint16_t size() const;
 private:
  struct Metadata { uint32_t magic; uint16_t head; uint16_t count; };
  static constexpr uint32_t kMagic = 0x4E454B4F;
  fs::FS& fs_;
  const char* dataPath_;
  const char* metaPath_;
  Metadata metadata_{};
  bool loadMetadata();
  bool saveMetadata();
  bool writeAt(uint16_t index, const TelemetryRecord& value);
  bool readAt(uint16_t index, TelemetryRecord& value);
};
```

Implement a binary ring buffer in `.cpp`. Full enqueue overwrites and advances the oldest record; pop advances metadata without rewriting the full file. Serialize JSON with numeric values and literal booleans.

- [ ] **Step 4: Compile and run the self-test**

```bash
arduino-cli compile --fqbn esp32:esp32:esp32 firmware/nekouse_esp32/queue_self_test
arduino-cli board list
arduino-cli upload -p /dev/ttyUSB0 --fqbn esp32:esp32:esp32 firmware/nekouse_esp32/queue_self_test
arduino-cli monitor -p /dev/ttyUSB0 -c baudrate=115200
```

Expected: `QUEUE_SELF_TEST_PASS`. Use the explicit port from `board list` if different.

- [ ] **Step 5: Checkpoint**

```bash
git add firmware/nekouse_esp32/TelemetryRecord.h firmware/nekouse_esp32/OfflineTelemetryQueue.* firmware/nekouse_esp32/queue_self_test
git commit -m "feat: add persistent ESP32 telemetry queue"
```

---

### Task 4: Authenticate ESP32 and Upload/Replay Telemetry

**Files:**
- Create: `firmware/nekouse_esp32/FirebaseTelemetry.h`
- Create: `firmware/nekouse_esp32/FirebaseTelemetry.cpp`
- Modify: `firmware/nekouse_esp32/nekouse_esp32.ino`

**Interfaces:**
- Consumes `TelemetryRecord`, `OfflineTelemetryQueue`, secret macros, actuator state, Wi-Fi, and NTP.
- Produces `begin`, `loop`, `ready`, `clockReady`, `nowMs`, `publishLatest`, `publishHistory`.

- [ ] **Step 1: Install the maintained client**

```bash
arduino-cli lib install FirebaseClient
arduino-cli lib list | rg '^FirebaseClient'
```

Use `UserAuth`, `FirebaseApp::loop()`, `RealtimeDatabase::set<object_t>`, and `push<object_t>`.

- [ ] **Step 2: Create the uploader interface**

```cpp
struct ActuatorState { bool kamar, tengah, dapur, depan, art, relay; };
class FirebaseTelemetry {
 public:
  explicit FirebaseTelemetry(OfflineTelemetryQueue& queue);
  void begin();
  void loop();
  bool ready() const;
  bool clockReady() const;
  int64_t nowMs() const;
  void publishLatest(const TelemetryRecord&, const ActuatorState&);
  void publishHistory(const TelemetryRecord&);
 private:
  OfflineTelemetryQueue& queue_;
  bool historyInFlight_ = false;
  bool replayInFlight_ = false;
  TelemetryRecord pendingHistory_{};
  TelemetryRecord pendingReplay_{};
  void replayOne();
};
```

- [ ] **Step 3: Implement auth, NTP, and safe callbacks**

Start `FirebaseTelemetry.cpp` with:

```cpp
#define ENABLE_USER_AUTH
#define ENABLE_DATABASE
#include <WiFiClientSecure.h>
#include <FirebaseClient.h>
#include <LittleFS.h>
#include <time.h>
#include "FirebaseTelemetry.h"
#include "secrets.h"
static constexpr char kLatestPath[] = "/devices/hub-utama/latest";
static constexpr char kHistoryPath[] = "/devices/hub-utama/history";
static constexpr time_t kMinimumValidEpoch = 1700000000;
```

Initialize `UserAuth` from secret macros, bind `RealtimeDatabase`, set its URL, call `configTime(0, 0, "pool.ntp.org", "time.google.com")`, and always call `app.loop()`. Logs may contain task name and numeric code, never token/auth payload.

- [ ] **Step 4: Implement writes and acknowledgements**

```cpp
Database.set<object_t>(asyncClient, kLatestPath,
  object_t(latestJson(record, state.kamar, state.tengah, state.dapur,
                      state.depan, state.art, state.relay)),
  latestCallback, "latest");
Database.push<object_t>(asyncClient, kHistoryPath,
  object_t(historyJson(record)), historyCallback, "history");
```

Do not create history before NTP time is valid. Failed live history is enqueued. Replay removes a record only after a successful callback; only one live history write and one replay may be in flight.

- [ ] **Step 5: Integrate rollover-safe timers**

In the sketch:

```cpp
static constexpr unsigned long LATEST_INTERVAL = 5000;
static constexpr unsigned long HISTORY_INTERVAL = 60000;
unsigned long prevLatestMillis = 0;
unsigned long prevHistoryMillis = 0;
OfflineTelemetryQueue telemetryQueue(LittleFS, "/telemetry.bin", "/telemetry.meta");
FirebaseTelemetry firebaseTelemetry(telemetryQueue);
```

Mount LittleFS and start telemetry after Wi-Fi setup. LittleFS failure disables persistence but not the web server. Call `firebaseTelemetry.loop()` every loop. Construct records after sensor refresh, using `millis() - previous >= interval` checks.

- [ ] **Step 6: Compile and protect local behavior**

```bash
arduino-cli compile --fqbn esp32:esp32:esp32 firmware/nekouse_esp32
curl --fail http://ESP32_IP/sensor
curl --fail 'http://ESP32_IP/lampu?ruang=tengah&status=1&bright=50'
curl --fail 'http://ESP32_IP/relay?status=1'
curl --fail 'http://ESP32_IP/relay?status=0'
```

Expected: compile succeeds, sensor keys are unchanged, and commands return `OK`.

- [ ] **Step 7: Checkpoint**

```bash
git add firmware/nekouse_esp32/FirebaseTelemetry.* firmware/nekouse_esp32/nekouse_esp32.ino
git commit -m "feat: upload ESP32 telemetry to Firebase"
```

---

### Task 5: Add the Android Realtime Database Channel

**Files:**
- Create: `android/app/src/main/kotlin/com/example/witdget/FirebaseTelemetryChannel.kt`
- Modify: `android/app/src/main/kotlin/com/example/witdget/MainActivity.kt`
- Modify: `android/app/build.gradle.kts`

**Interfaces:**
- Produces channel `nekouse/firebase_telemetry`, methods `getLatest` and `getHistory`.

- [ ] **Step 1: Add the dependency**

```kotlin
implementation("com.google.firebase:firebase-database")
```

- [ ] **Step 2: Implement the channel shell**

```kotlin
class FirebaseTelemetryChannel {
    fun register(engine: FlutterEngine) {
        MethodChannel(engine.dartExecutor.binaryMessenger, "nekouse/firebase_telemetry")
            .setMethodCallHandler { call, result ->
                if (FirebaseAuth.getInstance().currentUser == null) {
                    result.error("UNAUTHENTICATED", "User is not signed in", null)
                    return@setMethodCallHandler
                }
                when (call.method) {
                    "getLatest" -> getLatest(result)
                    "getHistory" -> {
                        val fromMs = call.argument<Number>("fromMs")?.toLong()
                        val toMs = call.argument<Number>("toMs")?.toLong()
                        if (fromMs == null || toMs == null || fromMs > toMs)
                            result.error("INVALID_RANGE", "Invalid history range", null)
                        else getHistory(fromMs, toMs, result)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
```

`getLatest` uses `devices/hub-utama/latest.get()`. `getHistory` uses `orderByChild("timestamp").startAt(fromMs.toDouble()).endAt(toMs.toDouble()).get()`. Recursively convert snapshot values to platform-channel-safe maps/lists. Map failures to `PERMISSION_DENIED`, `NO_DATA`, or `DATABASE_ERROR`.

- [ ] **Step 3: Register and compile**

Add `FirebaseTelemetryChannel().register(flutterEngine)` at the end of `configureFlutterEngine`.

```bash
flutter clean
flutter pub get
flutter build apk --debug
```

Expected: debug APK created and Kotlin compilation succeeds.

- [ ] **Step 4: Checkpoint**

```bash
git add android/app/build.gradle.kts android/app/src/main/kotlin/com/example/witdget/MainActivity.kt android/app/src/main/kotlin/com/example/witdget/FirebaseTelemetryChannel.kt
git commit -m "feat: expose Firebase telemetry to Flutter"
```

---

### Task 6: Move Flutter Sensor Reads to Firebase

**Files:**
- Create: `lib/services/sensor_data_service.dart`
- Create: `test/services/sensor_data_service_test.dart`
- Modify: `lib/models/sensor_snapshot.dart`
- Modify: `test/models/sensor_snapshot_test.dart`
- Modify: `lib/screens/auth_gate.dart`
- Modify: `lib/screens/home_shell.dart`
- Modify: `lib/main.dart`
- Modify: `test/widget_test.dart`

**Interfaces:**
- Produces `SensorDataService.fetchLatest()` and `fetchHistory(DateTime from, DateTime to)`.

- [ ] **Step 1: Write the failing Firebase payload test**

```dart
test('parses Firebase booleans and timestamp', () {
  final snapshot = SensorSnapshot.fromJson({
    'suhu': 28.5, 'udara': 65, 'tanah': 3100, 'hujan': 2400, 'gas': 480,
    'kamar': true, 'tengah': false, 'dapur': true, 'depan': false,
    'art': true, 'relay': true, 'timestamp': 1790000000000,
  });
  expect(snapshot.recordedAt, DateTime.fromMillisecondsSinceEpoch(1790000000000));
  expect(snapshot.lightStates['kamar'], isFalse);
  expect(snapshot.lightStates['tengah'], isTrue);
  expect(snapshot.relayOn, isTrue);
});
```

```bash
flutter test test/models/sensor_snapshot_test.dart
```

Expected: FAIL because timestamp/boolean support is missing.

- [ ] **Step 2: Extend SensorSnapshot compatibly**

Add nullable `recordedAt`. Parse state and timestamp with:

```dart
bool state(String key) => switch (json[key]) {
  final bool value => value,
  final num value => value == 1,
  _ => false,
};
final timestamp = (json['timestamp'] as num?)?.toInt();
```

Keep the existing room polarity mapping; old HTTP payloads get `recordedAt == null`.

- [ ] **Step 3: Write failing service tests**

```dart
test('memory service returns configured latest snapshot', () async {
  final expected = SensorSnapshot.fromJson({
    'suhu': 27, 'udara': 70, 'tanah': 2000, 'hujan': 3000,
    'gas': 150, 'timestamp': 1790000000000,
  });
  final service = MemorySensorDataService(latest: expected);
  expect(await service.fetchLatest(), same(expected));
});

test('history rejects inverted range', () async {
  final service = MemorySensorDataService();
  expect(() => service.fetchHistory(DateTime(2026, 1, 2), DateTime(2026, 1, 1)),
      throwsA(isA<SensorDataException>()));
});
```

- [ ] **Step 4: Implement the abstraction**

```dart
abstract class SensorDataService {
  Future<SensorSnapshot> fetchLatest();
  Future<List<SensorSnapshot>> fetchHistory(DateTime from, DateTime to);
}
class SensorDataException implements Exception {
  const SensorDataException(this.message);
  final String message;
  @override String toString() => message;
}
class PlatformSensorDataService implements SensorDataService {
  static const _channel = MethodChannel('nekouse/firebase_telemetry');
}
class MemorySensorDataService implements SensorDataService {
  MemorySensorDataService({this.latest, List<SensorSnapshot>? history})
      : history = history ?? <SensorSnapshot>[];
  SensorSnapshot? latest;
  final List<SensorSnapshot> history;
}
```

Implement both methods. Reject malformed maps and inverted ranges. Map native error codes to safe Indonesian messages.

- [ ] **Step 5: Inject the service and replace polling**

Add required `SensorDataService` fields to `AuthGate` and `HomeShell`; instantiate `PlatformSensorDataService` in `main.dart`. Keep `Esp32Service.fetchSensor()` only for login/startup IP validation.

In HomeShell, change polling to 5 seconds and use:

```dart
final data = await widget.sensorDataService.fetchLatest();
_lastUpdated = data.recordedAt ?? DateTime.now();
```

Mark disconnected when the timestamp age exceeds 15 seconds. Keep every `setLight` and `setRelay` call on `Esp32Service`.

- [ ] **Step 6: Make tests channel-independent and run verification**

Inject `MemorySensorDataService` in widget tests.

```bash
flutter test test/models/sensor_snapshot_test.dart test/services/sensor_data_service_test.dart
flutter test
flutter analyze
```

Expected: all tests pass and analysis is clean. If sandbox sockets fail before assertions, record the infrastructure error and do not claim a pass.

- [ ] **Step 7: Checkpoint**

```bash
git add lib test
git commit -m "feat: read live sensor data from Firebase"
```

---

### Task 7: End-to-End Verification

**Files:**
- Modify: `docs/FIREBASE_TELEMETRY_SETUP.md`
- Modify other files only for verified defects.

**Interfaces:**
- Produces verified security, cadence, replay, Android reads, and local controls.

- [ ] **Step 1: Verify database cadence**

Run ESP32 for 3 minutes. Confirm `latest.timestamp` changes about every 5 seconds and `history` gains one child about every 60 seconds. Confirm no credential is stored in telemetry.

- [ ] **Step 2: Verify all security identities**

Repeat the five Rules Playground cases from Task 2. All must match before release.

- [ ] **Step 3: Verify offline replay**

Block internet but keep local Wi-Fi, wait 3 minutes, and verify local endpoints/controls. Restore internet. Expected: queued minute records appear by original timestamp and queue size returns to zero. In the self-test, enqueue 721 entries and verify size is 720 with the oldest replaced.

- [ ] **Step 4: Verify Android split data paths**

```bash
flutter devices
flutter run -d ANDROID_DEVICE_ID
```

Use the concrete ID printed by `flutter devices`. Confirm Firebase sensor updates, offline state after 15 seconds of stale data, local lamp/pump control, rollback on command failure, and no crash during Firebase outage.

- [ ] **Step 5: Run final regression commands**

```bash
arduino-cli compile --fqbn esp32:esp32:esp32 firmware/nekouse_esp32
flutter analyze
flutter test
flutter build apk --debug
```

Expected: both builds succeed, analysis is clean, and tests pass or are explicitly recorded as environment-blocked before assertions.

- [ ] **Step 6: Record evidence without secrets**

Document board FQBN, database region/hostname, cadence, tested replay duration, Android API/device, and exact blocked-test errors. Do not record credentials, user email, token, or private IP.

```bash
git add docs/FIREBASE_TELEMETRY_SETUP.md
git commit -m "docs: record Firebase telemetry verification"
```

## References

- FirebaseClient authenticated RTDB example: https://github.com/mobizt/FirebaseClient/blob/main/examples/BareMinimum/RealtimeDatabase/RealtimeDatabase.ino
- FirebaseClient Set/Push examples: https://github.com/mobizt/FirebaseClient/tree/main/examples/RealtimeDatabase
- Firebase UID rule conditions: https://firebase.google.com/docs/database/security/rules-conditions
- Firebase validation/index rules: https://firebase.google.com/docs/database/security
- Android range queries: https://firebase.google.com/docs/database/android/lists-of-data

## Self-Review Result

- Spec coverage: cadence, retention, dedicated account, rules, NTP, queue, Android Firebase reads, local commands, errors, and end-to-end tests each have a task.
- Placeholder scan: hardware/Firebase runtime values are explicit operator inputs; no function or error policy is left undefined.
- Type consistency: record, queue, uploader, sensor service, timestamp, channel name, method names, paths, and device ID match across tasks.
