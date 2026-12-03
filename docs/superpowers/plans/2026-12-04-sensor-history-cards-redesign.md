# Sensor History Cards Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the current decorative Grafik Sensor screen with five full-width Firebase history cards for Gas, Suhu Ruangan, Kelembapan Udara, Kelembapan Tanah, and Sensor Hujan.

**Architecture:** A pure Dart history model transforms timestamped `SensorSnapshot` records into bucketed series and statistics. `SensorScreen` owns range/loading/error state and requests one shared Firebase history list; a reusable `SensorHistoryCard` and generic painter render each metric consistently.

**Tech Stack:** Flutter, Dart, Firebase Realtime Database through `SensorDataService`, CustomPainter, `flutter_test`.

## Global Constraints

- Header text is exactly `ANALISIS RUANG` and `Riwayat Sensor`.
- Remove the header LIVE/OFFLINE badge, updated-at text, duplicate gas alarm, instruction text, decorative icons, and old session-only chart.
- Render five full-width cards in this order: Gas, Suhu Ruangan, Kelembapan Udara, Kelembapan Tanah, Sensor Hujan.
- Ranges are exactly 24 hours, 7 days, and 30 days.
- Bucket widths are 15 minutes, 1 hour, and 4 hours respectively.
- Gas threshold uses the current setting, default 400; rain threshold is 2500.
- Missing timestamps and missing metric values do not create fabricated points.
- Existing Firebase latest polling and local ESP32 lamp/pump control remain unchanged.
- Git commits are skipped because the user explicitly approved direct workspace edits without Git.

## File Map

- Create `lib/models/sensor_history.dart`: ranges, metric definitions, points, series, bucketing, statistics, statuses.
- Create `lib/widgets/sensor_history_card.dart`: reusable card, axes, threshold, line painter, empty state, loading skeleton.
- Replace `lib/screens/sensor_screen.dart`: page header, range selector, async history query, error/retry, five cards.
- Modify `lib/screens/home_shell.dart`: pass `SensorDataService`, remove `_gasHistory`, remove obsolete screen arguments.
- Create `test/models/sensor_history_test.dart`: bucket/statistic/status tests.
- Create `test/screens/sensor_screen_test.dart`: hierarchy, removal, range switching, loading/error/retry tests.
- Modify `test/widget_test.dart`: expect new page title and inject deterministic history.

---

### Task 1: Build the Pure History Aggregation Model

**Files:**
- Create: `lib/models/sensor_history.dart`
- Create: `test/models/sensor_history_test.dart`

**Interfaces:**
- Consumes: `List<SensorSnapshot>`, `HistoryRange`, `SensorMetric`, `gasThreshold`.
- Produces: `HistoryRange.duration`, `HistoryRange.bucketSize`, `SensorHistory.build(...)`, and five `SensorSeries` objects.

- [ ] **Step 1: Write failing range and aggregation tests**

Create tests that assert:

```dart
expect(HistoryRange.day.bucketSize, const Duration(minutes: 15));
expect(HistoryRange.week.bucketSize, const Duration(hours: 1));
expect(HistoryRange.month.bucketSize, const Duration(hours: 4));
```

Build snapshots at 00:01, 00:10, and 00:16 with gas 100, 300, and 500. Assert day aggregation produces two points with values 200 and 500; statistics remain minimum 100, average 300, maximum 500; newest is 500.

Add tests that a null `recordedAt` is ignored, input is sorted, gas 500 is `BAHAYA` at threshold 400, rain 2400 is `HUJAN`, and soil 3000 is `KERING`.

- [ ] **Step 2: Run RED**

```bash
DART_TOOL_HOME=/tmp/nekouse-dart-tool FLUTTER_SUPPRESS_ANALYTICS=true /tmp/flutter-writable/bin/flutter test test/models/sensor_history_test.dart
```

Expected: compile failure because `sensor_history.dart` does not exist.

- [ ] **Step 3: Implement exact model types**

Define:

