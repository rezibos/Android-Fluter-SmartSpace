# Electricity Calendar Range Polish Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Merapikan penanda rentang Custom pada kalender listrik menjadi pita tipis tersambung dengan endpoint lingkaran yang mudah dipahami.

**Architecture:** Pertahankan logika pemilihan tanggal di `_ElectricityScreenState`, lalu pisahkan visual satu tanggal ke widget privat `_RangeCalendarDay`. Widget tersebut menerima status tanggal dan posisi kolom untuk menggambar pita, endpoint, serta outline hari ini secara deterministik dan mudah diuji.

**Tech Stack:** Flutter, Dart, `flutter_test`, tema `SpaceTheme` yang sudah ada.

**Spec:** `docs/superpowers/specs/2026-12-04-electricity-calendar-range-polish.md`

## Global Constraints

- Blok rentang Custom tidak boleh dihapus; bentuknya diubah menjadi pita horizontal tipis.
- Logika pemilihan tanggal, navigasi bulan, dan perhitungan listrik tidak berubah.
- Tidak menambah package baru.
- Implementasi dilakukan langsung tanpa Git sesuai pilihan pengguna.

## Review Focus

- Rentang satu hari hanya menampilkan satu endpoint tanpa pita yang bocor ke samping.
- Rentang yang melewati batas minggu terputus rapi di Minggu/Senin, lalu berlanjut dengan tinggi yang sama.
- Rentang terbalik dari interaksi pengguna tetap diurutkan oleh logika layar yang ada.
- Tanggal di luar `firstDate`–`lastDate` tetap tidak dapat ditekan dan terlihat redup.
- Grid enam minggu tidak overflow pada lebar layar pengujian.

---

### Task 1: Visual Sel Kalender Rentang

**Files:**
- Modify: `lib/screens/electricity_screen.dart:326`
- Test: `test/screens/electricity_screen_test.dart`

**Interfaces:**
- Consumes: status `enabled`, `inCurrentMonth`, `isToday`, `isStart`, `isEnd`, `inRange`, dan indeks kolom dari `_RangeCalendar`.
- Produces: widget privat `_RangeCalendarDay` dengan `Key` stabil untuk endpoint dan pita agar struktur visual dapat diuji.

- [ ] **Step 1: Tulis widget test yang gagal untuk rentang multi-hari**

Tambahkan test yang membuka sheet `Custom`, memilih dua tanggal yang melintasi satu baris kalender, lalu memastikan ada dua endpoint, pita tanggal tengah, dan teks ringkasan tanggal awal–akhir.

- [ ] **Step 2: Jalankan test terarah untuk memastikan gagal**

Run: `flutter test test/screens/electricity_screen_test.dart`

Expected: FAIL karena key endpoint/pita dan struktur visual baru belum ada. Jika sandbox menolak pembukaan socket test, catat keterbatasan lingkungan dan lanjutkan dengan `flutter analyze` setelah perubahan.

- [ ] **Step 3: Tambahkan `_RangeCalendarDay` di `lib/screens/electricity_screen.dart`**

Gunakan `Stack`: pita setinggi 20 px berada di tengah sel, endpoint berdiameter 34 px berada di atas pita, dan outline hari ini hanya muncul bila bukan endpoint. Pita memanjang ke kiri/kanan berdasarkan status awal, akhir, serta batas kolom Senin/Minggu; radius hanya muncul pada ujung visual segmen.

- [ ] **Step 4: Gunakan widget sel baru dari `_RangeCalendar`**

Pertahankan 42 tanggal dan seluruh callback. Ganti isi `itemBuilder` dengan `_RangeCalendarDay`, kirim `columnIndex: index % 7`, dan ringkaskan grid memakai `mainAxisExtent: 42` agar jarak antarbaris tetap kecil dan konsisten.

- [ ] **Step 5: Tambahkan cakupan test untuk kasus tepi**

Uji rentang satu hari, rentang lintas minggu, tanggal luar bulan yang redup, dan tanggal disabled yang tidak memanggil seleksi. Pastikan semantik/tap target tetap mencakup satu sel penuh meski pitanya tipis.

- [ ] **Step 6: Jalankan verifikasi**

Run: `flutter analyze`

Expected: `No issues found!`

Run: `flutter test test/screens/electricity_screen_test.dart`

Expected: seluruh test PASS, atau kegagalan socket `EPERM` terdokumentasi sebagai batas sandbox tanpa kegagalan analisis kode.

- [ ] **Step 7: Periksa tampilan manual**

Buka `Custom` pada layar Konsumsi Listrik dan pastikan pita tidak menjadi blok penuh, endpoint jelas, pergantian minggu rapi, ringkasan rentang tetap terlihat, dan kalender tidak overflow.
