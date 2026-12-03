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
  struct Metadata {
    uint32_t magic;
    uint16_t head;
    uint16_t count;
  };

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
