# Control Header and Actions Polish Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Memperbarui sapaan berbasis waktu, menghapus toggle Kondisi Rumah, dan mengganti menu aksi lampu dengan bottom sheet yang konsisten.

**Architecture:** Pertahankan `ControlScreen` sebagai pemilik presentasi dan callback perangkat. Pisahkan pemetaan jam menjadi fungsi murni yang dapat diuji, lalu gunakan bottom sheet lokal yang meneruskan pilihan ke callback `onAllLights` yang sudah ada.

**Tech Stack:** Flutter, Dart, Material widgets, flutter_test

**Spec:** `docs/superpowers/specs/2026-12-04-control-header-actions-polish-design.md`

## Global Constraints

- Jangan mengubah endpoint, state, callback, atau pemetaan ESP32.
- Jangan menambah dependency.
- Gunakan waktu lokal perangkat melalui `DateTime.now()` pada runtime.
- Pertahankan aksi perangkat tidak tersedia ketika hub terputus.

## Review Focus

- Batas jam 10/11, 14/15, dan 18/19 menghasilkan periode yang tepat.
- Jam 0 dan 23 tetap menghasilkan sapaan valid.
- Bottom sheet meneruskan nilai `true` dan `false` tepat satu kali ke `onAllLights`.
- Bottom sheet tidak dapat dibuka ketika `connected == false`.
- Penghapusan toggle tidak menghilangkan informasi Kondisi Rumah lainnya.

---

### Task 1: Sapaan berbasis waktu

**Files:**
- Modify: `lib/screens/control_screen.dart`
- Create: `test/screens/control_screen_test.dart`

**Interfaces:**
- Consumes: jam lokal integer 0-23.
- Produces: `greetingForHour(int hour) -> String` dan label header uppercase.

- [ ] **Step 1: Tulis pengujian gagal untuk keempat periode dan seluruh batas jam.**
- [ ] **Step 2: Jalankan `flutter test test/screens/control_screen_test.dart` dan pastikan gagal karena fungsi belum tersedia.**
- [ ] **Step 3: Implementasikan `greetingForHour(int hour)` dan gunakan hasilnya pada header dengan format `SELAMAT <PERIODE>, WILLY`.**
- [ ] **Step 4: Jalankan pengujian yang sama dan pastikan lulus.**

### Task 2: Kondisi Rumah dan bottom sheet aksi

**Files:**
- Modify: `lib/screens/control_screen.dart`
- Modify: `test/screens/control_screen_test.dart`

**Interfaces:**
- Consumes: `connected` dan `ValueChanged<bool> onAllLights` yang sudah ada.
- Produces: bottom sheet aksi yang mengirim `true` untuk nyalakan dan `false` untuk matikan.

- [ ] **Step 1: Tambahkan pengujian gagal bahwa toggle Kondisi Rumah tidak dirender, bottom sheet terbuka dari tombol Perangkat, dan kedua aksi mengirim nilai yang tepat.**
- [ ] **Step 2: Jalankan pengujian target dan pastikan gagal pada UI lama.**
- [ ] **Step 3: Hapus `SpaceToggle` dari header Kondisi Rumah dan ganti `PopupMenuButton` dengan tombol yang membuka `showModalBottomSheet`.**
- [ ] **Step 4: Terapkan radius, warna, tipografi, ikon, semantic label, dan area tekan minimal 48 px memakai token tema yang ada.**
- [ ] **Step 5: Jalankan pengujian target dan pastikan lulus.**

### Task 3: Verifikasi regresi dan kualitas diff

**Files:**
- Verify: `lib/screens/control_screen.dart`
- Verify: `test/screens/control_screen_test.dart`

**Interfaces:**
- Consumes: hasil Task 1 dan Task 2.
- Produces: bukti analisis, test, dan diff bersih.

- [ ] **Step 1: Jalankan formatter pada dua file Dart yang berubah.**
- [ ] **Step 2: Jalankan `flutter analyze lib test`.**
- [ ] **Step 3: Jalankan seluruh `flutter test`.**
- [ ] **Step 4: Jalankan `git diff --check` bila metadata Git tersedia; jika tidak, laporkan keterbatasannya.**
- [ ] **Step 5: Periksa hasil render pada ukuran ponsel yang tersedia; jika emulator tidak tersedia, tandai pemeriksaan visual sebagai NOT VERIFIED.**
