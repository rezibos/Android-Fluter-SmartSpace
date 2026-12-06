#include <cassert>

#include "../../firmware/nekouse_esp32/ClotheslineRelayOutput.h"

int main() {
  // Relay GPIO 23 active-low: Jemuran mati = HIGH, hidup = LOW.
  assert(clotheslineRelayPinHigh(false));
  assert(!clotheslineRelayPinHigh(true));
  return 0;
}
