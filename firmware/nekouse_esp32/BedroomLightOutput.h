#pragma once

#include <stdint.h>

// Status listrik Kamar terbalik (false = hidup, true = mati), sedangkan duty
// PWM mengikuti persentase cahaya secara langsung (0 = gelap, 255 = terang).
inline uint8_t bedroomPwmDuty(bool rawOffStatus, uint8_t brightnessDuty) {
  return rawOffStatus ? 0 : brightnessDuty;
}
