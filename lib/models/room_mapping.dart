/// Menerjemahkan ID kartu Flutter ke nama kanal yang diterima firmware.
/// Kanal Tengah dan Dapur ditukar karena pemasangan perangkat fisik terbalik.
String esp32RoomFor(String uiRoom) => switch (uiRoom) {
  'tengah' => 'dapur',
  'dapur' => 'tengah',
  _ => uiRoom,
};

/// Menerjemahkan nama kanal dari JSON ESP32 kembali ke kartu Flutter.
String uiRoomFor(String esp32Room) => switch (esp32Room) {
  'tengah' => 'dapur',
  'dapur' => 'tengah',
  _ => esp32Room,
};

/// Semua kanal memakai status logis yang sama: 1 hidup dan 0 mati.
bool esp32LightStatusFor(String uiRoom, bool isOn) => isOn;

/// Status dari firmware dapat langsung digunakan oleh UI.
bool uiLightStatusFor(String uiRoom, bool esp32Status) => esp32Status;
