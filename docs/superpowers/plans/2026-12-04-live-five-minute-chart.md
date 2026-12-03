# Live Five-Minute Chart Implementation Plan

**Goal:** Add an ESP32-backed five-minute live chart with minute labels while preserving Firebase history ranges.

**Spec:** `docs/superpowers/specs/2026-12-04-live-five-minute-chart-design.md`

### Task 1: Add live range and timestamped ESP32 samples

- Add `HistoryRange.live` with five-minute duration and two-second bucket.
- Add a safe way to timestamp a `SensorSnapshot` locally.
- Test range values and timestamp copying.

### Task 2: Maintain the live rolling buffer

- Change HomeShell polling to two seconds.
- Store and prune five minutes of snapshots in `SensorScreen`.
- Make live selection skip Firebase queries and rebuild from the buffer.
- Keep history selections using the existing Firebase flow.

### Task 3: Render minute-scale labels and verify

- Render six one-minute labels for the five-minute window.
- Verify analyzer, tests where permitted, and Flutter bundle compilation.
