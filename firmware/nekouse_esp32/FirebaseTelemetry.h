#pragma once

#define ENABLE_USER_AUTH
#define ENABLE_DATABASE

#include <Arduino.h>
#include <FirebaseClient.h>
#include <WiFiClientSecure.h>

#include "OfflineTelemetryQueue.h"

struct ActuatorState {
  bool kamar;
  bool tengah;
  bool dapur;
  bool depan;
  bool art;
  bool relay;
};

class FirebaseTelemetry {
 public:
  explicit FirebaseTelemetry(OfflineTelemetryQueue& queue);

  void begin();
  void loop();
  bool ready();
  bool clockReady() const;
  int64_t nowMs() const;
  void publishLatest(
    const TelemetryRecord& record,
    const ActuatorState& state
  );
  void publishHistory(const TelemetryRecord& record);

 private:
  static FirebaseTelemetry* instance_;

  OfflineTelemetryQueue& queue_;
  WiFiClientSecure sslClient_;
  AsyncClientClass asyncClient_;
  UserAuth userAuth_;
  FirebaseApp app_;
  RealtimeDatabase database_;
  bool queueReady_ = false;
  bool latestInFlight_ = false;
  bool historyInFlight_ = false;
  bool replayInFlight_ = false;
  bool uidPrinted_ = false;
  TelemetryRecord pendingHistory_{};
  TelemetryRecord pendingReplay_{};

  static void resultCallback(AsyncResult& result);
  void handleResult(AsyncResult& result);
  void replayOne();
};
