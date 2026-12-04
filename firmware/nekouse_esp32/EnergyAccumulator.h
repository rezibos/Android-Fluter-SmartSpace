#pragma once

#include <Arduino.h>

struct EnergyInputs {
  bool kamar = false;
  bool tengah = false;
  bool dapur = false;
  bool depan = false;
  bool art = false;
  bool relay = false;
  uint8_t tengahDuty = 0;
  uint8_t dapurDuty = 0;
  uint8_t depanDuty = 0;
  uint8_t artDuty = 0;
  float overrideWatts = -1.0F;
};

struct EnergyClock {
  char date[11] = "";
  uint8_t hour = 0;
  uint8_t minute = 0;
  uint8_t second = 0;
};

struct EnergySnapshot {
  char date[11] = "";
  uint8_t hour = 0;
  float kwh = 0.0F;
  float peakWatts = 0.0F;
  float watts = 0.0F;
  int64_t updatedAtMs = 0;
};

class EnergyAccumulator {
 public:
  static float estimateWatts(const EnergyInputs& inputs);
  static uint8_t countActiveDevices(const EnergyInputs& inputs);

  void update(
    int64_t timestampMs,
    const EnergyClock& clock,
    const EnergyInputs& inputs
  );

  float currentWatts() const { return currentWatts_; }
  float todayKwh() const { return todayKwh_; }
  float hourKwh() const { return hourKwh_; }
  float peakWatts() const { return peakWatts_; }
  uint8_t activeDeviceCount() const { return activeDeviceCount_; }
  const char* date() const { return date_; }
  uint8_t hour() const { return hour_; }
  int64_t updatedAtMs() const { return lastTimestampMs_; }
  EnergySnapshot dailySnapshot() const { return snapshot(todayKwh_); }
  EnergySnapshot hourlySnapshot() const { return snapshot(hourKwh_); }
  EnergySnapshot minuteSnapshot() const { return snapshot(todayKwh_); }

  bool takeClosedHour(EnergySnapshot& snapshot);
  bool takeClosedDay(EnergySnapshot& snapshot);
  void restore(
    const char* date,
    uint8_t hour,
    int64_t timestampMs,
    float currentWatts,
    float todayKwh,
    float hourKwh,
    float peakWatts,
    uint8_t activeDeviceCount
  );

 private:
  static constexpr int64_t kMaximumDeltaMs = 5LL * 60LL * 1000LL;

  bool initialized_ = false;
  bool baselineReady_ = false;
  char date_[11] = "";
  uint8_t hour_ = 0;
  int64_t lastTimestampMs_ = 0;
  float currentWatts_ = 0.0F;
  float todayKwh_ = 0.0F;
  float hourKwh_ = 0.0F;
  float peakWatts_ = 0.0F;
  uint8_t activeDeviceCount_ = 0;
  bool closedHourReady_ = false;
  bool closedDayReady_ = false;
  EnergySnapshot closedHour_{};
  EnergySnapshot closedDay_{};

  static void copyDate(char destination[11], const char* source);
  EnergySnapshot snapshot(float kwh) const;
  void addEnergy(int64_t durationMs);
};
