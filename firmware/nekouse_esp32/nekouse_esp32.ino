#include <WiFi.h>
#include <WebServer.h>
#include <DHT.h>
#include <Wire.h>
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>
#include <LittleFS.h>
#include <time.h>

#include "EnergyAccumulator.h"
#include "EnergyStateStore.h"
#include "FirebaseTelemetry.h"
#include "ActuatorAutomation.h"
#include "BedroomLightOutput.h"
#include "ClotheslineRelayOutput.h"
#include "secrets.h"

// ==========================================
// 1. PENGATURAN WIFI (Sesuai WiFi Laptop)
// ==========================================
WebServer server(80);

// ==========================================
// 2. PIN HARDWARE
// ==========================================
#define DHTPIN 14
#define DHTTYPE DHT11

DHT dht(DHTPIN, DHTTYPE);

#define SCREEN_WIDTH 128
#define SCREEN_HEIGHT 64
#define OLED_SDA 21
#define OLED_SCL 22

Adafruit_SSD1306 oled(
  SCREEN_WIDTH,
  SCREEN_HEIGHT,
  &Wire,
  -1
);

// Lampu Kamar sama seperti lampu lain: status 1 = hidup, status 0 = mati.
const int PIN_KAMAR  = 2;

// Lampu lainnya menggunakan PWM
const int PIN_LAMPU3 = 0;   // Ruang Tengah
const int PIN_LAMPU4 = 4;   // Ruang Dapur
const int PIN_LAMPU5 = 16;  // Lampu Depan
const int PIN_ART    = 15;  // Ruang Art

const int PIN_SOIL = 34;
const int PIN_RAIN = 35;
const int PIN_GAS  = 32;

const int PIN_RELAY_POMPA = 13;
const int PIN_RELAY_JEMURAN = 23;

const uint8_t PIN_BUZZER = 17;
const int AMBANG_HUJAN = 2500;
int ambangGas = 1000;
const unsigned long GAS_WARMUP_MS = 30000;

// ==========================================
// 3. STATUS PERANGKAT
// ==========================================
bool stateKamar  = false;
bool stateLampu3 = false;
bool stateLampu4 = false;
bool stateLampu5 = false;
bool stateArt    = false;
bool statePompa  = false;
bool stateTv     = true;
bool appliedTv   = true;
ActuatorAutomation automation;

int brightKamar  = 200;
int brightLampu3 = 200;
int brightLampu4 = 200;
int brightLampu5 = 200;
int brightArt    = 200;

// ==========================================
// 4. DATA SENSOR
// ==========================================
float tempC = 0.0;
float humi  = 0.0;

int valTanah = 0;
int valHujan = 0;
int valGas   = 0;
bool hasSensorReading = false;

unsigned long prevSensorMillis = 0;
const unsigned long SENSOR_INTERVAL = 1500;
const unsigned long LATEST_INTERVAL = 5000;
const unsigned long HISTORY_INTERVAL = 60000;

unsigned long prevLatestMillis = 0;
unsigned long prevHistoryMillis = 0;

OfflineTelemetryQueue telemetryQueue(
  LittleFS,
  "/telemetry.bin",
  "/telemetry.meta"
);
FirebaseTelemetry firebaseTelemetry(telemetryQueue);
EnergyAccumulator energyAccumulator;
EnergyStateStore energyStateStore(
  LittleFS,
  "/energy-state.bin",
  "/energy-state.tmp"
);
EnergyPersistentState energyState{};
unsigned long prevEnergyPublishMillis = 0;
unsigned long prevEnergyCheckpointMillis = 0;
const unsigned long ENERGY_PUBLISH_INTERVAL = 60000;
const unsigned long ENERGY_CHECKPOINT_INTERVAL = 300000;

EnergyInputs currentEnergyInputs() {
  EnergyInputs inputs{};
  inputs.kamar = stateKamar;
  inputs.tengah = stateLampu3;
  inputs.dapur = stateLampu4;
  inputs.depan = stateLampu5;
  inputs.art = stateArt;
  inputs.relay = statePompa;
  inputs.tengahDuty = static_cast<uint8_t>(brightLampu3);
  inputs.dapurDuty = static_cast<uint8_t>(brightLampu4);
  inputs.depanDuty = static_cast<uint8_t>(brightLampu5);
  inputs.artDuty = static_cast<uint8_t>(brightArt);
  return inputs;
}

