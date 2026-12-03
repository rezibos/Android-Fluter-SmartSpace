#define ENABLE_USER_AUTH
#define ENABLE_DATABASE

#include "FirebaseTelemetry.h"

#include <LittleFS.h>
#include <time.h>

#include "secrets.h"

namespace {

constexpr char kLatestPath[] = "/devices/hub-utama/latest";
constexpr char kHistoryPath[] = "/devices/hub-utama/history";
constexpr time_t kMinimumValidEpoch = 1700000000;

}  // namespace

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

  configTime(0, 0, "pool.ntp.org", "time.google.com");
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
