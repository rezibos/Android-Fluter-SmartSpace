#define ENABLE_USER_AUTH
#define ENABLE_DATABASE

#include "FirebaseTelemetry.h"

#include <LittleFS.h>
#include <time.h>

#include "secrets.h"

namespace {

constexpr char kLatestPath[] = "/devices/hub-utama/latest";
constexpr char kHistoryPath[] = "/devices/hub-utama/history";
constexpr char kEnergyLatestPath[] = "/devices/hub-utama/energy/latest";
constexpr time_t kMinimumValidEpoch = 1700000000;

}  // namespace

String energyLatestJson(const EnergyAccumulator& energy) {
  String json;
  json.reserve(192);
  json += "{\"watts\":";
  json += String(energy.currentWatts(), 2);
  json += ",\"todayKwh\":";
  json += String(energy.todayKwh(), 6);
  json += ",\"peakWatts\":";
  json += String(energy.peakWatts(), 2);
  json += ",\"activeDeviceCount\":";
  json += String(energy.activeDeviceCount());
  json += ",\"date\":\"";
  json += energy.date();
  json += "\",\"timestamp\":";
  json += String(energy.updatedAtMs());
  json += "}";
  return json;
}

String energySummaryJson(const EnergySnapshot& snapshot) {
  String json;
  json.reserve(112);
  json += "{\"kwh\":";
  json += String(snapshot.kwh, 6);
  json += ",\"peakWatts\":";
  json += String(snapshot.peakWatts, 2);
  json += ",\"updatedAt\":";
  json += String(snapshot.updatedAtMs);
  json += "}";
  return json;
}

String energyMinuteJson(const EnergySnapshot& snapshot) {
  String json;
  json.reserve(112);
  json += "{\"todayKwh\":";
  json += String(snapshot.kwh, 6);
  json += ",\"watts\":";
  json += String(snapshot.watts, 2);
  json += ",\"timestamp\":";
  json += String(snapshot.updatedAtMs);
  json += "}";
  return json;
}

FirebaseTelemetry* FirebaseTelemetry::instance_ = nullptr;

FirebaseTelemetry::FirebaseTelemetry(OfflineTelemetryQueue& queue)
    : queue_(queue),
      asyncClient_(sslClient_),
      userAuth_(
        FIREBASE_API_KEY,
        FIREBASE_DEVICE_EMAIL,
        FIREBASE_DEVICE_PASSWORD
      ) {}

void FirebaseTelemetry::begin() {
  instance_ = this;
  queueReady_ = queue_.begin();

  configTzTime("WIB-7", "pool.ntp.org", "time.google.com");
  sslClient_.setInsecure();
  sslClient_.setConnectionTimeout(1000);
  sslClient_.setHandshakeTimeout(5);

  initializeApp(
    asyncClient_,
    app_,
    getAuth(userAuth_),
    resultCallback,
    "auth"
  );
  app_.getApp<RealtimeDatabase>(database_);
  database_.url(FIREBASE_DATABASE_URL);

  Serial.print("Antrean telemetry: ");
  Serial.println(queueReady_ ? "siap" : "tidak tersedia");
}

void FirebaseTelemetry::loop() {
  app_.loop();
  if (ready() && !uidPrinted_) {
    uidPrinted_ = true;
    Serial.print("Firebase UID: ");
    Serial.println(app_.getUid());
  }
  if (ready() && !historyInFlight_ && !replayInFlight_) {
    replayOne();
  }
}

bool FirebaseTelemetry::ready() {
  return app_.ready();
}

bool FirebaseTelemetry::clockReady() const {
  return time(nullptr) >= kMinimumValidEpoch;
}

int64_t FirebaseTelemetry::nowMs() const {
  if (!clockReady()) return 0;
  return static_cast<int64_t>(time(nullptr)) * 1000LL;
}

void FirebaseTelemetry::publishLatest(
  const TelemetryRecord& record,
  const ActuatorState& state
) {
  if (!ready() || !clockReady() || latestInFlight_) return;
  latestInFlight_ = true;
  database_.set<object_t>(
    asyncClient_,
    kLatestPath,
    object_t(
      latestJson(
        record,
        state.kamar,
        state.tengah,
        state.dapur,
        state.depan,
        state.art,
        state.relay
      )
    ),
    resultCallback,
    "latest"
  );
}

void FirebaseTelemetry::publishHistory(const TelemetryRecord& record) {
  if (!clockReady()) {
    Serial.println("Telemetry ditunda: waktu NTP belum siap.");
    return;
  }
  if (!ready() || historyInFlight_) {
    if (queueReady_ && !queue_.enqueue(record)) {
      Serial.println("Gagal memasukkan telemetry ke antrean.");
    }
    return;
  }

  pendingHistory_ = record;
  historyInFlight_ = true;
  database_.push<object_t>(
    asyncClient_,
    kHistoryPath,
    object_t(historyJson(record)),
    resultCallback,
    "history"
  );
}

void FirebaseTelemetry::publishEnergyLatest(
  const EnergyAccumulator& energy
) {
  if (!ready() || energyLatestInFlight_ || energy.updatedAtMs() <= 0) return;
  energyLatestInFlight_ = true;
  database_.set<object_t>(
    asyncClient_,
    kEnergyLatestPath,
    object_t(energyLatestJson(energy)),
    resultCallback,
    "energyLatest"
  );
}

