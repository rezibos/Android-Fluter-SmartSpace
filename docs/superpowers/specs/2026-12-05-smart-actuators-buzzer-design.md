# Desain Kontrol Aktuator dan Alarm Smart Space

Tanggal: 5 Desember 2026

## Tujuan

Menambahkan kontrol pompa, penarik jemuran, OLED yang ditampilkan sebagai "TV LCD", serta alarm buzzer ke aplikasi Flutter dan firmware ESP32. Otomatisasi hujan dan gas tetap berjalan di ESP32 agar tidak bergantung pada aplikasi sedang terbuka.

## Pemetaan Perangkat

| Perangkat | Pin ESP32 | Perilaku listrik |
| --- | --- | --- |
| Pompa | GPIO 13 | Relay active-low |
| Penarik jemuran | GPIO 12 | Servo posisi dengan gerakan bertahap 0–180 derajat |
| Buzzer | GPIO 17 | Active-high |
| OLED/TV LCD SDA | GPIO 21 | I2C |
| OLED/TV LCD SCL | GPIO 22 | I2C |

GPIO 12 adalah pin strapping ESP32. Kabel sinyal servo tidak boleh menarik pin ke level yang mengganggu proses boot. Servo memakai sumber 5V yang memadai dan ground sumber harus disatukan dengan ground ESP32.

## Perilaku Otomatis

### Hujan

Hujan terdeteksi ketika nilai sensor hujan kurang dari 2500. Pada transisi pertama dari cerah ke hujan, ESP32 akan:

1. Menyalakan relay penarik jemuran.
2. Membunyikan buzzer tiga kali dengan pola bunyi dan jeda yang tidak memblokir loop utama.

Tindakan tidak diulang pada setiap pembacaan sensor selama hujan masih berlangsung. Jika pengguna mematikan jemuran melalui Flutter ketika masih hujan, perintah manual dihormati dan ESP32 tidak langsung menyalakannya kembali. Otomatisasi dapat aktif kembali setelah kondisi sempat cerah dan kemudian hujan lagi.

### Kebocoran Gas

Gas dianggap berbahaya ketika nilainya melewati ambang yang dikonfigurasi aplikasi. Selama kondisi bahaya aktif, buzzer berbunyi panjang. Buzzer berhenti ketika nilai gas kembali aman atau pengguna mematikan buzzer dari Pengaturan.

Otomatisasi jemuran tetap berjalan ketika buzzer dinonaktifkan.

## Kontrol Manual Flutter

Halaman utama menampilkan kontrol terpisah untuk:

- Pompa air.
- Penarik jemuran.
- TV LCD/OLED.

Kontrol pompa mengubah relay. Kontrol jemuran menggerakkan servo secara bertahap dari 0 ke 180 derajat saat aktif dan kembali dari 180 ke 0 derajat saat mati. Kontrol TV LCD mengirim perintah `SSD1306_DISPLAYOFF` atau `SSD1306_DISPLAYON`; OLED tetap mendapat daya dan komunikasi I2C tetap aktif.

Pengaturan buzzer yang sudah tersimpan di aplikasi akan disinkronkan ke ESP32 setelah koneksi tersedia. Perubahan sakelar juga langsung dikirim ke ESP32.

## API ESP32

### Status

`GET /sensor` mempertahankan seluruh data lama dan menambahkan:

```json
{
  "pompa": 0,
  "jemuran": 1,
  "tv": 1,
  "buzzerEnabled": 1
}
```

Nilai status berupa `0` atau `1` agar konsisten dengan respons perangkat yang sudah ada.

### Kontrol perangkat

`GET /device?name=<perangkat>&status=<0|1>`

Nama perangkat yang valid:

- `pompa`
- `jemuran`
- `tv`
- `buzzer`

Permintaan tanpa parameter, status selain `0` atau `1`, atau nama perangkat tidak dikenal menghasilkan HTTP 400. Permintaan valid menghasilkan HTTP 200 dengan respons `OK`.

Endpoint lama `/relay?status=<0|1>` tetap dipertahankan sebagai alias kontrol pompa agar aplikasi atau pengujian lama tidak rusak.

## Aliran Data

1. ESP32 membaca sensor setiap 1,5 detik.
2. Mesin status mendeteksi transisi hujan dan status bahaya gas.
3. ESP32 menjalankan otomatisasi lokal tanpa menunggu Flutter.
4. Flutter mengambil `/sensor` secara berkala dan menampilkan status aktual perangkat.
5. Perubahan sakelar Flutter dikirim ke `/device` dengan pembaruan optimistis.
6. Jika permintaan gagal, Flutter mengembalikan sakelar ke kondisi sebelumnya dan menampilkan penanganan kegagalan yang sudah digunakan aplikasi.

## Struktur Implementasi

Firmware memisahkan tanggung jawab menjadi:

- Status perangkat pompa, jemuran, OLED, dan buzzer.
- Fungsi penerapan output relay dan OLED.
- Mesin buzzer non-blocking berbasis `millis()` untuk pola hujan dan alarm gas.
- Deteksi transisi sensor.
- Handler HTTP dan serialisasi status.

Flutter memperluas:

- `SensorSnapshot` untuk status baru.
- `Esp32Service` untuk perintah perangkat.
- `HomeShell` untuk sinkronisasi, state, serta callback kontrol.
- `ControlScreen` untuk kartu TV LCD dan jemuran serta kontrol pompa yang sudah ada.
- Pengaturan buzzer agar tersinkron ke ESP32 tanpa mengubah mekanisme penyimpanan lokal yang sudah berjalan.

## Penanganan Kondisi Khusus

- Relay pompa dan jemuran selalu dimulai dalam kondisi mati ketika ESP32 boot.
- OLED dimulai dalam kondisi hidup.
- Buzzer dimulai dalam kondisi aktif tetapi tidak berbunyi.
- Alarm gas memiliki prioritas terhadap pola tiga bunyi hujan.
- Jika gas menjadi berbahaya saat pola hujan berjalan, pola hujan dihentikan dan buzzer berubah menjadi bunyi panjang.
- Jika buzzer dimatikan saat sedang berbunyi, output langsung dibuat LOW.
- Status otomatisasi tidak bergantung pada Wi-Fi atau koneksi Flutter.

## Pengujian

### Firmware

- Relay pompa dan jemuran mati saat boot.
- Transisi cerah ke hujan menyalakan jemuran dan menghasilkan tepat tiga bunyi.
- Hujan yang berlanjut tidak memicu pola berulang.
- Kontrol manual dapat mematikan jemuran saat masih hujan.
- Gas berbahaya menghasilkan bunyi panjang dan gas aman menghentikannya.
- Mematikan buzzer menghentikan output tanpa menonaktifkan jemuran otomatis.
- Endpoint perangkat memvalidasi nama dan status.
- Endpoint `/relay` lama tetap mengontrol pompa.

### Flutter

- Parsing status pompa, jemuran, TV LCD, dan buzzer.
- Pembentukan URL/perintah untuk setiap perangkat.
- Kartu perangkat menampilkan status aktual dan meneruskan aksi sakelar.
- State dikembalikan jika perintah gagal.
- Pengaturan buzzer tetap persisten dan disinkronkan ke ESP32.

### Perangkat fisik

- Uji boot berulang dengan relay GPIO 12 terpasang.
- Verifikasi polaritas kedua modul relay.
- Verifikasi OLED mati dan hidup tanpa mengganggu pembacaan sensor.
- Verifikasi pola buzzer hujan dan bunyi panjang gas.
- Verifikasi kontrol dari ponsel pada jaringan Wi-Fi yang sama.
