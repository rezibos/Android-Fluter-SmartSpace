# Desain Telemetri ESP32 ke Firebase Realtime Database

## Tujuan

Menyimpan pembacaan sensor Smart Space secara langsung dari ESP32 ke Firebase Realtime Database sebelum data digunakan aplikasi Flutter. Sistem menyediakan nilai terbaru untuk monitoring dan riwayat permanen untuk grafik pada tahap berikutnya.

Tahap ini juga mengubah sumber data sensor aplikasi Android dari endpoint lokal ESP32 menjadi Firebase. Kontrol lampu dan pompa tetap menggunakan endpoint lokal ESP32 agar fungsi yang sudah bekerja tidak terganggu.

## Ruang Lingkup

Tahap ini mencakup:

- Pengiriman lima data sensor dari ESP32 ke Firebase.
- Penyimpanan nilai terbaru dan riwayat sensor.
- Autentikasi ESP32 dengan akun perangkat khusus.
- Antrean riwayat saat koneksi internet atau Firebase terputus.
- Pembacaan nilai terbaru Firebase oleh aplikasi Flutter Android.
- Persiapan fungsi pembacaan riwayat untuk grafik berikutnya.
- Pemeliharaan endpoint lokal dan seluruh kontrol hardware yang ada.

Tahap ini belum mencakup tampilan grafik, kontrol perangkat melalui Firebase, notifikasi FCM, dukungan aplikasi Linux, atau penghapusan otomatis data historis.

## Arsitektur

Alur telemetri:

```text
Sensor dibaca ESP32 setiap 1,5 detik
             |
             +-- Firebase /latest diperbarui setiap 5 detik
             |        +-- dibaca Flutter Android untuk monitoring
             |
             +-- Firebase /history ditambah setiap 60 detik
             |        +-- digunakan untuk grafik pada tahap berikutnya
             |
             +-- Endpoint lokal tetap aktif
                      +-- /sensor
                      +-- /lampu
                      +-- /relay
```

ESP32 menjadi pengirim data utama sehingga penyimpanan tetap berjalan ketika aplikasi Flutter ditutup. Flutter Android membaca sensor dari Firebase, tetapi mengirim kontrol lampu dan pompa langsung ke alamat IP ESP32.

## Data yang Disimpan

Setiap pembaruan `latest` memuat:

- `suhu`: suhu DHT11 dalam derajat Celsius.
- `udara`: kelembapan udara DHT11 dalam persen.
- `tanah`: nilai analog kelembapan tanah.
- `hujan`: nilai analog sensor hujan.
- `gas`: nilai analog sensor gas.
- `kamar`, `tengah`, `dapur`, `depan`, `art`: status lampu.
- `relay`: status pompa.
- `timestamp`: waktu pembaruan.

Setiap rekaman `history` hanya memuat lima nilai sensor dan timestamp. Status aktuator tidak digandakan ke histori pada tahap ini.

Data sensor disimpan sebagai nilai mentah. Status turunan seperti `AMAN`, `BAHAYA`, `HUJAN`, atau `CERAH` dihitung aplikasi berdasarkan ambang agar aturan dapat diubah tanpa menulis ulang riwayat.

## Struktur Realtime Database

```text
devices/
  hub-utama/
    latest/
      suhu: 28.4
      udara: 76.0
      tanah: 2310
      hujan: 3050
      gas: 180
      kamar: false
      tengah: true
      dapur: false
      depan: false
      art: false
      relay: false
      timestamp: 1790000000000

    history/
      -firebasePushId/
        suhu: 28.4
        udara: 76.0
        tanah: 2310
        hujan: 3050
        gas: 180
        timestamp: 1790000000000
```

ID perangkat tahap pertama adalah `hub-utama`. Riwayat menggunakan push ID Firebase supaya banyak rekaman tidak saling menimpa. Riwayat disimpan tanpa batas waktu dan tidak memiliki pembersihan otomatis.

Dengan interval 60 detik, satu hub menghasilkan sekitar 1.440 rekaman per hari, 43.200 rekaman per 30 hari, dan 525.600 rekaman per tahun. Kapasitas dan biaya Firebase harus dipantau karena data terus bertambah.

## Interval dan Waktu

- Sensor hardware dibaca setiap 1,5 detik seperti firmware sekarang.
- `latest` dikirim setiap 5 detik.
- `history` ditambahkan setiap 60 detik.
- Sinkronisasi waktu menggunakan NTP.
- Rekaman histori hanya dibuat setelah waktu perangkat dinyatakan valid.
- Timestamp disimpan dalam Unix epoch milidetik agar mudah diurutkan dan digunakan grafik.

Aplikasi menentukan hub offline berdasarkan usia `latest.timestamp`. Nilai boolean `online` tidak menjadi sumber kebenaran karena dapat tertinggal ketika ESP32 kehilangan daya secara mendadak.

## Autentikasi dan Aturan Akses

ESP32 menggunakan akun Firebase khusus perangkat yang berbeda dari akun pengguna aplikasi. Akun admin tidak ditanam di firmware.

Aturan Realtime Database harus memastikan:

- Akun perangkat hanya dapat menulis `devices/hub-utama`.
- Akun perangkat tidak dapat mengelola akun atau data perangkat lain.
- Pengguna aplikasi yang telah login dapat membaca `latest` dan `history` perangkat yang diizinkan.
- Pengguna aplikasi tidak dapat menulis telemetri sensor.
- Pengguna yang belum login tidak memiliki akses.

UID akun perangkat dan UID pengguna yang diizinkan akan dimasukkan ke aturan Firebase saat setup. Aturan final tidak membuka `.read` atau `.write` untuk publik.

