#pragma once

#define ENABLE_USER_AUTH
#define ENABLE_DATABASE

#include <Arduino.h>
#include <FirebaseClient.h>
#include <WiFiClientSecure.h>

#include "OfflineTelemetryQueue.h"
#include "EnergyAccumulator.h"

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
  void publishEnergyLatest(const EnergyAccumulator& energy);
  void publishEnergyDaily(
    const EnergySnapshot& snapshot,
    bool pending = false
  );
  void publishEnergyHourly(
    const EnergySnapshot& snapshot,
    bool pending = false
  );
  void publishEnergyMinute(
    const EnergySnapshot& snapshot,
    bool pending = false
  );
  bool energyLatestInFlight() const { return energyLatestInFlight_; }
  bool energyDailyInFlight() const { return energyDailyInFlight_; }
  bool energyHourlyInFlight() const { return energyHourlyInFlight_; }
  bool takePendingDaySuccess();
  bool takePendingHourSuccess();
  bool takePendingMinuteSuccess();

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
  bool energyLatestInFlight_ = false;
  bool energyDailyInFlight_ = false;
  bool energyHourlyInFlight_ = false;
  bool energyMinuteInFlight_ = false;
  bool pendingDayInFlight_ = false;
  bool pendingHourInFlight_ = false;
  bool pendingMinuteInFlight_ = false;
  bool pendingDaySucceeded_ = false;
  bool pendingHourSucceeded_ = false;
  bool pendingMinuteSucceeded_ = false;
  TelemetryRecord pendingHistory_{};
  TelemetryRecord pendingReplay_{};

  static void resultCallback(AsyncResult& result);
  void handleResult(AsyncResult& result);
  void replayOne();
};
