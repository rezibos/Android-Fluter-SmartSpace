# Desain Posisi dan Animasi Login

## Tujuan

Memperbaiki keseimbangan vertikal halaman login dan mencegah logo animasi sukses membesar hingga melewati sisi layar.

## Tata Letak

- Pertahankan seluruh komponen, urutan, ukuran kolom, warna, dan teks login saat ini.
- Ubah padding atas konten dari 28 menjadi 60 piksel agar logo dan form berada lebih rendah.
- Pertahankan padding horizontal 24 piksel dan padding bawah 28 piksel.
- Pertahankan `SingleChildScrollView` agar semua input tetap dapat dijangkau ketika keyboard terbuka atau layar pendek.
- Pertahankan batas lebar form 430 piksel.

## Animasi Login Berhasil

- Form tetap memudar mengikuti progres animasi.
- Background tetap bertransisi dari warna latar ivory ke maroon aktif.
- Logo sukses tetap berada tepat di tengah layar.
- Bungkus logo sukses dengan `Opacity` agar muncul bertahap dari transparan ke terlihat penuh.
- Ubah skala logo dari rentang 1.0–4.5 menjadi rentang 0.85–1.25.
- Pertahankan lebar dasar logo 150 piksel, sehingga lebar visual maksimum sekitar 188 piksel dan aman dari tepi layar.
- Pertahankan durasi animasi 800 milidetik dan kurva `easeOutCubic`.
- Mode pengurangan animasi tetap menggunakan durasi 120 milidetik.

## Perilaku yang Dipertahankan

- Validasi IP ESP32, email, dan password tidak berubah.
- Autentikasi Firebase dan pemeriksaan ESP32 tidak berubah.
- Tombol tampil/sembunyikan password tidak berubah.
- Navigasi ke halaman kontrol tetap dilakukan hanya setelah animasi selesai.
- Pesan kesalahan dan status loading tidak berubah.

## Verifikasi

- Tambahkan pengujian widget untuk memastikan logo sukses dibatasi dalam `Transform.scale` maksimum 1.25.
- Jalankan formatter dan `flutter analyze`.
- Jalankan widget test jika lingkungan mengizinkan socket Flutter.
- Uji manual pada HP dalam kondisi keyboard tertutup dan terbuka.
