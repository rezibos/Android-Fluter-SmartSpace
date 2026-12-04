#include "EnergyAccumulator.h"

#include <cstring>

namespace {

constexpr float kStandbyWatts = 8.0F;
constexpr float kLampWatts = 18.0F;
constexpr float kPumpWatts = 65.0F;

float pwmWatts(bool enabled, uint8_t duty) {
  return enabled ? kLampWatts * static_cast<float>(duty) / 255.0F : 0.0F;
}

}  // namespace

float EnergyAccumulator::estimateWatts(const EnergyInputs& inputs) {
  if (inputs.overrideWatts >= 0.0F) return inputs.overrideWatts;
  return kStandbyWatts +
         (inputs.kamar ? kLampWatts : 0.0F) +
         pwmWatts(inputs.tengah, inputs.tengahDuty) +
         pwmWatts(inputs.dapur, inputs.dapurDuty) +
         pwmWatts(inputs.depan, inputs.depanDuty) +
         pwmWatts(inputs.art, inputs.artDuty) +
         (inputs.relay ? kPumpWatts : 0.0F);
}

uint8_t EnergyAccumulator::countActiveDevices(const EnergyInputs& inputs) {
  return static_cast<uint8_t>(
    inputs.kamar + inputs.tengah + inputs.dapur + inputs.depan +
    inputs.art + inputs.relay
  );
}

void EnergyAccumulator::update(
  int64_t timestampMs,
  const EnergyClock& clock,
  const EnergyInputs& inputs
) {
  if (
    timestampMs <= 0 || clock.date[0] == '\0' || clock.hour > 23 ||
    clock.minute > 59 || clock.second > 59
  ) return;

  const float nextWatts = estimateWatts(inputs);
  const uint8_t nextActiveCount = countActiveDevices(inputs);
  if (!initialized_) {
    initialized_ = true;
    baselineReady_ = true;
    copyDate(date_, clock.date);
    hour_ = clock.hour;
    lastTimestampMs_ = timestampMs;
    currentWatts_ = nextWatts;
    peakWatts_ = nextWatts;
    activeDeviceCount_ = nextActiveCount;
    return;
  }
  const bool dayChanged = strncmp(date_, clock.date, sizeof(date_)) != 0;
  const bool hourChanged = dayChanged || hour_ != clock.hour;
  if (!baselineReady_) {
    if (hourChanged) {
      closedHour_ = snapshot(hourKwh_);
      closedHourReady_ = true;
      hourKwh_ = 0.0F;
    }
    if (dayChanged) {
      closedDay_ = snapshot(todayKwh_);
      closedDayReady_ = true;
      todayKwh_ = 0.0F;
      peakWatts_ = 0.0F;
      copyDate(date_, clock.date);
    }
    if (hourChanged) hour_ = clock.hour;
    lastTimestampMs_ = timestampMs;
    currentWatts_ = nextWatts;
    activeDeviceCount_ = nextActiveCount;
    if (nextWatts > peakWatts_) peakWatts_ = nextWatts;
    baselineReady_ = true;
    return;
  }
  if (timestampMs <= lastTimestampMs_) return;

  const int64_t deltaMs = timestampMs - lastTimestampMs_;
  int64_t oldPeriodMs = 0;
  int64_t newPeriodMs = 0;
  if (deltaMs <= kMaximumDeltaMs) {
    if (hourChanged) {
      const int64_t elapsedInNewHourMs =
        (static_cast<int64_t>(clock.minute) * 60LL + clock.second) * 1000LL +
        timestampMs % 1000LL;
      newPeriodMs = min(deltaMs, elapsedInNewHourMs);
      oldPeriodMs = deltaMs - newPeriodMs;
    } else {
      oldPeriodMs = deltaMs;
    }
  }
  addEnergy(oldPeriodMs);
  if (hourChanged) {
    closedHour_ = snapshot(hourKwh_);
    closedHourReady_ = true;
    hourKwh_ = 0.0F;
  }
  if (dayChanged) {
    closedDay_ = snapshot(todayKwh_);
    closedDayReady_ = true;
    todayKwh_ = 0.0F;
    peakWatts_ = 0.0F;
    copyDate(date_, clock.date);
  }
  if (hourChanged) hour_ = clock.hour;
  addEnergy(newPeriodMs);

  lastTimestampMs_ = timestampMs;
  currentWatts_ = nextWatts;
  activeDeviceCount_ = nextActiveCount;
  if (nextWatts > peakWatts_) peakWatts_ = nextWatts;
}

bool EnergyAccumulator::takeClosedHour(EnergySnapshot& snapshotValue) {
  if (!closedHourReady_) return false;
  snapshotValue = closedHour_;
  closedHourReady_ = false;
  return true;
}

bool EnergyAccumulator::takeClosedDay(EnergySnapshot& snapshotValue) {
  if (!closedDayReady_) return false;
  snapshotValue = closedDay_;
  closedDayReady_ = false;
  return true;
}

void EnergyAccumulator::restore(
  const char* dateValue,
  uint8_t hourValue,
  int64_t timestampMs,
  float currentWattsValue,
  float todayKwhValue,
  float hourKwhValue,
  float peakWattsValue,
  uint8_t activeDeviceCountValue
) {
  if (
    dateValue == nullptr || dateValue[0] == '\0' || hourValue > 23 ||
    timestampMs <= 0 || todayKwhValue < 0 || hourKwhValue < 0 ||
    peakWattsValue < 0
  ) {
    return;
  }
  initialized_ = true;
  baselineReady_ = false;
  copyDate(date_, dateValue);
  hour_ = hourValue;
  lastTimestampMs_ = timestampMs;
  currentWatts_ = currentWattsValue;
  todayKwh_ = todayKwhValue;
  hourKwh_ = hourKwhValue;
  peakWatts_ = peakWattsValue;
  activeDeviceCount_ = activeDeviceCountValue;
}

void EnergyAccumulator::addEnergy(int64_t durationMs) {
  if (durationMs <= 0) return;
  const float addedKwh = currentWatts_ * static_cast<float>(durationMs) /
                         3600000000.0F;
  todayKwh_ += addedKwh;
  hourKwh_ += addedKwh;
}

void EnergyAccumulator::copyDate(char destination[11], const char* source) {
  strncpy(destination, source, 10);
  destination[10] = '\0';
}

EnergySnapshot EnergyAccumulator::snapshot(float kwh) const {
  EnergySnapshot value{};
  copyDate(value.date, date_);
  value.hour = hour_;
  value.kwh = kwh;
  value.peakWatts = peakWatts_;
  value.watts = currentWatts_;
  value.updatedAtMs = lastTimestampMs_;
  return value;
}
