#include "../ActuatorAutomation.h"
#include "../ActuatorAutomation.cpp"

ActuatorAutomation automation;
int failures = 0;

void expectState(const char* name, bool actual, bool expected) {
  Serial.print(actual == expected ? "PASS: " : "FAIL: ");
  Serial.println(name);
  if (actual != expected) failures++;
}

void setup() {
  Serial.begin(115200);
  automation.update(false, false, 0);
  automation.update(true, false, 1000);
  expectState("hujan menarik jemuran", automation.clotheslineOn(), true);
  expectState("bunyi hujan pertama", automation.buzzerOn(), true);
  automation.update(true, false, 1200);
  expectState("jeda setelah bunyi", automation.buzzerOn(), false);
  automation.update(false, false, 1250);
  expectState("cerah mematikan jemuran", automation.clotheslineOn(), false);
  automation.update(true, false, 1275);
  automation.setClothesline(false);
  automation.update(true, false, 1300);
  expectState("manual mati tetap dihormati", automation.clotheslineOn(), false);
  automation.update(true, true, 1400);
  expectState("gas membunyikan buzzer panjang", automation.buzzerOn(), true);
  automation.setBuzzerEnabled(false);
  expectState("mute langsung menghentikan buzzer", automation.buzzerOn(), false);
  Serial.println(failures == 0 ? "AUTOMATION TESTS PASSED" : "AUTOMATION TESTS FAILED");
}

void loop() {}