bool currentEnergyClock(int64_t timestampMs, EnergyClock& clock) {
  const time_t seconds = static_cast<time_t>(timestampMs / 1000LL);
  struct tm localTime{};
  if (localtime_r(&seconds, &localTime) == nullptr) return false;
  snprintf(
    clock.date,
    sizeof(clock.date),
    "%04d-%02d-%02d",
    localTime.tm_year + 1900,
    localTime.tm_mon + 1,
    localTime.tm_mday
  );
  clock.hour = static_cast<uint8_t>(localTime.tm_hour);
  clock.minute = static_cast<uint8_t>(localTime.tm_min);
  clock.second = static_cast<uint8_t>(localTime.tm_sec);
  return true;
}

void captureEnergyState() {
  strncpy(energyState.date, energyAccumulator.date(), 10);
  energyState.date[10] = '\0';
  energyState.hour = energyAccumulator.hour();
  energyState.lastTimestampMs = energyAccumulator.updatedAtMs();
  energyState.currentWatts = energyAccumulator.currentWatts();
  energyState.todayKwh = energyAccumulator.todayKwh();
  energyState.hourKwh = energyAccumulator.hourKwh();
  energyState.peakWatts = energyAccumulator.peakWatts();
  energyState.activeDeviceCount = energyAccumulator.activeDeviceCount();
}

void saveEnergyState() {
  captureEnergyState();
  if (!energyStateStore.save(energyState)) {
    Serial.println("State energi gagal disimpan.");
  }
}

void enqueueEnergyPending(uint8_t kind, const EnergySnapshot& snapshot) {
  if (energyState.pendingCount == EnergyPersistentState::kPendingCapacity) {
    uint8_t removeIndex = energyState.pendingCount;
    for (uint8_t index = 0; index < energyState.pendingCount; index++) {
      if (energyState.pending[index].kind == kEnergyPendingMinute) {
        removeIndex = index;
        break;
      }
    }
    if (removeIndex == energyState.pendingCount) {
      if (kind == kEnergyPendingMinute) {
        Serial.println("Antrean energi penuh, sampel menit baru dilepas.");
        return;
      }
      removeIndex = 0;
    }
    for (
      uint8_t index = removeIndex + 1;
      index < energyState.pendingCount;
      index++
    ) {
      energyState.pending[index - 1] = energyState.pending[index];
    }
    energyState.pendingCount--;
    Serial.println("Antrean energi penuh, sampel menit lama dilepas.");
  }
  EnergyPendingRecord& record = energyState.pending[energyState.pendingCount++];
  record.kind = kind;
  record.snapshot = snapshot;
}

void popEnergyPending() {
  if (energyState.pendingCount == 0) return;
  for (uint8_t index = 1; index < energyState.pendingCount; index++) {
    energyState.pending[index - 1] = energyState.pending[index];
  }
  energyState.pendingCount--;
}

// ==========================================
// 5. PENGATURAN WIFI RECONNECT
// ==========================================
unsigned long prevWifiRetryMillis = 0;
const unsigned long WIFI_RETRY_INTERVAL = 5000;

bool previousWifiConnected = false;

// ==========================================
// 6. TIMER OLED
// ==========================================
const unsigned long IP_DISPLAY_MS =
  5UL * 60UL * 1000UL;

unsigned long ipStartMillis = 0;

