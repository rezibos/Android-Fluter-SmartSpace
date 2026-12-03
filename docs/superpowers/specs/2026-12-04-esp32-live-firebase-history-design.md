# Desain Data Real-Time ESP32 dan Riwayat Firebase

## Tujuan

Menjadikan ESP32 sebagai satu-satunya sumber nilai sensor terkini di seluruh aplikasi, sementara Firebase Realtime Database tetap menjadi sumber riwayat untuk grafik 24 jam, 7 hari, dan 30 hari.

## Pendekatan yang Dipilih

Pendekatan yang dipilih adalah **ESP32 sebagai sumber real-time utama tanpa fallback nilai terbaru Firebase**.

Pendekatan fallback Firebase dipertimbangkan, tetapi tidak dipilih karena nilai lama dari Firebase dapat terlihat seperti pembacaan real-time ketika ESP32 sedang terputus. Pemisahan sumber membuat status data lebih jujur dan mudah dipahami.

## Alur Data

```text
Sensor fisik -> ESP32 GET /sensor -> polling aplikasi setiap 5 detik
Sensor fisik -> ESP32 -> Firebase history setiap 1 menit -> grafik riwayat
Firebase Authentication -> login pengguna
Aplikasi -> ESP32 /lampu dan /relay -> kontrol perangkat
```

## Perilaku Aplikasi

- `HomeShell` mengambil `GET /sensor` melalui `Esp32Service.fetchSensor()` setiap 5 detik.
- Satu `SensorSnapshot` dari ESP32 dibagikan ke halaman Kontrol, Grafik, Nekouse, dan halaman lain yang menampilkan kondisi sensor saat ini.
- Firebase `latest` tidak digunakan untuk mengisi nilai sensor terkini pada UI.
- Halaman Grafik tetap meminta `history` dari Firebase sesuai periode yang dipilih.
- Nilai besar, status, dan keterangan “saat ini” pada setiap kartu Grafik berasal dari snapshot ESP32 terbaru.
- Garis grafik, minimum, rata-rata, dan maksimum berasal dari rekaman Firebase pada periode terpilih.
- Data ESP32 terbaru tidak disisipkan sebagai titik riwayat sementara agar tidak menghasilkan duplikasi ketika rekaman satu menit masuk ke Firebase.

## Kondisi Koneksi

- Saat ESP32 merespons, aplikasi menandai perangkat online dan memperbarui snapshot serta status lampu/pompa.
- Saat request ESP32 gagal, aplikasi menandai perangkat offline dan mempertahankan snapshot terakhir yang berhasil.
- Snapshot yang dipertahankan harus tetap ditampilkan bersama status offline; aplikasi tidak boleh menyebutnya sebagai pembacaan baru.
- Kegagalan ESP32 tidak menghalangi pengguna membuka grafik historis Firebase.
- Kegagalan Firebase history tidak menghalangi nilai real-time ESP32 di halaman lain.

## Perubahan Komponen

### `HomeShell`

- Mengganti polling `SensorDataService.fetchLatest()` dengan `Esp32Service.fetchSensor()`.
- Tetap meneruskan snapshot dan status koneksi yang sama ke seluruh halaman.
- Tidak lagi bergantung pada timestamp Firebase untuk menentukan koneksi real-time; keberhasilan request ESP32 menentukan status online.

### `SensorScreen`

- Tetap menerima `SensorDataService` khusus untuk `fetchHistory()`.
- Menerima snapshot ESP32 terbaru dan status koneksi.
- Statistik dan titik grafik tetap dibentuk hanya dari Firebase history.
- Nilai utama dan status kartu dibentuk dari snapshot ESP32 jika tersedia.
- Saat offline, kartu mempertahankan nilai terakhir dan menampilkan penanda status data offline pada tingkat layar, bukan menggandakan badge pada setiap kartu.

### `SensorDataService`

- `fetchHistory()` tetap digunakan.
- `fetchLatest()` tidak digunakan oleh alur utama aplikasi, tetapi tidak harus langsung dihapus karena platform channel dan pengujian lama mungkin masih membutuhkannya.

## Keamanan dan Jaringan

- HP dan ESP32 harus berada di jaringan Wi-Fi yang sama untuk nilai real-time dan kontrol lokal.
- Firebase history tetap dapat dibaca melalui internet setelah pengguna login.
- Password, token Firebase, dan konfigurasi rahasia ESP32 tidak dicatat ke log atau UI.

## Pengujian

- Polling awal dan polling berkala memanggil `Esp32Service.fetchSensor()`.
- Polling real-time tidak memanggil `SensorDataService.fetchLatest()`.
- Respons ESP32 memperbarui sensor, lampu, relay, waktu pembaruan, dan status online.
- Kegagalan ESP32 mempertahankan snapshot terakhir serta mengubah status menjadi offline.
- Grafik menggunakan nilai terbaru ESP32 untuk angka/status, tetapi statistik dan titik tetap berasal dari Firebase history.
- Grafik Firebase tetap dapat dimuat ketika ESP32 offline.
- Kegagalan Firebase history tidak menghapus snapshot real-time ESP32.

## Di Luar Scope

- Mengubah interval upload history ESP32 satu menit.
- Mengubah kontrol lampu/pompa menjadi Firebase.
- Menambahkan fallback nilai terbaru dari Firebase.
- Mengubah desain tab lain selain penanda koneksi yang diperlukan.