## Pengelolaan Rahasia

Firmware menggunakan struktur:

```text
firmware/nekouse_esp32/
|-- nekouse_esp32.ino
|-- secrets.example.h
`-- secrets.h
```

`secrets.h` menyimpan SSID, password Wi-Fi, URL database, API key Firebase, email perangkat, dan password perangkat. File tersebut diabaikan Git. `secrets.example.h` hanya berisi nama variabel dan nilai contoh kosong.

Firmware tidak mencetak password, API key, token autentikasi, atau respons autentikasi sensitif ke Serial Monitor.

## Antrean Offline

Jika Firebase tidak tersedia, ESP32 tetap menjalankan pembacaan sensor, OLED, web server, lampu, dan pompa. Rekaman histori 60 detik dimasukkan ke antrean LittleFS dengan kapasitas maksimal 720 rekaman atau 12 jam.

Ketika koneksi kembali:

1. ESP32 melanjutkan pembaruan `latest`.
2. Antrean histori dikirim bertahap tanpa memblokir loop sensor dan web server.
3. Rekaman dihapus dari antrean hanya setelah Firebase mengonfirmasi penulisan berhasil.
4. Jika antrean sudah penuh, rekaman tertua diganti dan peringatan dicetak ke Serial Monitor.

Antrean hanya digunakan saat pengiriman gagal. Operasi normal tidak menulis setiap sampel ke flash sehingga keausan flash dibatasi.

## Perubahan Firmware

Firmware `firmware/nekouse_esp32/nekouse_esp32.ino` akan ditambah dengan komponen terpisah untuk:

- Konfigurasi rahasia.
- Autentikasi dan sesi Firebase.
- Sinkronisasi NTP.
- Pembuatan payload sensor.
- Timer `latest` dan `history` berbasis `millis()`.
- Antrean LittleFS dan pengiriman ulang.
- Status koneksi dan error yang aman untuk Serial Monitor.

Kode yang sudah ada untuk pin hardware, pembacaan sensor, OLED, Wi-Fi reconnect, PWM, relay, CORS, `/sensor`, `/lampu`, dan `/relay` tetap dipertahankan. Operasi Firebase tidak boleh memakai penundaan panjang yang menghentikan `server.handleClient()`.

## Perubahan Aplikasi Flutter Android

Aplikasi Android memperoleh sumber data sensor baru yang:

- Membaca `devices/hub-utama/latest` menggunakan sesi Firebase pengguna.
- Memetakan data Firebase ke `SensorSnapshot` yang sudah dipakai UI.
- Menyediakan query `history` berdasarkan rentang timestamp untuk tahap grafik.
- Menampilkan nilai terakhir beserta indikator offline ketika timestamp terlalu lama.
- Menangani data belum tersedia, akses ditolak, jaringan terputus, dan payload tidak valid.

`Esp32Service` tetap digunakan untuk kontrol `/lampu` dan `/relay`. Endpoint `/sensor` tetap tersedia sebagai alat diagnosis dan fallback manual, tetapi bukan sumber utama tampilan sensor setelah migrasi.

Integrasi Firebase aplikasi saat ini hanya tersedia pada Android melalui kode native. Linux digunakan sebagai lingkungan pengembangan, bukan target runtime pada tahap ini.

## Penanganan Kesalahan

- Kegagalan pembacaan DHT mempertahankan nilai valid terakhir seperti firmware sekarang.
- Kegagalan autentikasi Firebase tidak menghentikan endpoint lokal atau hardware.
- Kegagalan penulisan `latest` dicoba lagi pada interval berikutnya.
- Kegagalan penulisan `history` masuk antrean offline.
- Waktu NTP yang belum valid menunda pembuatan histori dan melaporkan status melalui Serial.
- Payload Firebase yang tidak lengkap tidak mengganti nilai UI yang terakhir valid.
- Aplikasi membedakan kondisi belum ada data, perangkat offline, izin ditolak, dan koneksi pengguna terputus.

## Verifikasi dan Kriteria Selesai

Implementasi dinyatakan selesai apabila:

1. Firmware dapat dikompilasi untuk board ESP32 yang digunakan.
2. ESP32 login dengan akun perangkat tanpa mencetak kredensial.
3. `devices/hub-utama/latest` diperbarui sekitar setiap 5 detik.
4. `devices/hub-utama/history` bertambah satu rekaman sekitar setiap 60 detik.
5. Timestamp tersimpan valid dan rekaman dapat diurutkan.
6. Gangguan internet memasukkan histori ke LittleFS dan koneksi pulih mengirim ulang antrean.
7. Endpoint `/sensor`, `/lampu`, dan `/relay` tetap bekerja.
8. OLED, lima lampu, pompa, dan pembacaan lima sensor tidak mengalami regresi.
9. Aplikasi Android menampilkan sensor dari `latest` Firebase.
10. Aplikasi menandai perangkat offline ketika data terbaru sudah kedaluwarsa.
11. Kontrol lampu dan pompa dari aplikasi tetap menggunakan ESP32 lokal dan tetap bekerja.
12. Aturan Firebase menolak akses publik serta penulisan telemetri oleh akun pengguna biasa.

## Tahap Berikutnya

Setelah jalur penyimpanan terverifikasi end-to-end, tahap terpisah akan menggunakan `history` untuk grafik 24 jam dan rentang waktu lain. Kontrol jarak jauh melalui Firebase dan notifikasi FCM juga tetap menjadi pekerjaan terpisah agar perubahan telemetri ini dapat diuji secara terisolasi.
