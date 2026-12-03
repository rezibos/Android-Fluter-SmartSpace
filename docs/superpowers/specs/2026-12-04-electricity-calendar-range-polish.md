# Desain Polesan Kalender Rentang Listrik

## Tujuan

Memperjelas pilihan rentang Custom pada kalender penggunaan listrik tanpa menghapus blok penanda rentang.

## Desain Final

- Kalender tetap menampilkan blok berwarna di belakang seluruh tanggal yang berada dalam rentang Custom.
- Blok diubah menjadi pita horizontal tipis setinggi area angka, bukan kotak besar yang memenuhi sel kalender.
- Warna pita memakai marun muda/transparan agar angka tetap memiliki kontras yang baik.
- Tanggal awal dan akhir memakai lingkaran marun solid dengan teks putih.
- Pita dimulai dari tengah tanggal awal dan berakhir di tengah tanggal akhir.
- Pada tanggal tengah, pita menyentuh sisi kiri dan kanan sel sehingga rentang terlihat tersambung.
- Pada pergantian minggu, pita boleh terputus oleh jarak vertikal kecil tetapi tetap menggunakan warna dan tinggi yang sama.
- Radius hanya diterapkan pada ujung visual setiap segmen baris, bukan pada setiap sel tanggal.
- Tanggal di luar rentang tidak memiliki latar.
- Tanggal dari bulan sebelumnya/berikutnya tetap terlihat redup.
- Hari ini, jika bukan endpoint, menggunakan outline tipis agar tidak terlihat sebagai endpoint tambahan.
- Tinggi baris kalender diperkecil agar tampilan lebih ringkas.
- Ringkasan rentang Custom tampil di atas kalender dalam format tanggal awal–akhir.

## Perilaku

- Pemilihan pertama menetapkan tanggal awal.
- Pemilihan kedua menetapkan tanggal akhir.
- Memilih tanggal yang lebih awal tetap menghasilkan rentang yang diurutkan secara benar.
- Rentang satu hari hanya menampilkan satu lingkaran marun tanpa pita tambahan.
- Tanggal yang tidak dapat dipilih tetap tidak merespons sentuhan.
- Navigasi bulan dan logika perhitungan listrik tidak berubah.

## Pengujian

- Endpoint awal dan akhir memiliki lingkaran marun.
- Tanggal tengah memiliki pita tanpa lingkaran.
- Tanggal di luar rentang tidak memiliki pita.
- Rentang satu hari tidak menghasilkan blok ganda.
- Tanggal luar bulan lebih redup.
- Tampilan rentang lintas minggu memiliki tinggi pita konsisten.
- Kalender tidak overflow pada lebar layar seperti screenshot pengguna.

## Di Luar Scope

- Mengubah perhitungan penggunaan listrik.
- Mengubah pilihan preset selain Custom.
- Mengubah navigasi utama atau layar Grafik Sensor.