// ==========================================
// 7. UPDATE HARDWARE
// ==========================================
void updateHardware() {
  // Status dan duty PWM Kamar sama seperti lampu lainnya.
  ledcWrite(
    PIN_KAMAR,
    bedroomPwmDuty(stateKamar, brightKamar)
  );

  // Lampu lain active-high menggunakan PWM
  ledcWrite(
    PIN_LAMPU3,
    stateLampu3 ? brightLampu3 : 0
  );

  ledcWrite(
    PIN_LAMPU4,
    stateLampu4 ? brightLampu4 : 0
  );

  ledcWrite(
    PIN_LAMPU5,
    stateLampu5 ? brightLampu5 : 0
  );

  ledcWrite(
    PIN_ART,
    stateArt ? brightArt : 0
  );

  // Relay pompa active-low.
  digitalWrite(
    PIN_RELAY_POMPA,
    statePompa ? LOW : HIGH
  );

  digitalWrite(
    PIN_RELAY_JEMURAN,
    clotheslineRelayPinHigh(automation.clotheslineOn()) ? HIGH : LOW
  );
  digitalWrite(
    PIN_BUZZER,
    automation.buzzerOn() ? HIGH : LOW
  );
  if (stateTv != appliedTv) {
    oled.ssd1306_command(
      stateTv ? SSD1306_DISPLAYON : SSD1306_DISPLAYOFF
    );
    appliedTv = stateTv;
  }
}

// ==========================================
// 7b. MATIKAN SEMUA LAMPU
// ==========================================
void semuaLampuMati() {
  stateKamar  = false;
  stateLampu3 = false;
  stateLampu4 = false;
  stateLampu5 = false;
  stateArt    = false;

  updateHardware();
}

// ==========================================
// 8. CORS
// ==========================================
void sendCORS() {
  server.sendHeader(
    "Access-Control-Allow-Origin",
    "*"
  );

  server.sendHeader(
    "Access-Control-Allow-Methods",
    "GET,POST,OPTIONS"
  );

  server.sendHeader(
    "Access-Control-Allow-Headers",
    "*"
  );
}

// ==========================================
// 9. GET DATA SENSOR
// ==========================================
void handleGetSensor() {
  sendCORS();

  String json = "{";

  json += "\"suhu\":";
  json += String(tempC, 1);
  json += ",";

  json += "\"udara\":";
  json += String(humi, 1);
  json += ",";

  json += "\"tanah\":";
  json += String(valTanah);
  json += ",";

  json += "\"hujan\":";
  json += String(valHujan);
  json += ",";

  json += "\"gas\":";
  json += String(valGas);
  json += ",";

  json += "\"kamar\":";
  json += String(stateKamar ? 1 : 0);
  json += ",";

  json += "\"tengah\":";
  json += String(stateLampu3 ? 1 : 0);
  json += ",";

  json += "\"dapur\":";
  json += String(stateLampu4 ? 1 : 0);
  json += ",";

  json += "\"depan\":";
  json += String(stateLampu5 ? 1 : 0);
  json += ",";

  json += "\"art\":";
  json += String(stateArt ? 1 : 0);
  json += ",";

  json += "\"brightKamar\":";
  json += String(map(brightKamar, 0, 255, 0, 100));
  json += ",";

  json += "\"brightTengah\":";
  json += String(map(brightLampu3, 0, 255, 0, 100));
  json += ",";

  json += "\"brightDapur\":";
  json += String(map(brightLampu4, 0, 255, 0, 100));
  json += ",";

  json += "\"brightDepan\":";
  json += String(map(brightLampu5, 0, 255, 0, 100));
  json += ",";

  json += "\"brightArt\":";
  json += String(map(brightArt, 0, 255, 0, 100));
  json += ",";

  json += "\"relay\":";
  json += String(statePompa ? 1 : 0);
  json += ",";

  json += "\"pompa\":";
  json += String(statePompa ? 1 : 0);
  json += ",";

  json += "\"dinamo\":";
  json += String(automation.clotheslineOn() ? 1 : 0);
  json += ",";

  json += "\"jemuran\":";
  json += String(automation.clotheslineOn() ? 1 : 0);
  json += ",";

  json += "\"tv\":";
  json += String(stateTv ? 1 : 0);
  json += ",";

  json += "\"buzzerEnabled\":";
  json += String(automation.buzzerEnabled() ? 1 : 0);
  json += ",";

  json += "\"gasThreshold\":";
  json += String(ambangGas);

  json += "}";

  server.send(
    200,
    "application/json",
    json
  );
}

