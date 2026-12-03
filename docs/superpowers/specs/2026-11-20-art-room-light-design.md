# Desain Lampu Ruang ART

## Tujuan

Menambahkan lampu kelima bernama **ART** ke aplikasi Flutter Smart Space agar pengguna dapat melihat status, menyalakan atau mematikan lampu, mengatur kecerahan, serta melihat kontribusinya pada penggunaan listrik. Firmware ESP32 sudah menyediakan kanal `art` pada endpoint yang sama dengan lampu lain.

## Ruang Lingkup

- Tambahkan ruang `art` ke model status sensor Flutter.
- Tambahkan `art` sebagai ruang yang valid pada layanan kontrol ESP32.
- Tambahkan kartu ART setelah kartu Depan di grid Perangkat.
- Pertahankan Pompa sebagai kartu terakhir.
- Tambahkan filter ART pada baris filter ruangan.
- Tambahkan halaman detail ART memakai halaman detail lampu yang sudah ada.
- Sertakan ART dalam tombol nyalakan atau matikan semua lampu.
- Sertakan ART dalam jumlah perangkat aktif dan perhitungan penggunaan listrik.
- Buat aset gambar lampu dekoratif baru yang transparan dan konsisten dengan aset perangkat saat ini.

## Desain Antarmuka

Kartu ART mengikuti komponen kartu lampu yang sudah digunakan agar konsisten dengan desain maroon dan ivory. Kartu menampilkan:

- Nama `ART`.
- Status `Menyala` atau `Mati`.
- Gambar lampu dekoratif khusus ART.
- Sakelar on/off.
- Persentase kecerahan.

Urutan grid menjadi: Tengah, Kamar, Dapur, Depan, ART, lalu Pompa. Dengan grid dua kolom, ART dan Pompa menempati baris terakhir tanpa menambah ruang kosong buatan.

Filter ART menggunakan ikon palet untuk membedakannya dari ruang lain. Halaman detail memakai judul `Lampu ART`, sakelar, dan penggeser kecerahan yang sama dengan lampu lain.

## Integrasi ESP32

Flutter menggunakan kontrak firmware berikut:

- Membaca status dari `GET /sensor` melalui properti JSON `"art": 0` atau `"art": 1`.
- Mengontrol lampu melalui `GET /lampu?ruang=art&status=0|1&bright=10..100`.
- Perintah `ruang=semua` tetap ditangani firmware dan sudah mencakup ART.

ART menggunakan status normal active-high pada level aplikasi. Pembalikan khusus lampu Kamar tidak diterapkan pada ART.

## Model dan Aliran Data

`HomeShell` menambahkan satu `RoomLight` dengan ID `art`, nama `ART`, ikon palet, kondisi awal mati, dan kecerahan awal 80%. Polling sensor memperbarui kartu ART menggunakan `SensorSnapshot.lightStates['art']`. Interaksi sakelar dan halaman detail tetap melewati `Esp32Service.setLight`, sehingga penanganan sukses dan kegagalan sama dengan perangkat lain.

Karena perhitungan listrik memproses seluruh daftar `rooms`, penambahan ART otomatis menambah daya lampu sesuai status dan tingkat kecerahannya. Jumlah perangkat aktif juga otomatis memasukkan ART.

## Penanganan Kesalahan

- Jika properti `art` tidak ada pada respons lama ESP32, status ART menggunakan nilai aman `false`.
- Jika request kontrol gagal, UI mengembalikan status sebelumnya dan menampilkan pesan kegagalan yang sudah digunakan aplikasi.
- Kontrol ART dinonaktifkan saat hub tidak terhubung, sama seperti kartu perangkat lain.

## Pengujian

- Uji parsing `"art": 1` menjadi status ART aktif.
- Uji bahwa `art` diterima sebagai ruang valid oleh layanan ESP32.
- Uji widget memastikan kartu ART tampil pada halaman kontrol.
- Jalankan `flutter analyze`.
- Jalankan unit/widget test yang relevan jika lingkungan mengizinkan socket test Flutter.
- Uji manual pada HP: hidup, mati, brightness, polling status, semua lampu, dan pembaruan penggunaan listrik.

## Batasan

- Tidak mengubah firmware ESP32 karena kanal ART sudah tersedia pada kode yang diberikan.
- Tidak merombak desain kartu perangkat lain.
- Tidak mengubah aturan pembalikan status khusus Kamar.
