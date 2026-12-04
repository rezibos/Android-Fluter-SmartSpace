#include "EnergyStateStore.h"

EnergyStateStore::EnergyStateStore(
  fs::FS& fs,
  const char* path,
  const char* temporaryPath
) : fs_(fs), path_(path), temporaryPath_(temporaryPath) {}

bool EnergyStateStore::load(EnergyPersistentState& state) {
  if (loadPath(path_, state)) return true;
  return loadPath(temporaryPath_, state);
}

bool EnergyStateStore::loadPath(
  const char* path,
  EnergyPersistentState& state
) {
  File file = fs_.open(path, FILE_READ);
  if (!file) return false;
  Header header{};
  const bool headerRead = file.read(
    reinterpret_cast<uint8_t*>(&header),
    sizeof(header)
  ) == sizeof(header);
  EnergyPersistentState loaded{};
  const bool payloadRead = file.read(
    reinterpret_cast<uint8_t*>(&loaded),
    sizeof(loaded)
  ) == sizeof(loaded);
  file.close();
  if (
    !headerRead || !payloadRead ||
    header.magic != kMagic ||
    header.version != kVersion ||
    header.payloadSize != sizeof(EnergyPersistentState) ||
    header.checksum != checksum(loaded)
  ) {
    return false;
  }
  if (loaded.pendingCount > EnergyPersistentState::kPendingCapacity) {
    return false;
  }
  state = loaded;
  return true;
}

bool EnergyStateStore::save(const EnergyPersistentState& state) {
  if (fs_.exists(temporaryPath_)) fs_.remove(temporaryPath_);
  File file = fs_.open(temporaryPath_, FILE_WRITE);
  if (!file) return false;
  const Header header{
    kMagic,
    kVersion,
    static_cast<uint16_t>(sizeof(EnergyPersistentState)),
    checksum(state),
  };
  const bool headerWritten = file.write(
    reinterpret_cast<const uint8_t*>(&header),
    sizeof(header)
  ) == sizeof(header);
  const bool payloadWritten = file.write(
    reinterpret_cast<const uint8_t*>(&state),
    sizeof(state)
  ) == sizeof(state);
  file.flush();
  file.close();
  if (!headerWritten || !payloadWritten) {
    fs_.remove(temporaryPath_);
    return false;
  }
  if (fs_.exists(path_) && !fs_.remove(path_)) return false;
  return fs_.rename(temporaryPath_, path_);
}

uint32_t EnergyStateStore::checksum(const EnergyPersistentState& state) {
  const auto* bytes = reinterpret_cast<const uint8_t*>(&state);
  uint32_t hash = 2166136261UL;
  for (size_t index = 0; index < sizeof(state); index++) {
    hash ^= bytes[index];
    hash *= 16777619UL;
  }
  return hash;
}
