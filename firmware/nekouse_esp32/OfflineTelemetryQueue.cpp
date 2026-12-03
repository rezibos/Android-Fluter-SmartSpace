#include "OfflineTelemetryQueue.h"

namespace {

const char* jsonBool(bool value) {
  return value ? "true" : "false";
}

String sensorJson(const TelemetryRecord& value) {
  String json;
  json.reserve(128);
  json += "{\"suhu\":";
  json += String(value.suhu, 1);
  json += ",\"udara\":";
  json += String(value.udara, 1);
  json += ",\"tanah\":";
  json += String(value.tanah);
  json += ",\"hujan\":";
  json += String(value.hujan);
  json += ",\"gas\":";
  json += String(value.gas);
  json += ",\"timestamp\":";
  json += String(value.timestampMs);
  return json;
}

}  // namespace

String historyJson(const TelemetryRecord& value) {
  String json = sensorJson(value);
  json += "}";
  return json;
}

String latestJson(
  const TelemetryRecord& value,
  bool kamar,
  bool tengah,
  bool dapur,
  bool depan,
  bool art,
  bool relay
) {
  String json = sensorJson(value);
  json.reserve(224);
  json += ",\"kamar\":";
  json += jsonBool(kamar);
  json += ",\"tengah\":";
  json += jsonBool(tengah);
  json += ",\"dapur\":";
  json += jsonBool(dapur);
  json += ",\"depan\":";
  json += jsonBool(depan);
  json += ",\"art\":";
  json += jsonBool(art);
  json += ",\"relay\":";
  json += jsonBool(relay);
  json += "}";
  return json;
}

OfflineTelemetryQueue::OfflineTelemetryQueue(
  fs::FS& fs,
  const char* dataPath,
  const char* metaPath
) : fs_(fs), dataPath_(dataPath), metaPath_(metaPath) {}

bool OfflineTelemetryQueue::begin() {
  if (loadMetadata()) return true;
  metadata_ = {kMagic, 0, 0};
  return saveMetadata();
}

bool OfflineTelemetryQueue::clear() {
  if (fs_.exists(dataPath_) && !fs_.remove(dataPath_)) return false;
  if (fs_.exists(metaPath_) && !fs_.remove(metaPath_)) return false;
  metadata_ = {kMagic, 0, 0};
  return saveMetadata();
}

bool OfflineTelemetryQueue::enqueue(const TelemetryRecord& value) {
  const uint16_t index = (metadata_.head + metadata_.count) % kCapacity;
  if (!writeAt(index, value)) return false;

  if (metadata_.count == kCapacity) {
    metadata_.head = (metadata_.head + 1) % kCapacity;
  } else {
    metadata_.count++;
  }
  return saveMetadata();
}

bool OfflineTelemetryQueue::peek(TelemetryRecord& value) {
  if (metadata_.count == 0) return false;
  return readAt(metadata_.head, value);
}

bool OfflineTelemetryQueue::pop() {
  if (metadata_.count == 0) return false;
  metadata_.head = (metadata_.head + 1) % kCapacity;
  metadata_.count--;
  return saveMetadata();
}

uint16_t OfflineTelemetryQueue::size() const {
  return metadata_.count;
}

bool OfflineTelemetryQueue::loadMetadata() {
  File file = fs_.open(metaPath_, FILE_READ);
  if (!file) return false;
  const bool complete = file.read(
    reinterpret_cast<uint8_t*>(&metadata_),
    sizeof(metadata_)
  ) == sizeof(metadata_);
  file.close();
  return complete &&
         metadata_.magic == kMagic &&
         metadata_.head < kCapacity &&
         metadata_.count <= kCapacity;
}

bool OfflineTelemetryQueue::saveMetadata() {
  File file = fs_.open(metaPath_, FILE_WRITE);
  if (!file) return false;
  const bool complete = file.write(
    reinterpret_cast<const uint8_t*>(&metadata_),
    sizeof(metadata_)
  ) == sizeof(metadata_);
  file.close();
  return complete;
}

bool OfflineTelemetryQueue::writeAt(
  uint16_t index,
  const TelemetryRecord& value
) {
  File file = fs_.open(dataPath_, fs_.exists(dataPath_) ? "r+" : "w+");
  if (!file) return false;
  const size_t offset = static_cast<size_t>(index) * sizeof(TelemetryRecord);
  const bool complete = file.seek(offset, SeekSet) &&
                        file.write(
                          reinterpret_cast<const uint8_t*>(&value),
                          sizeof(value)
                        ) == sizeof(value);
  file.close();
  return complete;
}

bool OfflineTelemetryQueue::readAt(
  uint16_t index,
  TelemetryRecord& value
) {
  File file = fs_.open(dataPath_, FILE_READ);
  if (!file) return false;
  const size_t offset = static_cast<size_t>(index) * sizeof(TelemetryRecord);
  const bool complete = file.seek(offset, SeekSet) &&
                        file.read(
                          reinterpret_cast<uint8_t*>(&value),
                          sizeof(value)
                        ) == sizeof(value);
  file.close();
  return complete;
}
