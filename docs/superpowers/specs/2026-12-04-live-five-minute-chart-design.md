# Desain Grafik Live Lima Menit

## Tujuan

Membuat perubahan sensor ESP32 terlihat langsung pada grafik tanpa menghilangkan riwayat Firebase 24 jam, 7 hari, dan 30 hari.

## Desain Terpilih

- Tambahkan pilihan `Live 5 menit` sebagai periode pertama dan periode awal.
- Polling ESP32 dipercepat dari 5 detik menjadi 2 detik.
- Sampel live disimpan hanya di memori aplikasi selama lima menit.
- Sumbu X mode live menampilkan waktu per menit, misalnya `01.56`, `01.57`, `01.58`, `01.59`, `02.00`, `02.01`.
- Garis, titik, nilai utama, dan status mode live semuanya berasal dari ESP32.
- Mode 24 jam, 7 hari, dan 30 hari tetap memakai Firebase untuk garis/statistik dan ESP32 untuk titik terbaru.
- Sampel live tidak ditulis kembali ke Firebase oleh aplikasi dan hilang ketika aplikasi ditutup.

## Kondisi Data

- Sebelum cukup sampel terkumpul, grafik menampilkan titik yang tersedia tanpa membuat data rekaan.
- Sampel yang lebih lama dari lima menit dibuang dari memori.
- Saat ESP32 offline, grafik live mempertahankan sampel terakhir dan menampilkan status offline yang sudah ada.
- Beralih dari mode history ke live tidak menjalankan query Firebase.
- Beralih kembali ke mode history menjalankan query Firebase sesuai rentang terpilih.

## Pengujian

- Rentang live memakai durasi lima menit dan bucket dua detik.
- Polling HomeShell berjalan setiap dua detik.
- Snapshot ESP32 baru ditambahkan ke buffer live dan sampel lama dibuang.
- Label sumbu X live berjarak satu menit.
- Mode live tidak memanggil `fetchHistory()`.
- Mode history tetap memanggil Firebase dan mempertahankan perilaku sebelumnya.
