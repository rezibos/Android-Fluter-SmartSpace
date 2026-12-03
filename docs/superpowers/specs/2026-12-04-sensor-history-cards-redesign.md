# Desain Ulang Riwayat Sensor Berbasis Kartu Grafik

## Tujuan

Mengubah tab Grafik Sensor dari kumpulan kartu status dekoratif menjadi layar analitik yang mudah dibaca. Setiap sensor memiliki kartu grafik riwayat sendiri yang menggunakan data historis Firebase Realtime Database.

## Prinsip Visual

- Judul layar adalah **Riwayat Sensor**.
- Label kecil di atas judul adalah **ANALISIS RUANG**.
- Badge `LIVE`/`OFFLINE` di header dihapus.
- Teks `Diperbarui ...` di header dihapus.
- Banner alarm gas dihapus dari layar ini karena peringatan tersedia di Notifikasi.
- Teks petunjuk `Ketuk kartu ...` dihapus.
- Ikon dekoratif pada kartu tidak digunakan.
- Semua kartu sensor memiliki lebar penuh dan disusun vertikal.
- Gaya visual tetap mengikuti tema marun dan latar hangat Nekouse yang sudah dipakai aplikasi.
- Informasi diprioritaskan melalui tipografi, angka, garis grafik, dan ruang kosong, bukan ornamen.

## Struktur Layar

Urutan layar:

1. Label `ANALISIS RUANG`.
2. Judul `Riwayat Sensor`.
3. Pemilih periode `24 jam`, `7 hari`, dan `30 hari`.
4. Kartu Gas.
5. Kartu Suhu Ruangan.
6. Kartu Kelembapan Udara.
7. Kartu Kelembapan Tanah.
8. Kartu Sensor Hujan.
9. Ruang bawah yang cukup agar kartu terakhir tidak tertutup bottom navigation.

## Isi Kartu

Setiap kartu menampilkan:

- Nama sensor.
- Nilai terbaru dan satuan yang benar.
- Keterangan singkat nilai saat ini.
- Status sensor, misalnya `NORMAL`, `BAHAYA`, `CERAH`, `HUJAN`, `BASAH`, atau `KERING`.
- Grafik garis sesuai periode terpilih.
- Label sumbu Y dengan skala nilai.
- Label sumbu X berdasarkan waktu.
- Nilai terendah, rata-rata, dan tertinggi.
- Titik penanda pada nilai terakhir.

Semua kartu menggunakan struktur yang sama agar pengguna tidak perlu mempelajari pola berbeda untuk setiap sensor.

## Aturan Per Sensor

### Gas

- Nilai menggunakan satuan `ADC` karena sensor mengirim nilai mentah 0–4095.
- Garis ambang putus-putus ditampilkan pada nilai pengaturan gas, default 400.
- Status `BAHAYA` ketika nilai lebih besar dari ambang; selain itu `AMAN`.
- Border kartu menggunakan warna bahaya hanya saat nilai terbaru melewati ambang.

### Suhu Ruangan

- Nilai menggunakan satuan `°C`.
- Grafik tidak memakai garis ambang pada tahap ini.
- Statistik memakai satu angka desimal.

### Kelembapan Udara

- Nilai menggunakan satuan `%`.
- Skala grafik dibatasi secara logis pada 0–100.
- Statistik dibulatkan ke persen terdekat untuk tampilan ringkas.

### Kelembapan Tanah

- Nilai menggunakan satuan `ADC`.
- Status memakai klasifikasi model yang sudah ada: `BASAH`, `NORMAL`, atau `KERING`.
- Grafik tetap menampilkan nilai mentah supaya perubahan dapat dibandingkan secara konsisten.

### Sensor Hujan

- Nilai menggunakan satuan `ADC`.
- Garis batas putus-putus berada pada 2500.
- Nilai di bawah 2500 dikategorikan `HUJAN`; nilai lain dikategorikan `CERAH`.

## Sumber Data dan Periode

Semua kartu menggunakan node `devices/hub-utama/history` dari Firebase Realtime Database. Satu query periode dipakai bersama untuk membentuk kelima seri, sehingga layar tidak melakukan lima permintaan database terpisah.

Pilihan periode:

- `24 jam`: data diringkas menjadi satu titik per 15 menit, maksimal sekitar 96 titik.
- `7 hari`: data diringkas menjadi satu titik per jam, maksimal sekitar 168 titik.
- `30 hari`: data diringkas menjadi satu titik per 4 jam, maksimal sekitar 180 titik.

Setiap bucket memakai rata-rata nilai yang memiliki timestamp valid. Nilai terbaru kartu berasal dari rekaman terbaru, bukan rata-rata bucket terakhir. Statistik minimum, rata-rata, dan maksimum dihitung dari seluruh rekaman valid pada periode terpilih sebelum data diringkas untuk gambar grafik.

