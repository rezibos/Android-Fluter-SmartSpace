# Desain Sapaan dan Aksi Perangkat

## Tujuan

Merapikan header dan aksi perangkat pada halaman Kontrol tanpa mengubah alur koneksi atau kontrol ESP32.

## Perubahan

- Sapaan memakai gaya label `ANALISIS RUANG`: uppercase, ukuran kecil, tebal, dan letter spacing.
- Teks berbentuk `SELAMAT PAGI, WILLY`, `SELAMAT SIANG, WILLY`, `SELAMAT SORE, WILLY`, atau `SELAMAT MALAM, WILLY` berdasarkan jam lokal HP.
- Rentang waktu: pagi 00.00-10.59, siang 11.00-14.59, sore 15.00-18.59, dan malam 19.00-23.59.
- Toggle koneksi pada bagian `Kondisi Rumah` dihapus. Status koneksi dan fungsi coba lagi tetap dipertahankan melalui alur yang sudah ada.
- Popup menu bawaan pada bagian `Perangkat` diganti bottom sheet yang konsisten dengan warna, radius, dan tipografi aplikasi.
- Bottom sheet menyediakan dua aksi: `Nyalakan Semua` dan `Matikan Semua`, masing-masing dengan ikon dan area tekan yang jelas.
- Aksi tidak dapat dibuka saat hub tidak terhubung, sama seperti perilaku menu saat ini.

## Tidak Diubah

- Endpoint, state, callback, dan pemetaan perangkat ESP32.
- Filter ruangan, grid perangkat, kartu pompa, panel listrik, navigasi, dan halaman lain.

## Pendekatan

Popup bawaan, dialog tengah, dan bottom sheet dipertimbangkan. Bottom sheet dipilih karena lebih nyaman pada layar ponsel, memberi area tekan lebih besar, dan dapat mengikuti bahasa visual aplikasi tanpa menutupi konteks halaman secara berlebihan.