// ==========================================
// 10. KONTROL LAMPU
// ==========================================
void handleControlLampu() {
  sendCORS();

  if (!server.hasArg("ruang") ||
      !server.hasArg("status")) {
    server.send(
      400,
      "text/plain",
      "Parameter ruang atau status tidak ditemukan"
    );

    return;
  }

  String ruang = server.arg("ruang");
  bool status = server.arg("status") == "1";

  int brightPercent = 80;

  if (server.hasArg("bright")) {
    brightPercent =
      server.arg("bright").toInt();
  }

  brightPercent = constrain(
    brightPercent,
    10,
    100
  );

  int duty = map(
    brightPercent,
    0,
    100,
    0,
    255
  );

  bool ruangValid = true;

  if (ruang == "kamar") {
    stateKamar = status;
    brightKamar = duty;

    Serial.print("Perintah KAMAR: ");
    Serial.println(
      stateKamar ? "NYALA" : "MATI"
    );
  }

  else if (ruang == "tengah") {
    stateLampu3 = status;
    brightLampu3 = duty;

    Serial.print("Perintah TENGAH: ");
    Serial.println(
      stateLampu3 ? "NYALA" : "MATI"
    );
  }

  else if (ruang == "dapur") {
    stateLampu4 = status;
    brightLampu4 = duty;

    Serial.print("Perintah DAPUR: ");
    Serial.println(
      stateLampu4 ? "NYALA" : "MATI"
    );
  }

  else if (ruang == "depan") {
    stateLampu5 = status;
    brightLampu5 = duty;

    Serial.print("Perintah DEPAN: ");
    Serial.println(
      stateLampu5 ? "NYALA" : "MATI"
    );
  }

  else if (ruang == "art") {
    stateArt = status;
    brightArt = duty;

    Serial.print("Perintah ART: ");
    Serial.println(
      stateArt ? "NYALA" : "MATI"
    );
  }

  else if (ruang == "semua") {
    stateKamar  = status;
    stateLampu3 = status;
    stateLampu4 = status;
    stateLampu5 = status;
    stateArt    = status;

    brightKamar  = duty;
    brightLampu3 = duty;
    brightLampu4 = duty;
    brightLampu5 = duty;
    brightArt    = duty;

    Serial.print("Perintah SEMUA: ");
    Serial.println(
      status ? "NYALA" : "MATI"
    );
  }

  else {
    ruangValid = false;
  }

  if (!ruangValid) {
    server.send(
      400,
      "text/plain",
      "Nama ruangan tidak valid"
    );

    return;
  }

  updateHardware();

  Serial.print("GPIO Kamar: ");
  Serial.println(
    digitalRead(PIN_KAMAR)
  );

  server.send(
    200,
    "text/plain",
    "OK"
  );
}

// ==========================================
// 11. KONTROL RELAY
// ==========================================
void handleControlRelay() {
  sendCORS();

  if (!server.hasArg("status")) {
    server.send(
      400,
      "text/plain",
      "Parameter status tidak ditemukan"
    );

    return;
  }

  statePompa =
    server.arg("status") == "1";

  updateHardware();

  Serial.print("Perintah RELAY: ");
  Serial.println(
    statePompa ? "NYALA" : "MATI"
  );

  server.send(
    200,
    "text/plain",
    "OK"
  );
}

void handleControlDevice() {
  sendCORS();
  if (!server.hasArg("name") || !server.hasArg("status")) {
    server.send(400, "text/plain", "Parameter name atau status tidak ditemukan");
    return;
  }

  String name = server.arg("name");
  String statusArg = server.arg("status");
  if (statusArg != "0" && statusArg != "1") {
    server.send(400, "text/plain", "Status harus 0 atau 1");
    return;
  }
  bool status = statusArg == "1";

  if (name == "pompa") {
    statePompa = status;
  } else if (name == "dinamo" || name == "jemuran") {
    automation.setClothesline(status);
  } else if (name == "tv") {
    stateTv = status;
  } else if (name == "buzzer") {
    automation.setBuzzerEnabled(status);
  } else {
    server.send(400, "text/plain", "Nama perangkat tidak valid");
    return;
  }

  updateHardware();
  server.send(200, "text/plain", "OK");
}

