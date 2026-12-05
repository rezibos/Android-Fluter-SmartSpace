#include <cassert>
#include <cstdint>

#include "../../firmware/nekouse_esp32/BedroomLightOutput.h"

int main() {
  // Kamar memakai status listrik terbalik: false = hidup, true = mati.
  assert(bedroomPwmDuty(false, 25) == 25);
  assert(bedroomPwmDuty(false, 255) == 255);
  assert(bedroomPwmDuty(true, 255) == 0);
  return 0;
}
