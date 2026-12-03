# Electricity Dashboard Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Mengganti halaman Listrik dengan dashboard berdasarkan data energi nyata.

**Architecture:** `HomeShell` meneruskan `EnergyUsage` yang sudah dihitung ke `ElectricityScreen`. Layar menghitung distribusi lampu, pompa, dan standby dari kondisi perangkat, tanpa grafik statis.

**Tech Stack:** Flutter, Dart, Material widgets, flutter_test

**Spec:** `docs/superpowers/specs/2026-12-04-electricity-dashboard-redesign.md`

## Global Constraints

- Jangan menambah dependency.
- Jangan menampilkan data per jam yang tidak tersimpan.
- Pertahankan pull-to-refresh dan rumus energi yang ada.

### Task 1: Kontrak data dan pengujian

- Uji bahwa layar menampilkan data EnergyUsage dan tidak menampilkan Grafik Per Jam.
- Teruskan EnergyUsage dari HomeShell.

### Task 2: Dashboard dan distribusi daya

- Bangun hero, kartu ringkasan, distribusi daya, dan rincian perangkat.
- Format dan jalankan analisis seluruh proyek.