void handleConfig() {
  sendCORS();
  if (!server.hasArg("gasThreshold")) {
    server.send(400, "text/plain", "Parameter gasThreshold tidak ditemukan");
    return;
  }

  String thresholdArg = server.arg("gasThreshold");
  if (thresholdArg.length() == 0) {
    server.send(400, "text/plain", "Ambang gas tidak boleh kosong");
    return;
  }
  for (size_t index = 0; index < thresholdArg.length(); index++) {
    if (!isDigit(thresholdArg[index])) {
      server.send(400, "text/plain", "Ambang gas tidak valid");
      return;
    }
  }
  int nextThreshold = thresholdArg.toInt();
  if (nextThreshold < 0 || nextThreshold > 4095) {
    server.send(400, "text/plain", "Ambang gas harus 0 sampai 4095");
    return;
  }

  ambangGas = nextThreshold;
  Serial.print("Ambang gas diperbarui: ");
  Serial.println(ambangGas);
  server.send(200, "text/plain", "OK");
}

// ==========================================
// 12. TANGANI OPTIONS/CORS
// ==========================================
void handleOptions() {
  sendCORS();

  server.send(
    204,
    "text/plain",
    ""
  );
}

// ==========================================
// 13. UPDATE OLED
// ==========================================
void updateOLED() {
  oled.clearDisplay();
  oled.setTextColor(WHITE);

  bool wifiConnected =
    WiFi.status() == WL_CONNECTED;

  unsigned long elapsed =
    millis() - ipStartMillis;

  // Tampilkan IP selama 5 menit
  if (wifiConnected &&
      elapsed < IP_DISPLAY_MS) {
    unsigned long remaining =
      (IP_DISPLAY_MS - elapsed) / 1000;

    oled.setTextSize(1);

    oled.setCursor(0, 0);
    oled.println("Buka di browser:");

    oled.setCursor(0, 18);
    oled.print("http://");
    oled.println(WiFi.localIP());

    oled.setCursor(0, 42);
    oled.print("Sensor dlm ");

    oled.print(remaining / 60);
    oled.print(":");

    if ((remaining % 60) < 10) {
      oled.print("0");
    }

    oled.print(remaining % 60);

    oled.display();
    return;
  }

  // Tampilan sensor
  oled.setTextSize(1);
  oled.setCursor(0, 0);

  if (wifiConnected) {
    oled.print("IP: ");
    oled.println(WiFi.localIP());
  } else {
    oled.println("WiFi: Disconnected");
  }

  oled.drawLine(
    0,
    10,
    128,
    10,
    WHITE
  );

  oled.setCursor(0, 14);

  oled.print("Suhu: ");
  oled.print(tempC, 1);
  oled.println(" C");

  oled.print("Udara: ");
  oled.print(humi, 0);
  oled.println(" %");

  oled.print("Tanah: ");
  oled.println(valTanah);

  oled.print("Hujan: ");
  oled.println(
    valHujan < 2500
      ? "HUJAN"
      : "CERAH"
  );

  oled.print("Gas: ");
  oled.print(valGas);

  oled.println(
    valGas > ambangGas
      ? " BAHAYA"
      : " AMAN"
  );

  oled.display();
}

// ==========================================
// 14. SERIAL STATUS
// ==========================================
void printSerialStatus() {
  if (WiFi.status() == WL_CONNECTED) {
    Serial.print("IP: http://");
    Serial.print(WiFi.localIP());
  } else {
    Serial.print("WiFi: Disconnected");
  }

  Serial.print(" | Kamar: ");
  Serial.print(
    stateKamar ? "NYALA" : "MATI"
  );

  Serial.print(" | Tengah: ");
  Serial.print(
    stateLampu3 ? "NYALA" : "MATI"
  );

  Serial.print(" | Dapur: ");
  Serial.print(
    stateLampu4 ? "NYALA" : "MATI"
  );

  Serial.print(" | Depan: ");
  Serial.print(
    stateLampu5 ? "NYALA" : "MATI"
  );

  Serial.print(" | Art: ");
  Serial.print(
    stateArt ? "NYALA" : "MATI"
  );

  Serial.print(" | Suhu: ");
  Serial.print(tempC, 1);

  Serial.print(" C | Udara: ");
  Serial.print(humi, 0);

  Serial.print(" % | Gas: ");
  Serial.println(valGas);
}