Pergantian periode memicu query baru. Hasil periode aktif disimpan pada state layar agar rebuild biasa tidak mengulang query.

## Keadaan Layar

### Loading

- Header dan pemilih periode tetap terlihat.
- Setiap kartu menampilkan skeleton sederhana mengikuti bentuk angka dan grafik.
- Tidak ada spinner besar yang menutupi seluruh layar.

### Data Kosong

- Kartu tetap menampilkan nama sensor.
- Area grafik menampilkan `Belum ada data pada periode ini.`
- Statistik menampilkan tanda `—`.
- Sistem tidak membuat titik atau garis rekaan.

### Error

- Satu panel error ringkas muncul di bawah pemilih periode.
- Pesan menjelaskan bahwa riwayat tidak dapat dimuat.
- Tombol `Coba lagi` menjalankan ulang query periode aktif.
- Nilai historis lama yang masih tersedia boleh tetap terlihat dengan status bahwa refresh gagal.

### Data Sebagian

- Rekaman tanpa timestamp dilewati.
- Nilai sensor yang hilang pada satu rekaman tidak dimasukkan ke seri sensor tersebut.
- Sensor lain tetap ditampilkan jika datanya valid.
- Garis baru digambar bila tersedia minimal dua titik; satu titik ditampilkan sebagai marker tanpa garis.

## Pembagian Komponen

### `SensorScreen`

Mengelola periode aktif, pemanggilan data histori, loading, error, dan susunan kartu. File ini tidak menghitung statistik atau menggambar detail grafik secara langsung.

### Model Seri Riwayat

Model baru menyimpan:

- Identitas metrik.
- Daftar titik waktu/nilai.
- Nilai terbaru.
- Minimum.
- Rata-rata.
- Maksimum.
- Ambang opsional.
- Status dan warna status.

### Pengolah Histori

Fungsi murni menerima daftar `SensorSnapshot`, jenis metrik, rentang waktu, dan ukuran bucket. Fungsi menghapus data tidak valid, mengurutkan timestamp, menghitung statistik, dan menghasilkan titik grafik yang sudah diringkas.

### Kartu Grafik

Widget reusable menerima model seri dan hanya bertanggung jawab atas presentasi kartu. Variasi sensor ditentukan melalui label, formatter, warna garis, status, dan ambang.

### Painter Grafik

Painter generik menggambar grid horizontal, label sumbu yang disediakan widget, garis ambang, garis data, dan marker terakhir. Painter tidak mengetahui aturan gas, hujan, atau tanah.

## Perubahan Data di `HomeShell`

Daftar `_gasHistory` berbasis sesi tidak lagi menjadi sumber grafik dan dihapus setelah layar memakai Firebase history. `HomeShell` tetap mengambil `latest` untuk layar lain, sedangkan `SensorScreen` menerima `SensorDataService` untuk query histori.

Kontrol lampu dan pompa tetap menggunakan `Esp32Service`; perubahan layar grafik tidak mengubah jalur kontrol perangkat.

## Pengujian

Pengujian unit mencakup:

- Bucket 24 jam menghasilkan interval 15 menit.
- Bucket 7 hari menghasilkan interval satu jam.
- Bucket 30 hari menghasilkan interval empat jam.
- Statistik minimum, rata-rata, dan maksimum benar.
- Rekaman tanpa timestamp dilewati.
- Data yang tidak berurutan diurutkan berdasarkan timestamp.
- Seri dengan nol, satu, dan banyak titik ditangani dengan benar.
- Status gas, hujan, dan tanah mengikuti aturan yang sudah ada.

Pengujian widget mencakup:

- Badge `LIVE` tidak ada.
- Banner alarm gas tidak ada pada tab Riwayat Sensor.
- Lima kartu sensor tampil berurutan dan seluruhnya selebar area konten.
- Pergantian periode memanggil rentang query yang benar.
- Loading, data kosong, dan error memiliki tampilan yang sesuai.
- Tombol `Coba lagi` mengulang query.

Verifikasi visual dilakukan pada ukuran layar HP dari screenshot pengguna. Kartu terakhir harus dapat discroll sampai terlihat penuh dan tidak tertutup bottom navigation.

## Di Luar Scope

- Mengubah tab Notifikasi atau aturan alarm gas.
- Mengubah desain tab Kontrol, Nekouse, Listrik, atau Pengaturan.
- Kontrol lampu/pompa melalui Firebase.
- Menghapus riwayat Firebase atau mengubah interval upload ESP32.
- Export CSV, zoom grafik, tooltip interaktif, dan perbandingan antarperiode.
