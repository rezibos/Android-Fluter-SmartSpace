# SDD ledger — plan: docs/superpowers/plans/2026-12-04-esp32-live-firebase-history.md
Pre-flight: HomeShell produces one ESP32 snapshot consumed by all current-state screens; SensorScreen independently consumes Firebase history.
Ruling: Git metadata is unavailable in this managed workspace, so git task scripts and commits are skipped; cost if wrong is loss of per-task history, not a runtime behavior change.
Task 1: complete — HomeShell polls Esp32Service.fetchSensor and has no production call to SensorDataService.fetchLatest.
Task 2: complete — chart headline/status overlay ESP32 live data while Firebase points and statistics remain unchanged.
Task 3: complete — analyzer clean and Flutter bundle build passed; Flutter tests are infrastructure-blocked before assertions by sandbox localhost socket denial.
Final: fixed ControlScreen dummy offline readings — last ESP32 snapshot is retained, with placeholders only before the first response.
Final: fixed Firebase history masquerading as current data — absent live ESP32 data produces an unknown headline/status while retaining historical statistics.
Final: fixed history failure hiding live cards — empty historical series are shown with current ESP32 values during loading/error.
Final: fixed stale notification safety state — open notification route listens to centralized ESP32 snapshot and connection notifiers.
Final: minor (deferred): physical ESP32/Firebase end-to-end verification requires the target phone and live hardware.
