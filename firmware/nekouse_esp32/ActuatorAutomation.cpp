#include "ActuatorAutomation.h"

namespace {
constexpr uint32_t kBeepOnMs = 200;
constexpr uint32_t kBeepOffMs = 200;
}

void ActuatorAutomation::update(
  bool raining,
  bool gasDanger,
  uint32_t nowMs
) {
  if (raining && !wasRaining_) {
    clotheslineOn_ = true;
    rainBeepsRemaining_ = 3;
    rainToneOn_ = true;
    phaseStartedAt_ = nowMs;
  } else if (!raining && wasRaining_) {
    clotheslineOn_ = false;
  }
  wasRaining_ = raining;
  gasDanger_ = gasDanger;

  if (gasDanger_) {
    rainBeepsRemaining_ = 0;
    rainToneOn_ = false;
    return;
  }

  if (rainBeepsRemaining_ == 0) {
    rainToneOn_ = false;
    return;
  }

  const uint32_t duration = rainToneOn_ ? kBeepOnMs : kBeepOffMs;
  if (nowMs - phaseStartedAt_ < duration) return;

  phaseStartedAt_ = nowMs;
  if (rainToneOn_) {
    rainBeepsRemaining_--;
    rainToneOn_ = false;
  } else {
    rainToneOn_ = true;
  }
}

void ActuatorAutomation::setBuzzerEnabled(bool enabled) {
  buzzerEnabled_ = enabled;
}

void ActuatorAutomation::setClothesline(bool enabled) {
  clotheslineOn_ = enabled;
}

bool ActuatorAutomation::buzzerOn() const {
  return buzzerEnabled_ && (gasDanger_ || rainToneOn_);
}