// ==========================================
// 15. KONEKSI WIFI
// ==========================================
const char* wifiStatusText(wl_status_t status) {
  switch (status) {
    case WL_NO_SSID_AVAIL:
      return "SSID tidak ditemukan";
    case WL_CONNECT_FAILED:
      return "Koneksi gagal (periksa password/keamanan WiFi)";
    case WL_CONNECTION_LOST:
      return "Koneksi terputus";
    case WL_DISCONNECTED:
      return "Belum terhubung";
    case WL_CONNECTED:
      return "Terhubung";
    default:
      return "Status tidak diketahui";
  }
}

void connectWiFi() {
  Serial.print("Menghubungkan ke WiFi: ");
  Serial.println(WIFI_SSID);

  WiFi.mode(WIFI_STA);
  WiFi.setSleep(false);

  Serial.println("Memindai jaringan WiFi...");
  const int jumlahWifi = WiFi.scanNetworks();
  bool ssidDitemukan = false;

  if (jumlahWifi < 0) {
    Serial.println("Pemindaian WiFi gagal.");
  } else {
    for (int index = 0; index < jumlahWifi; index++) {
      if (WiFi.SSID(index) == WIFI_SSID) {
        ssidDitemukan = true;
        Serial.print("SSID ditemukan | Sinyal: ");
        Serial.print(WiFi.RSSI(index));
        Serial.print(" dBm | Channel: ");
        Serial.println(WiFi.channel(index));
        break;
      }
    }

    if (!ssidDitemukan) {
      Serial.println(
        "SSID tidak ditemukan. Pastikan hotspot aktif dan memakai 2.4 GHz."
      );
    }
  }
  WiFi.scanDelete();

  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);

  int retry = 0;

  while (
    WiFi.status() != WL_CONNECTED &&
    retry < 30
  ) {
    delay(500);
    Serial.print(".");
    retry++;
  }

  if (WiFi.status() == WL_CONNECTED) {
    Serial.println();
    Serial.println("WiFi terhubung!");

    Serial.print("IP ESP32: http://");
    Serial.println(WiFi.localIP());

    ipStartMillis = millis();
    previousWifiConnected = true;
  } else {
    Serial.println();
    Serial.println("Gagal tersambung ke WiFi.");
    Serial.print("Kode status: ");
    Serial.print(static_cast<int>(WiFi.status()));
    Serial.print(" | ");
    Serial.println(wifiStatusText(WiFi.status()));

    previousWifiConnected = false;
  }
}

