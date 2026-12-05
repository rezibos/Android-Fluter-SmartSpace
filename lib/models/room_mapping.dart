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

/// Kanal Kamar memakai status listrik terbalik: 0 hidup dan 1 mati.
bool esp32LightStatusFor(String uiRoom, bool isOn) =>
    uiRoom == 'kamar' ? !isOn : isOn;

/// Membalik status listrik Kamar kembali menjadi status logis untuk UI.
bool uiLightStatusFor(String uiRoom, bool esp32Status) =>
    uiRoom == 'kamar' ? !esp32Status : esp32Status;
