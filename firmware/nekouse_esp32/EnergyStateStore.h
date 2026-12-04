#pragma once

#include <FS.h>

#include "EnergyAccumulator.h"

enum : uint8_t {
  kEnergyPendingHourly = 1,
  kEnergyPendingDaily = 2,
  kEnergyPendingMinute = 3,
};

struct EnergyPendingRecord {
  uint8_t kind = 0;
  EnergySnapshot snapshot{};
};

struct EnergyPersistentState {
  static constexpr uint8_t kPendingCapacity = 96;
  char date[11] = "";
  uint8_t hour = 0;
  int64_t lastTimestampMs = 0;
  float currentWatts = 0.0F;
  float todayKwh = 0.0F;
  float hourKwh = 0.0F;
  float peakWatts = 0.0F;
  uint8_t activeDeviceCount = 0;
  uint8_t pendingCount = 0;
  EnergyPendingRecord pending[kPendingCapacity]{};
};

class EnergyStateStore {
 public:
  EnergyStateStore(fs::FS& fs, const char* path, const char* temporaryPath);

  bool load(EnergyPersistentState& state);
  bool save(const EnergyPersistentState& state);

 private:
  struct Header {
    uint32_t magic;
    uint16_t version;
    uint16_t payloadSize;
    uint32_t checksum;
  };

  static constexpr uint32_t kMagic = 0x454E5247;
  static constexpr uint16_t kVersion = 3;

  fs::FS& fs_;
  const char* path_;
  const char* temporaryPath_;

  static uint32_t checksum(const EnergyPersistentState& state);
  bool loadPath(const char* path, EnergyPersistentState& state);
};
