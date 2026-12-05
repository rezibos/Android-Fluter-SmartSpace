#include <cassert>
#include <cstdint>

#include "../../firmware/nekouse_esp32/BedroomLightOutput.h"

int main() {
  // Sama seperti lampu lain: false = mati, true = hidup.
  assert(bedroomPwmDuty(false, 25) == 0);
  assert(bedroomPwmDuty(true, 25) == 25);
  assert(bedroomPwmDuty(true, 255) == 255);
  return 0;
}
