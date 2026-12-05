#pragma once

#include <stdint.h>

class ActuatorAutomation {
 public:
  void update(bool raining, bool gasDanger, uint32_t nowMs);
  void setBuzzerEnabled(bool enabled);
  void setClothesline(bool enabled);

  bool buzzerEnabled() const { return buzzerEnabled_; }
  bool clotheslineOn() const { return clotheslineOn_; }
  bool buzzerOn() const;

 private:
  bool wasRaining_ = false;
  bool gasDanger_ = false;
  bool buzzerEnabled_ = true;
  bool clotheslineOn_ = false;
  bool rainToneOn_ = false;
  uint8_t rainBeepsRemaining_ = 0;
  uint32_t phaseStartedAt_ = 0;
};
