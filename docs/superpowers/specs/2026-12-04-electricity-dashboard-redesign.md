# Desain Dashboard Energi

## Tujuan

Mengganti seluruh halaman Listrik dengan dashboard energi yang hanya menampilkan data nyata dari kondisi perangkat dan penyimpanan energi harian aplikasi.

## Struktur

- Header `ENERGI RUMAH` dan `Penggunaan Listrik`.
- Hero maroon berisi daya saat ini dalam kW dan jumlah perangkat aktif.
- Dua kartu ringkasan: energi hari ini dan estimasi biaya.
- Distribusi daya nyata untuk Lampu, Pompa, dan Smart Hub menggantikan grafik per jam statis.
- Rincian perangkat menampilkan status serta watt saat ini.
- Pull-to-refresh tetap tersedia.

## Tidak Diubah

- Rumus daya nominal di `EnergyUsage`.
- Penyimpanan energi harian, callback refresh, navigasi, dan koneksi ESP32.
- Tidak menambah dependency atau data riwayat palsu.
