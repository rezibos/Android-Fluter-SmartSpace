# Light Detail Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Membangun ulang halaman detail lampu dengan gambar per ruangan dan visual hidup/mati seperti referensi.

**Architecture:** Pertahankan state lokal `isOn` dan `brightness` pada `LightDetailScreen`. Tambahkan pemetaan aset murni serta painter kurva lokal; semua kontrol tetap meneruskan nilai ke callback lama.

**Tech Stack:** Flutter, Dart, Material widgets, CustomPainter, flutter_test

**Spec:** `docs/superpowers/specs/2026-12-04-light-detail-redesign.md`

## Global Constraints

- Tidak menambah dependency atau fitur jadwal.
- Jangan mengubah koneksi, endpoint, atau pemetaan ESP32.
- Gunakan seluruh aset lampu yang sudah ada di `assets/devices/`.
- Layout harus aman pada layar ponsel pendek melalui scrolling.

## Review Focus

- Setiap ID ruangan mendapatkan aset yang benar.
- Toggle hanya mengirim satu perubahan dan memperbarui visual lokal.
- Slider nonaktif saat lampu mati dan mengirim nilai akhir saat aktif.
- Gambar mati tetap terlihat tetapi redup dan desaturasi.
- Teks besar tidak menyebabkan overflow.

---

### Task 1: Pemetaan aset dan kontrak kontrol

**Files:**
- Modify: `lib/screens/detail_screens.dart`
- Create: `test/screens/light_detail_screen_test.dart`

- [ ] Tulis pengujian gagal untuk pemetaan lima aset, toggle, dan callback slider.
- [ ] Implementasikan `lightAssetForRoom(String roomId)` dan pertahankan callback lama.
- [ ] Jalankan analisis dan pengujian target.

### Task 2: Layout Smart Light dan status gambar

**Files:**
- Modify: `lib/screens/detail_screens.dart`
- Modify: `test/screens/light_detail_screen_test.dart`

- [ ] Tambahkan pengujian struktur untuk gambar ruangan, persentase, dan tidak adanya tombol redundan.
- [ ] Bangun layout responsif, visual hidup/mati, kurva, dan slider intensitas.
- [ ] Format, analisis seluruh `lib test`, dan jalankan pengujian yang tersedia.
