#include <cassert>

#include "../../firmware/nekouse_esp32/ActuatorAutomation.h"

int main() {
  ActuatorAutomation automation;
  automation.update(false, false, 0);
  automation.update(true, false, 1000);
  assert(automation.clotheslineOn());

  automation.update(false, false, 2000);
  assert(!automation.clotheslineOn());

  // Setelah transisi selesai, kontrol manual tetap dapat dipakai saat cerah.
  automation.setClothesline(true);
  automation.update(false, false, 3000);
  assert(automation.clotheslineOn());
  return 0;
}
