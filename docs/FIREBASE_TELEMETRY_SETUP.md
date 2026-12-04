# Firebase Telemetry Setup

## Prerequisites

- Firebase project `smartspace-61853`.
- Email/Password Authentication sudah aktif.
- Realtime Database dibuat dalam locked mode.
- Arduino IDE/CLI memiliki library `FirebaseClient` oleh Mobizt.

## Create the ESP32 Device Account

1. Buka Firebase Console → Authentication → Users.
2. Tambahkan akun khusus untuk ESP32 dengan password acak yang panjang.
3. Simpan email/password hanya di `firmware/nekouse_esp32/secrets.h` lokal.
4. Salin UID akun perangkat untuk allowlist database.

Jangan gunakan akun administrator atau akun pengguna aplikasi sebagai akun perangkat.

## Create Realtime Database

1. Buka Realtime Database → Create Database.
2. Pilih region yang dekat dengan perangkat.
3. Gunakan locked mode.
4. Salin URL database persis dari Console ke `FIREBASE_DATABASE_URL` dalam `secrets.h`.

## Add the Device UID Allowlist

Melalui Firebase Console sebagai pemilik project, buat data berikut dengan UID akun perangkat yang sebenarnya:

```text
deviceWriters/
  UID_AKUN_PERANGKAT: true
```

UID tidak perlu ditanam dalam firmware karena aturan membaca UID dari token autentikasi.

## Deploy and Test Security Rules

Aturan ada di `firebase/database.rules.json`. Jika Firebase CLI tersedia:

```bash
cd firebase
firebase use smartspace-61853
firebase deploy --only database
```

Jika CLI tidak tersedia, salin aturan ke Realtime Database → Rules lalu Publish. Gunakan Rules Playground untuk memastikan akses anonim ditolak, pengguna login hanya membaca, dan akun perangkat hanya menulis `hub-utama`.

## Install Arduino Libraries

Instal `FirebaseClient` oleh Mobizt melalui Arduino Library Manager. Library hardware yang sudah dipakai firmware tetap diperlukan: DHT sensor library, Adafruit GFX, dan Adafruit SSD1306.

## Fill secrets.h Locally

Isi semua macro berikut di `firmware/nekouse_esp32/secrets.h`:

- `WIFI_SSID`
- `WIFI_PASSWORD`
- `FIREBASE_API_KEY`
- `FIREBASE_DATABASE_URL`
- `FIREBASE_DEVICE_EMAIL`
- `FIREBASE_DEVICE_PASSWORD`

File ini diabaikan Git. Jangan menyalin nilainya ke dokumentasi atau Serial Monitor.

## Verify latest and history

Setelah firmware diunggah, pastikan:

- `devices/hub-utama/latest/timestamp` berubah sekitar setiap 5 detik.
- `devices/hub-utama/history` mendapat satu child sekitar setiap 60 detik.
- Data berisi nilai sensor dan tidak memuat kredensial.

## Verify energy estimates

ESP32 menyimpan estimasi energi berdasarkan status lampu, brightness PWM,
pompa, dan beban standby. Data ini bukan pembacaan meter PLN.

- `devices/hub-utama/energy/latest`: watt sekarang, total kWh hari ini,
  puncak watt, jumlah perangkat aktif, tanggal WIB, dan timestamp.
- `devices/hub-utama/energy/daily/YYYY-MM-DD`: ringkasan per hari.
- `devices/hub-utama/energy/hourly/YYYY-MM-DD/HH`: ringkasan per jam.
- `devices/hub-utama/energy/minute/YYYY-MM-DD/HHmm`: total kumulatif dan daya setiap menit untuk grafik 5 menit.

ESP32 memperbarui key tetap dengan `set`, sehingga pembaruan tidak membuat
record duplikat. State berjalan dan record rollover yang belum terkirim disimpan
di LittleFS. Antrean persisten memuat maksimal 96 record; ketika penuh, sampel
menit lama dilepas lebih dahulu agar ringkasan jam dan hari tetap terlindungi.
Setelah aturan berubah, deploy ulang:

```bash
cd firebase
firebase deploy --only database
```

## Verify user profiles

Profil aplikasi disimpan per akun pada
`users/{firebaseAuthUid}/profile`. Pengguna login hanya dapat membaca dan
menulis profil dengan UID miliknya sendiri. Setelah menyimpan dari popup
Profil, periksa node tersebut berisi `username`, `phone`, dan `updatedAt`.

Deploy `firebase/database.rules.json` sebelum mencoba penyimpanan profil;
rules lama akan menolak node `users`.

## Rotate a Compromised Credential

Ubah password pada router/Firebase terlebih dahulu, kemudian perbarui `secrets.h` lokal dan flash ulang ESP32. Jangan menggunakan kembali password yang pernah tertanam dalam source code.