// ==========================================
// 16. SETUP
// ==========================================
void setup() {
  /*
   * PALING AWAL: pastikan semua output
   * langsung dalam kondisi MATI sebelum
   * Serial, OLED, dan WiFi diinisialisasi.
   */

  // Lampu Kamar sama seperti lampu lain: LOW = mati saat boot.
  pinMode(PIN_KAMAR, OUTPUT);
  digitalWrite(PIN_KAMAR, LOW);

  // Relay pompa active-low: HIGH = mati.
  pinMode(PIN_RELAY_POMPA, OUTPUT);
  digitalWrite(PIN_RELAY_POMPA, HIGH);

  // Relay Jemuran active-low: HIGH memastikan relay mati saat boot.
  pinMode(PIN_RELAY_JEMURAN, OUTPUT);
  digitalWrite(PIN_RELAY_JEMURAN, HIGH);
  pinMode(PIN_BUZZER, OUTPUT);
  digitalWrite(PIN_BUZZER, LOW);

  Serial.begin(115200);

  Wire.begin(
    OLED_SDA,
    OLED_SCL
  );

  dht.begin();

  if (
    oled.begin(
      SSD1306_SWITCHCAPVCC,
      0x3C
    )
  ) {
    oled.clearDisplay();
    oled.setTextColor(WHITE);
    oled.setTextSize(1);
    oled.setCursor(0, 20);

    oled.println("SMART SPACE ESP32");
    oled.println("Menghubungkan WiFi...");

    oled.display();
  }

  // Lampu Kamar memakai PWM active-high seperti lampu lainnya.
  ledcAttach(
    PIN_KAMAR,
    5000,
    8
  );

  // Lampu lainnya memakai PWM active-high.
  ledcAttach(
    PIN_LAMPU3,
    5000,
    8
  );

  ledcAttach(
    PIN_LAMPU4,
    5000,
    8
  );

  ledcAttach(
    PIN_LAMPU5,
    5000,
    8
  );

  ledcAttach(
    PIN_ART,
    5000,
    8
  );

  // Semua lampu dipastikan mati di awal
  semuaLampuMati();

  connectWiFi();

  if (!LittleFS.begin(true)) {
    Serial.println("LittleFS gagal, antrean offline tidak tersedia.");
  } else if (energyStateStore.load(energyState)) {
    energyAccumulator.restore(
      energyState.date,
      energyState.hour,
      energyState.lastTimestampMs,
      energyState.currentWatts,
      energyState.todayKwh,
      energyState.hourKwh,
      energyState.peakWatts,
      energyState.activeDeviceCount
    );
    Serial.println("State energi dipulihkan.");
  }
  firebaseTelemetry.begin();

  server.on(
    "/sensor",
    HTTP_GET,
    handleGetSensor
  );

  server.on(
    "/lampu",
    HTTP_GET,
    handleControlLampu
  );

  server.on(
    "/relay",
    HTTP_GET,
    handleControlRelay
  );

  server.on(
    "/device",
    HTTP_GET,
    handleControlDevice
  );

  server.on(
    "/config",
    HTTP_GET,
    handleConfig
  );

  server.on(
    "/sensor",
    HTTP_OPTIONS,
    handleOptions
  );

  server.on(
    "/lampu",
    HTTP_OPTIONS,
    handleOptions
  );

  server.on(
    "/relay",
    HTTP_OPTIONS,
    handleOptions
  );

  server.on(
    "/device",
    HTTP_OPTIONS,
    handleOptions
  );

  server.on(
    "/config",
    HTTP_OPTIONS,
    handleOptions
  );

  server.enableCORS(true);
  server.begin();

  Serial.println("Web server dimulai. Semua lampu MATI.");
}

