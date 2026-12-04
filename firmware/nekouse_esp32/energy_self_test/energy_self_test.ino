#include "../EnergyAccumulator.h"
#include "../EnergyAccumulator.cpp"
#include "../EnergyStateStore.h"
#include "../EnergyStateStore.cpp"

#include <LittleFS.h>

void fail(const char* reason) {
  Serial.print("ENERGY_SELF_TEST_FAIL: ");
  Serial.println(reason);
  while (true) delay(1000);
}

void expectNear(float actual, float expected, float tolerance, const char* reason) {
  if (fabsf(actual - expected) > tolerance) fail(reason);
}

EnergyClock clockAt(const char* date, uint8_t hour) {
  EnergyClock clock{};
  strncpy(clock.date, date, sizeof(clock.date) - 1);
  clock.hour = hour;
  return clock;
}

EnergyClock clockAt(
  const char* date,
  uint8_t hour,
  uint8_t minute,
  uint8_t second
) {
  EnergyClock clock = clockAt(date, hour);
  clock.minute = minute;
  clock.second = second;
  return clock;
}

EnergyInputs allOff() {
  return EnergyInputs{};
}

void testPowerFormula() {
  expectNear(EnergyAccumulator::estimateWatts(allOff()), 8.0F, 0.01F, "standby");

  EnergyInputs kamar = allOff();
  kamar.kamar = true;
  expectNear(EnergyAccumulator::estimateWatts(kamar), 26.0F, 0.01F, "kamar");

  EnergyInputs pwm = allOff();
  pwm.tengah = true;
  pwm.tengahDuty = 128;
  expectNear(EnergyAccumulator::estimateWatts(pwm), 17.04F, 0.1F, "pwm-50");

  EnergyInputs pump = allOff();
  pump.relay = true;
  expectNear(EnergyAccumulator::estimateWatts(pump), 73.0F, 0.01F, "pump");
}

void testAccumulationAndRollover() {
  EnergyAccumulator accumulator;
  EnergyInputs inputs = allOff();
  inputs.overrideWatts = 1000.0F;
  int64_t timestamp = 1796320800000LL;
  accumulator.update(timestamp, clockAt("2026-12-04", 10), inputs);
  for (int index = 0; index < 12; index++) {
    timestamp += 5LL * 60LL * 1000LL;
    accumulator.update(timestamp, clockAt("2026-12-04", index == 11 ? 11 : 10), inputs);
  }
  expectNear(accumulator.todayKwh(), 1.0F, 0.001F, "one-hour-kwh");
  EnergySnapshot closedHour{};
  if (!accumulator.takeClosedHour(closedHour)) fail("hour-rollover");
  expectNear(closedHour.kwh, 1.0F, 0.001F, "closed-hour-kwh");

  timestamp += 60LL * 1000LL;
  accumulator.update(timestamp, clockAt("2026-12-05", 0), inputs);
  EnergySnapshot closedDay{};
  if (!accumulator.takeClosedDay(closedDay)) fail("day-rollover");
  if (strcmp(closedDay.date, "2026-12-04") != 0) fail("closed-day-key");
  if (accumulator.todayKwh() != 0.0F) fail("new-day-reset");

  const float before = accumulator.todayKwh();
  accumulator.update(timestamp - 1000, clockAt("2026-12-05", 0), inputs);
  expectNear(accumulator.todayKwh(), before, 0.000001F, "negative-delta");
}

void testBoundarySplitAndRestart() {
  EnergyInputs inputs = allOff();
  inputs.overrideWatts = 1000.0F;
  EnergyAccumulator accumulator;
  const int64_t start = 1796320790000LL;
  accumulator.update(start, clockAt("2026-12-04", 23, 59, 50), inputs);
  accumulator.update(
    start + 30000,
    clockAt("2026-12-05", 0, 0, 20),
    inputs
  );
  EnergySnapshot closedDay{};
  if (!accumulator.takeClosedDay(closedDay)) fail("split-day-rollover");
  expectNear(closedDay.kwh, 10.0F / 3600.0F, 0.00001F, "old-day-split");
  expectNear(accumulator.todayKwh(), 20.0F / 3600.0F, 0.00001F, "new-day-split");

  EnergyAccumulator restored;
  restored.restore(
    "2026-12-05",
    0,
    start + 30000,
    1000.0F,
    accumulator.todayKwh(),
    accumulator.hourKwh(),
    1000.0F,
    1
  );
  restored.update(
    start + 4LL * 60LL * 1000LL,
    clockAt("2026-12-05", 0, 3, 50),
    inputs
  );
  expectNear(
    restored.todayKwh(),
    accumulator.todayKwh(),
    0.00001F,
    "restart-downtime"
  );
}

void testMinuteSnapshot() {
  EnergyInputs inputs = allOff();
  inputs.overrideWatts = 600.0F;
  EnergyAccumulator accumulator;
  const int64_t start = 1796320800000LL;
  accumulator.update(start, clockAt("2026-12-04", 10, 0, 0), inputs);
  accumulator.update(
    start + 60000,
    clockAt("2026-12-04", 10, 1, 0),
    inputs
  );
  const EnergySnapshot minute = accumulator.minuteSnapshot();
  expectNear(minute.kwh, 0.01F, 0.00001F, "minute-kwh");
  expectNear(minute.watts, 600.0F, 0.01F, "minute-watts");
  if (minute.updatedAtMs != start + 60000) fail("minute-timestamp");
}

void testPersistence() {
  if (!LittleFS.begin(true)) fail("littlefs");
  LittleFS.remove("/energy-test.bin");
  LittleFS.remove("/energy-test.tmp");
  EnergyPersistentState expected{};
  strncpy(expected.date, "2026-12-04", sizeof(expected.date) - 1);
  expected.hour = 21;
  expected.lastTimestampMs = 1796400000000LL;
  expected.todayKwh = 1.25F;
  expected.hourKwh = 0.15F;
  expected.peakWatts = 87.0F;
  expected.pendingCount = 1;
  expected.pending[0].kind = kEnergyPendingHourly;
  expected.pending[0].snapshot.kwh = 0.14F;

  EnergyStateStore store(LittleFS, "/energy-test.bin", "/energy-test.tmp");
  if (!store.save(expected)) fail("state-save");
  EnergyPersistentState actual{};
  if (!store.load(actual)) fail("state-load");
  expectNear(actual.todayKwh, expected.todayKwh, 0.000001F, "state-kwh");
  if (actual.pendingCount != 1) fail("state-pending");

  LittleFS.remove("/energy-test.tmp");
  if (!LittleFS.rename("/energy-test.bin", "/energy-test.tmp")) {
    fail("state-temp-rename");
  }
  if (!store.load(actual)) fail("state-temp-recovery");
  expectNear(actual.todayKwh, expected.todayKwh, 0.000001F, "temp-kwh");
  if (!LittleFS.rename("/energy-test.tmp", "/energy-test.bin")) {
    fail("state-active-restore");
  }

  LittleFS.remove("/energy-test.bin");
  File corrupt = LittleFS.open("/energy-test.bin", FILE_WRITE);
  corrupt.print("bad");
  corrupt.close();
  if (store.load(actual)) fail("corrupt-state-accepted");
}

void setup() {
  Serial.begin(115200);
  testPowerFormula();
  testAccumulationAndRollover();
  testBoundarySplitAndRestart();
  testMinuteSnapshot();
  testPersistence();
  Serial.println("ENERGY_SELF_TEST_PASS");
}

void loop() {}
