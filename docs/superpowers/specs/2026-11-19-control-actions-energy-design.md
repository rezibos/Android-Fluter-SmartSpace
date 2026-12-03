# Desain Ulang Aksi Cepat dan Estimasi Daya

Tanggal: 19 November 2026
Status: Menunggu tinjauan pengguna

## Batas Perubahan

Hanya dua komponen halaman Kontrol yang diubah: Aksi Cepat dan Penggunaan Saat Ini. Hero, Kondisi Rumah, filter ruangan, grid lampu, Pompa, navbar, dan tab Nekouse tetap seperti versi saat ini.

## Aksi Cepat

- Dipindahkan setelah filter ruangan dan sebelum judul/grid Perangkat.
- Seluruh aksi berada dalam satu panel putih beradius 22 dp dan border warm.
- Tiga aksi tidak lagi menggunakan tiga kartu besar terpisah.
- Setiap aksi memakai ikon bulat 42 dp dengan label di bawahnya:
  - Semua Nyala: lingkaran maroon, ikon putih.
  - Semua Mati: lingkaran ivory, ikon maroon.
  - Sensor: lingkaran gold lembut, ikon maroon.
- Area sentuh tiap aksi minimal 64×60 dp.
- Saat hub offline, aksi lampu disabled tetapi teks tetap terbaca; opacity hanya diturunkan secukupnya.
- Sensor selalu aktif dan membuka tab Grafik.

## Estimasi Daya

- Kartu `Penggunaan saat ini` di posisi lama dihapus.
- Komponen baru ditempatkan setelah kartu Pompa.
- Bentuknya satu baris putih ringkas dengan garis maroon 4 dp di kiri.
- Isi: ikon petir, `Estimasi daya`, status perangkat singkat, nilai watt, dan chevron.
- Mengetuk komponen membuka tab Listrik.
- Nilai tetap dihitung dari daya nominal dan selalu diberi label `Estimasi`, bukan data meter nyata.

## Callback

- `onAllLights(true)` untuk Semua Nyala.
- `onAllLights(false)` untuk Semua Mati.
- `onViewSensors()` untuk Sensor.
- Callback baru `onViewElectricity()` untuk membuka tab Listrik.
- Tidak ada perubahan pada service ESP32.

## Verifikasi

- Analyzer tanpa masalah.
- Tidak ada teks disabled berwarna gelap di atas maroon.
- Panel tidak overflow pada lebar 360–430 dp.
- Semua callback tetap menuju aksi/tab yang benar.

