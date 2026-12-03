# Desain Filter Ruangan dan Pull-to-Refresh

## Tujuan

Mengaktifkan baris pilihan ruangan pada halaman Kontrol sebagai filter perangkat dan menambahkan sinkronisasi data ESP32 dengan gestur tarik ke bawah.

## Filter Ruangan

- Ubah `ControlScreen` menjadi widget stateful agar pilihan filter tersimpan secara lokal.
- Gunakan nilai filter `semua`, `tengah`, `kamar`, `dapur`, `depan`, dan `art`.
- Filter awal adalah `semua`.
- Tombol `Semua` dan setiap ikon ruangan dapat ditekan.
- Saat `semua` aktif, tampilkan semua kartu lampu dan kartu Pompa.
- Saat satu ruangan aktif, tampilkan hanya kartu lampu ruangan tersebut dan sembunyikan Pompa.
- Jangan mengubah daftar `rooms` dari `HomeShell`; filter hanya menentukan daftar yang dirender.
- Tombol rantai tidak menjadi filter dan tetap menjalankan sinkronisasi manual.

## Tampilan Aktif

- Tombol ikon ruangan aktif memakai lingkaran maroon dan ikon putih.
- Tombol ruangan tidak aktif tetap transparan dengan ikon warna redup.
- Pill `Semua` aktif memakai latar maroon dan teks putih.
- Pertahankan tinggi baris 48 piksel dan scroll horizontal.
- Gunakan `AnimatedSwitcher` pada panel perangkat agar pergantian filter terasa ringan tanpa mengubah desain kartu.

## Pull-to-Refresh

- Bungkus `CustomScrollView` dengan `RefreshIndicator`.
- Gunakan warna indikator maroon aktif dan latar permukaan aplikasi.
- Jadikan callback refresh bertipe `Future<void> Function()` agar indikator menunggu polling selesai.
- Terapkan `AlwaysScrollableScrollPhysics` agar refresh tetap dapat dipicu pada layar tinggi.
- Pull-to-refresh menjalankan callback polling ESP32 yang sama dengan tombol sinkronisasi manual.
- Kegagalan polling tetap ditangani oleh status koneksi yang sudah ada; tidak menambahkan dialog baru.

## Perilaku yang Dipertahankan

- Tombol hidup/mati, brightness, halaman detail, dan perhitungan listrik tidak berubah.
- Filter tidak mematikan perangkat dan tidak mengubah status perangkat.
- Filter tetap aktif setelah polling berkala atau pull-to-refresh.
- Data sensor, header, panel kondisi, dan panel listrik tetap tampil pada semua pilihan filter.

## Pengujian

- Uji bahwa filter awal menampilkan seluruh kartu termasuk Pompa.
- Uji memilih Kamar hanya menampilkan kartu Kamar dan menyembunyikan Pompa serta lampu lain.
- Uji memilih Semua mengembalikan seluruh perangkat.
- Uji pull-to-refresh memanggil callback refresh dan menunggu Future selesai.
- Jalankan formatter dan `flutter analyze`.
- Jalankan widget test jika lingkungan mengizinkan socket lokal Flutter.
- Uji manual pada HP dengan tarik halaman dari posisi paling atas.