```dart
enum HistoryRange {
  day(label: '24 jam', duration: Duration(hours: 24), bucketSize: Duration(minutes: 15)),
  week(label: '7 hari', duration: Duration(days: 7), bucketSize: Duration(hours: 1)),
  month(label: '30 hari', duration: Duration(days: 30), bucketSize: Duration(hours: 4));
}

enum SensorMetric { gas, temperature, humidity, soil, rain }

class SensorPoint {
  const SensorPoint(this.time, this.value);
  final DateTime time;
  final double value;
}

class SensorSeries {
  const SensorSeries({required this.metric, required this.points,
    required this.latest, required this.minimum, required this.average,
    required this.maximum, required this.status, this.threshold});
}
```

Implement `SensorHistory.build` as a pure function. Filter snapshots to `[from,to]`, ignore null timestamps, sort ascending, calculate statistics from raw valid readings, bucket using epoch milliseconds divided by `bucketSize.inMilliseconds`, and average every bucket. Return an empty series with nullable statistics when no values exist.

- [ ] **Step 4: Run GREEN and analyze**

```bash
DART_TOOL_HOME=/tmp/nekouse-dart-tool FLUTTER_SUPPRESS_ANALYTICS=true /tmp/flutter-writable/bin/flutter test test/models/sensor_history_test.dart
DART_TOOL_HOME=/tmp/nekouse-dart-tool FLUTTER_SUPPRESS_ANALYTICS=true /tmp/flutter-writable/bin/flutter analyze
```

Expected: model assertions pass; if the sandbox socket blocks tests before assertions, record the exact infrastructure failure and require analysis to report no issues.

---

### Task 2: Build the Reusable Full-Width History Card

**Files:**
- Create: `lib/widgets/sensor_history_card.dart`
- Create: `test/widgets/sensor_history_card_test.dart`

**Interfaces:**
- Consumes: `SensorSeries`, range, theme colors, formatter, axis labels.
- Produces: `SensorHistoryCard`, `SensorHistoryCard.loading`, and `SensorHistoryLinePainter`.

- [ ] **Step 1: Write failing widget/source tests**

Test a Gas series with three points and threshold 400. Assert the card displays `GAS`, `551 ADC`, `BAHAYA`, `Ambang 400`, `Terendah`, `Rata-rata`, and `Tertinggi`. Test an empty series displays `Belum ada data pada periode ini.` and em dashes. Test the loading constructor renders keys `history-card-skeleton` and no `CircularProgressIndicator`.

- [ ] **Step 2: Run RED**

```bash
DART_TOOL_HOME=/tmp/nekouse-dart-tool FLUTTER_SUPPRESS_ANALYTICS=true /tmp/flutter-writable/bin/flutter test test/widgets/sensor_history_card_test.dart
```

Expected: compile failure because `SensorHistoryCard` does not exist.

- [ ] **Step 3: Implement the card structure**

Use a full-width `Container` with 20px radius and 16–18px padding. The top row contains uppercase metric name/value on the left and a compact text status pill on the right. Do not add icons.

The chart section uses a 35px Y-axis column, a `CustomPaint` plot, and an X-axis row. `SensorHistoryLinePainter` draws three horizontal grid lines, an optional dashed threshold, a line only when at least two points exist, and a marker for the newest point. It scales values using logical fixed bounds for humidity (0–100), soil/rain/gas (0–4095 unless visible threshold/data needs a tighter upper bound), and padded data bounds for temperature.

The footer renders minimum, average, and maximum. Format Gas/Tanah/Hujan as integer ADC, Suhu with one decimal °C, and humidity as integer percent.

- [ ] **Step 4: Run GREEN and analyze**

Run the focused widget test and `flutter analyze`. Expected: no analyzer issues; report socket restriction separately if the test runner cannot bind localhost.

---

### Task 3: Replace SensorScreen with Firebase History State

**Files:**
- Replace: `lib/screens/sensor_screen.dart`
- Create: `test/screens/sensor_screen_test.dart`

**Interfaces:**
- Consumes: `SensorDataService`, `SensorSnapshot? latest`, `gasThreshold`.
- Produces: period selector, one query per period, loading/error/empty states, five ordered cards.

- [ ] **Step 1: Write failing screen tests**

Use `MemorySensorDataService` with timestamped records. Assert:

