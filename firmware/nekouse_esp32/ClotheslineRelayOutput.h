#pragma once

// Modul relay Jemuran active-low: HIGH saat mati, LOW saat aktif.
inline bool clotheslineRelayPinHigh(bool clotheslineOn) {
  return !clotheslineOn;
}
