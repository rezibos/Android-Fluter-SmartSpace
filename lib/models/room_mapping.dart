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

/// Lampu Kamar memakai polaritas terbalik, sehingga status perintah yang
/// dikirim ke firmware harus dibalik. Lampu lain memakai status normal.
bool esp32LightStatusFor(String uiRoom, bool isOn) =>
    uiRoom == 'kamar' ? !isOn : isOn;

/// Membalik kembali status Kamar dari ESP32 agar sakelar Flutter menampilkan
/// kondisi fisik lampu, bukan nilai listrik mentah dari pin.
bool uiLightStatusFor(String uiRoom, bool esp32Status) =>
    uiRoom == 'kamar' ? !esp32Status : esp32Status;