void FirebaseTelemetry::publishEnergyDaily(
  const EnergySnapshot& snapshot,
  bool pending
) {
  if (!ready() || energyDailyInFlight_ || snapshot.date[0] == '\0') return;
  energyDailyInFlight_ = true;
  pendingDayInFlight_ = pending;
  String path = "/devices/hub-utama/energy/daily/";
  path += snapshot.date;
  database_.set<object_t>(
    asyncClient_,
    path,
    object_t(energySummaryJson(snapshot)),
    resultCallback,
    pending ? "energyPendingDay" : "energyDaily"
  );
}

void FirebaseTelemetry::publishEnergyHourly(
  const EnergySnapshot& snapshot,
  bool pending
) {
  if (!ready() || energyHourlyInFlight_ || snapshot.date[0] == '\0') return;
  energyHourlyInFlight_ = true;
  pendingHourInFlight_ = pending;
  char hour[3];
  snprintf(hour, sizeof(hour), "%02u", snapshot.hour);
  String path = "/devices/hub-utama/energy/hourly/";
  path += snapshot.date;
  path += "/";
  path += hour;
  database_.set<object_t>(
    asyncClient_,
    path,
    object_t(energySummaryJson(snapshot)),
    resultCallback,
    pending ? "energyPendingHour" : "energyHourly"
  );
}

void FirebaseTelemetry::publishEnergyMinute(
  const EnergySnapshot& snapshot,
  bool pending
) {
  if (!ready() || energyMinuteInFlight_ || snapshot.updatedAtMs <= 0) return;
  const time_t seconds = static_cast<time_t>(snapshot.updatedAtMs / 1000LL);
  struct tm localTime{};
  if (localtime_r(&seconds, &localTime) == nullptr) return;
  char minute[5];
  snprintf(minute, sizeof(minute), "%02d%02d", localTime.tm_hour, localTime.tm_min);
  String path = "/devices/hub-utama/energy/minute/";
  path += snapshot.date;
  path += "/";
  path += minute;
  energyMinuteInFlight_ = true;
  pendingMinuteInFlight_ = pending;
  database_.set<object_t>(
    asyncClient_,
    path,
    object_t(energyMinuteJson(snapshot)),
    resultCallback,
    pending ? "energyPendingMinute" : "energyMinute"
  );
}

bool FirebaseTelemetry::takePendingDaySuccess() {
  if (!pendingDaySucceeded_) return false;
  pendingDaySucceeded_ = false;
  return true;
}

bool FirebaseTelemetry::takePendingHourSuccess() {
  if (!pendingHourSucceeded_) return false;
  pendingHourSucceeded_ = false;
  return true;
}

bool FirebaseTelemetry::takePendingMinuteSuccess() {
  if (!pendingMinuteSucceeded_) return false;
  pendingMinuteSucceeded_ = false;
  return true;
}

void FirebaseTelemetry::resultCallback(AsyncResult& result) {
  if (instance_ != nullptr) instance_->handleResult(result);
}

void FirebaseTelemetry::handleResult(AsyncResult& result) {
  if (!result.isResult()) return;

  const String task = result.uid();
  const bool failed = result.isError();

  if (failed) {
    Serial.print("Firebase gagal [");
    Serial.print(task);
    Serial.print("] kode ");
    Serial.print(result.error().code());
    Serial.print(": ");
    Serial.println(result.error().message());
  }

  if (task == "latest" && (failed || result.available())) {
    latestInFlight_ = false;
    return;
  }

  if (task == "history" && (failed || result.available())) {
    historyInFlight_ = false;
    if (failed && queueReady_ && !queue_.enqueue(pendingHistory_)) {
      Serial.println("Gagal menyimpan history yang ditolak ke antrean.");
    }
    return;
  }

  if (task == "replay" && (failed || result.available())) {
    replayInFlight_ = false;
    if (!failed && queueReady_ && !queue_.pop()) {
      Serial.println("Replay terkirim tetapi antrean gagal diperbarui.");
    }
  }

  if (task == "energyLatest" && (failed || result.available())) {
    energyLatestInFlight_ = false;
    return;
  }
  if (
    (task == "energyDaily" || task == "energyPendingDay") &&
    (failed || result.available())
  ) {
    energyDailyInFlight_ = false;
    if (!failed && pendingDayInFlight_) pendingDaySucceeded_ = true;
    pendingDayInFlight_ = false;
    return;
  }
  if (
    (task == "energyHourly" || task == "energyPendingHour") &&
    (failed || result.available())
  ) {
    energyHourlyInFlight_ = false;
    if (!failed && pendingHourInFlight_) pendingHourSucceeded_ = true;
    pendingHourInFlight_ = false;
    return;
  }
  if (
    (task == "energyMinute" || task == "energyPendingMinute") &&
    (failed || result.available())
  ) {
    energyMinuteInFlight_ = false;
    if (!failed && pendingMinuteInFlight_) pendingMinuteSucceeded_ = true;
    pendingMinuteInFlight_ = false;
  }
}

void FirebaseTelemetry::replayOne() {
  if (!queueReady_ || queue_.size() == 0) return;
  if (!queue_.peek(pendingReplay_)) {
    Serial.println("Antrean tidak dapat dibaca.");
    return;
  }

  replayInFlight_ = true;
  database_.push<object_t>(
    asyncClient_,
    kHistoryPath,
    object_t(historyJson(pendingReplay_)),
    resultCallback,
    "replay"
  );
}
