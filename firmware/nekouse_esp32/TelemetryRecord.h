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

String latestJson(
  const TelemetryRecord& value,
  bool kamar,
  bool tengah,
  bool dapur,
  bool depan,
  bool art,
  bool relay
);
