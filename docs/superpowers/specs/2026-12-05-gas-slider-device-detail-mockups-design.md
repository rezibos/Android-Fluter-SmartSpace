# Desain Slider Gas dan Mockup Detail Perangkat

Tanggal: 5 Desember 2026

## Tujuan

Memperluas rentang pengaturan ambang gas dan menyediakan tiga alternatif desain HTML untuk halaman detail Jemuran dan TV sebelum halaman tersebut diimplementasikan di Flutter.

## Slider Ambang Gas

- Nilai minimum: 100.
- Nilai maksimum: 1000.
- Jarak setiap langkah: 10.
- Nilai yang dipilih tetap disimpan oleh `AppSettingsStore`.
- Setiap perubahan tetap dikirim ke ESP32 melalui `/config?gasThreshold=<nilai>`.
- Nilai yang dipulihkan dari penyimpanan harus berada dalam rentang 100–1000 agar `Slider` tidak menerima nilai di luar batas.

## Ruang Lingkup Mockup

Tiga alternatif dibuat sebagai HTML mandiri dan interaktif. Setiap alternatif:

- Menggunakan tampilan mobile dengan identitas visual marun, krem, dan emas dari aplikasi.
- Memiliki tab atau pengalih untuk melihat halaman Jemuran dan TV dalam file yang sama.
- Menggunakan aset `assets/devices/jemuran.png` dan `assets/devices/tv.png`.
- Memiliki kontrol hidup/mati dengan perubahan status yang terlihat.
- Menunjukkan status koneksi perangkat.
- Tidak menjadi kode produksi Flutter; mockup digunakan untuk memilih arah desain.

## Alternatif Desain

### A. Device Hero

Gambar perangkat menjadi fokus utama. Status dan sakelar utama berada dekat gambar, sedangkan informasi tambahan ditempatkan dalam kartu ringkas di bawahnya.

- Jemuran: status posisi, otomatisasi hujan, dan kontrol tarik/kembalikan.
- TV: status layar, koneksi, dan kontrol hidup/mati.
- Kekuatan: visual kuat dan mudah dipahami.
- Trade-off: informasi sekunder lebih sedikit terlihat dalam satu layar.

### B. Control Dashboard

Halaman menggunakan susunan kartu informasi yang lebih padat. Status koneksi, kondisi perangkat, kontrol utama, dan aktivitas terakhir terlihat sekaligus.

- Jemuran: status servo, otomatisasi hujan, kontrol, dan aktivitas terakhir.
- TV: status OLED, koneksi, kontrol, dan waktu perubahan terakhir.
- Kekuatan: informasi operasional lengkap.
- Trade-off: lebih padat dibanding alternatif lain.

### C. Minimal Control

Halaman menyerupai remote sederhana dengan satu tindakan utama. Gambar perangkat, status, dan tombol besar menjadi isi utama; informasi tambahan dibuat sangat ringkas.

- Jemuran: tombol besar tarik/kembalikan dan status otomatisasi hujan.
- TV: tombol besar hidup/matikan dan status OLED.
- Kekuatan: paling cepat dan sederhana digunakan.
- Trade-off: konteks dan riwayat perangkat paling sedikit.

## Interaksi Mockup

- Tab Jemuran/TV mengganti perangkat tanpa memuat ulang halaman.
- Tombol utama mengubah status aktif/nonaktif, teks status, dan tampilan kontrol.
- Tombol kembali bersifat demonstratif dan tidak perlu membuka halaman lain.
- Semua kontrol harus memiliki hover/focus state dan tetap terbaca pada lebar sekitar 390 px.

## Lokasi Hasil

Mockup akan disimpan sebagai:

- `sketches/001-device-hero/index.html`
- `sketches/002-control-dashboard/index.html`
- `sketches/003-minimal-control/index.html`

Setiap direktori juga memiliki `README.md` yang mencatat pilihan desain, kelebihan, kekurangan, dan penggunaan terbaiknya.

## Verifikasi

- Tes widget memastikan slider memiliki `min: 100`, `max: 1000`, dan 90 divisi.
- Tes layanan ambang gas yang sudah ada harus tetap lulus.
- Setiap HTML diperiksa pada viewport mobile untuk memastikan tidak ada teks terpotong atau komponen bertumpuk.
- Interaksi tab dan kontrol hidup/mati diuji pada ketiga alternatif.
