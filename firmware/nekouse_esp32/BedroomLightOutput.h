#pragma once

#include <stdint.h>

// Sama seperti lampu lain: false = mati, true = hidup. Duty mengikuti
// persentase cahaya secara langsung (0 = gelap, 255 = terang).
inline uint8_t bedroomPwmDuty(bool isOn, uint8_t brightnessDuty) {
  return isOn ? brightnessDuty : 0;
}