```dart
expect(find.text('ANALISIS RUANG'), findsOneWidget);
expect(find.text('Riwayat Sensor'), findsOneWidget);
expect(find.text('LIVE'), findsNothing);
expect(find.textContaining('Alarm aktif'), findsNothing);
expect(find.text('GAS'), findsOneWidget);
expect(find.text('SUHU RUANGAN'), findsOneWidget);
expect(find.text('KELEMBAPAN UDARA'), findsOneWidget);
expect(find.text('KELEMBAPAN TANAH'), findsOneWidget);
expect(find.text('SENSOR HUJAN'), findsOneWidget);
```

Create a recording fake and assert tapping `7 hari` calls `fetchHistory(now - 7 days, now)`. Configure `nextFailure`, assert the inline message `Riwayat sensor tidak dapat dimuat.` and button `Coba lagi`, then tap retry and assert another request.

- [ ] **Step 2: Run RED**

Run the focused screen test. Expected: failures because the current screen still shows `Grafik Sensor`, `LIVE`, alarm/status cards, and has no history service.

- [ ] **Step 3: Implement the new screen**

Change the constructor to:

```dart
const SensorScreen({super.key, required this.sensorDataService,
  required this.latest, required this.gasThreshold, this.now});
final SensorDataService sensorDataService;
final SensorSnapshot? latest;
final int gasThreshold;
final DateTime Function()? now;
```

In `initState`, query day history. `_load(range)` sets loading, calculates `to = now()` and `from = to.subtract(range.duration)`, calls `fetchHistory`, builds all series once, and guards `mounted`. Period changes call `_load` only when the range differs.

Render exact header copy, three compact range pills, a shared inline error/retry panel, and the five cards in approved order. While loading with no cached history, show five skeleton cards. If refresh fails with cached history, retain cards and show the error panel.

- [ ] **Step 4: Run GREEN and analyze**

Run screen tests and `flutter analyze`. Expected: no analyzer issues and all assertions pass when the environment permits sockets.

---

### Task 4: Integrate with HomeShell and Remove Session History

**Files:**
- Modify: `lib/screens/home_shell.dart`
- Modify: `test/widget_test.dart`

**Interfaces:**
- Consumes: existing `widget.sensorDataService`, current `SensorSnapshot`, gas threshold.
- Produces: new SensorScreen constructor usage with no `_gasHistory` state.

- [ ] **Step 1: Update failing integration expectations**

Change widget expectations from `Grafik Sensor` to `Riwayat Sensor`. Seed `CountingSensorDataService.history` with timestamped snapshots so the page can render cards. Add source assertions that `sensor_screen.dart` does not contain `LIVE`, `AlarmBanner`, `SensorCard(`, or `Riwayat sesi ini`.

- [ ] **Step 2: Remove obsolete state and wire service**

Delete `_gasHistory`, its append/trim logic in `_poll`, and the old `gasHistory`/`connected` SensorScreen arguments. Construct:

```dart
SensorScreen(
  sensorDataService: widget.sensorDataService,
  latest: _snapshot,
  gasThreshold: _gasThreshold,
)
```

- [ ] **Step 3: Run final verification**

```bash
DART_TOOL_HOME=/tmp/nekouse-dart-tool FLUTTER_SUPPRESS_ANALYTICS=true /tmp/flutter-writable/bin/flutter analyze
DART_TOOL_HOME=/tmp/nekouse-dart-tool FLUTTER_SUPPRESS_ANALYTICS=true /tmp/flutter-writable/bin/flutter test
flutter build apk --debug
```

Expected: analyzer reports no issues; tests pass outside the sandbox socket restriction; user-terminal APK build succeeds.

- [ ] **Step 4: Perform visual verification on Android**

Run on the concrete Android device. Verify all cards are full-width, all five can be scrolled above the bottom navigation, there is no duplicate alarm/LIVE/updated/instruction UI, range taps reload the correct period, and loading/error/empty states match the specification.

## Self-Review Result

- Spec coverage: every visual removal, all five cards, three ranges, bucketing, thresholds, statistics, data states, component boundaries, and verification are assigned to a task.
- Placeholder scan: no production behavior or interface is left unspecified.
- Type consistency: `HistoryRange`, `SensorMetric`, `SensorPoint`, `SensorSeries`, `SensorHistory.build`, `SensorHistoryCard`, and the new `SensorScreen` constructor are consistent across tasks.
