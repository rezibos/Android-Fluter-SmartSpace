# Desain Ulang Detail Lampu

## Tujuan

Mengubah halaman detail lampu mengikuti komposisi referensi Smart Light tanpa menambah fungsi jadwal pada tahap ini.

## Desain

- Header ringkas dengan tombol kembali dan nama lampu sesuai ruangan.
- Toggle utama berada dekat judul.
- Gambar perangkat memakai aset ruangan yang sama dengan kartu halaman Kontrol.
- Kondisi menyala menampilkan warna penuh dan glow lembut; kondisi mati tampil redup dan desaturasi.
- Persentase kecerahan ditampilkan besar bersama kurva visual yang mengikuti nilai kecerahan.
- Slider intensitas tetap mengirim perubahan melalui callback `onBrightness` yang sudah ada.
- Tombol `Matikan lampu ini` dihapus karena fungsinya sudah diwakili toggle.
- Jadwal tidak dibuat sekarang.

## Perilaku yang Dipertahankan

- Toggle menggunakan `onToggle`.
- Perubahan akhir slider menggunakan `onBrightness`.
- Nilai slider tidak dapat diubah saat lampu mati.
- Tidak ada perubahan pada endpoint atau pemetaan ESP32.