// ==========================================
// 17. LOOP
// ==========================================
void loop() {
  bool wifiConnected =
    WiFi.status() == WL_CONNECTED;

  // Jika WiFi baru saja berhasil tersambung kembali
  if (
    wifiConnected &&
    !previousWifiConnected
  ) {
    Serial.println("WiFi tersambung kembali.");

    Serial.print("IP ESP32: http://");
    Serial.println(WiFi.localIP());

    ipStartMillis = millis();
    previousWifiConnected = true;
  }

  // Percobaan menyambungkan ulang WiFi
  if (!wifiConnected) {
    previousWifiConnected = false;

    if (
      millis() - prevWifiRetryMillis >=
      WIFI_RETRY_INTERVAL
    ) {
      prevWifiRetryMillis = millis();

      Serial.println(
        "WiFi terputus, mencoba kembali..."
      );

      WiFi.disconnect();
      WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
    }
  }

  server.handleClient();
  firebaseTelemetry.loop();

  const int64_t energyTimestampMs = firebaseTelemetry.nowMs();
  EnergyClock energyClock{};
  if (
    energyTimestampMs > 0 &&
    currentEnergyClock(energyTimestampMs, energyClock)
  ) {
    energyAccumulator.update(
      energyTimestampMs,
      energyClock,
      currentEnergyInputs()
    );

    bool rolloverOccurred = false;
    EnergySnapshot closedHour{};
    if (energyAccumulator.takeClosedHour(closedHour)) {
      enqueueEnergyPending(kEnergyPendingHourly, closedHour);
      rolloverOccurred = true;
    }
    EnergySnapshot closedDay{};
    if (energyAccumulator.takeClosedDay(closedDay)) {
      enqueueEnergyPending(kEnergyPendingDaily, closedDay);
      rolloverOccurred = true;
    }
    if (rolloverOccurred) {
      saveEnergyState();
    }
  }

  unsigned long currentMillis = millis();

  if (hasSensorReading) {
    automation.update(
      valHujan < AMBANG_HUJAN,
      millis() >= GAS_WARMUP_MS && valGas > ambangGas,
      currentMillis
    );
  }
  updateHardware();

  const bool pendingHourSucceeded =
    firebaseTelemetry.takePendingHourSuccess();
  const bool pendingDaySucceeded =
    firebaseTelemetry.takePendingDaySuccess();
  const bool pendingMinuteSucceeded =
    firebaseTelemetry.takePendingMinuteSuccess();
  if (
    energyState.pendingCount > 0 &&
    (
      (energyState.pending[0].kind == kEnergyPendingHourly &&
       pendingHourSucceeded) ||
      (energyState.pending[0].kind == kEnergyPendingDaily &&
       pendingDaySucceeded) ||
      (energyState.pending[0].kind == kEnergyPendingMinute &&
       pendingMinuteSucceeded)
    )
  ) {
    popEnergyPending();
    saveEnergyState();
  }
  if (energyState.pendingCount > 0) {
    const EnergyPendingRecord& pending = energyState.pending[0];
    if (pending.kind == kEnergyPendingHourly) {
      firebaseTelemetry.publishEnergyHourly(pending.snapshot, true);
    } else if (pending.kind == kEnergyPendingDaily) {
      firebaseTelemetry.publishEnergyDaily(pending.snapshot, true);
    } else if (pending.kind == kEnergyPendingMinute) {
      firebaseTelemetry.publishEnergyMinute(pending.snapshot, true);
    }
  }
  if (
    energyAccumulator.updatedAtMs() > 0 &&
    currentMillis - prevEnergyPublishMillis >= ENERGY_PUBLISH_INTERVAL
  ) {
    prevEnergyPublishMillis = currentMillis;
    firebaseTelemetry.publishEnergyLatest(energyAccumulator);
    if (energyState.pendingCount == 0) {
      firebaseTelemetry.publishEnergyDaily(
        energyAccumulator.dailySnapshot()
      );
      firebaseTelemetry.publishEnergyHourly(
        energyAccumulator.hourlySnapshot()
      );
    }
    enqueueEnergyPending(
      kEnergyPendingMinute,
      energyAccumulator.minuteSnapshot()
    );
    saveEnergyState();
  }
  if (
    energyAccumulator.updatedAtMs() > 0 &&
    currentMillis - prevEnergyCheckpointMillis >= ENERGY_CHECKPOINT_INTERVAL
  ) {
    prevEnergyCheckpointMillis = currentMillis;
    saveEnergyState();
  }

  if (
    currentMillis - prevSensorMillis >=
    SENSOR_INTERVAL
  ) {
    prevSensorMillis = currentMillis;

    float humidity =
      dht.readHumidity();

    float temperature =
      dht.readTemperature();

    if (!isnan(humidity)) {
      humi = humidity;
    }

    if (!isnan(temperature)) {
      tempC = temperature;
    }

    valTanah = analogRead(PIN_SOIL);
    valHujan = analogRead(PIN_RAIN);
    valGas   = analogRead(PIN_GAS);
    hasSensorReading = true;

    updateOLED();
    printSerialStatus();
  }

  if (
    currentMillis - prevLatestMillis >=
    LATEST_INTERVAL
  ) {
    prevLatestMillis = currentMillis;
    const int64_t timestampMs = firebaseTelemetry.nowMs();
    if (timestampMs > 0) {
      const TelemetryRecord record{
        tempC,
        humi,
        static_cast<uint16_t>(valTanah),
        static_cast<uint16_t>(valHujan),
        static_cast<uint16_t>(valGas),
        timestampMs,
      };
      const ActuatorState actuators{
        stateKamar,
        stateLampu3,
        stateLampu4,
        stateLampu5,
        stateArt,
        statePompa,
      };
      firebaseTelemetry.publishLatest(record, actuators);
    }
  }

  if (
    currentMillis - prevHistoryMillis >=
    HISTORY_INTERVAL
  ) {
    prevHistoryMillis = currentMillis;
    const int64_t timestampMs = firebaseTelemetry.nowMs();
    if (timestampMs > 0) {
      const TelemetryRecord record{
        tempC,
        humi,
        static_cast<uint16_t>(valTanah),
        static_cast<uint16_t>(valHujan),
        static_cast<uint16_t>(valGas),
        timestampMs,
      };
      firebaseTelemetry.publishHistory(record);
    }
  }
}
