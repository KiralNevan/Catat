# F14. Ekspor data

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) atau superpowers:executing-plans untuk mengeksekusi plan ini task-by-task. Langkah memakai checkbox (- [ ]).

**Fase:** V1.2
**Plan fase:** [2026-12-09-pencatat-keuangan-llm-v1.2.md](../../2026-12-09-pencatat-keuangan-llm-v1.2.md)
**TODO:** [docs/todos/v1.2.md](../../../../todos/v1.2.md)
**PRD:** [PRD-pencatat-keuangan-llm.md](../../../../../PRD-pencatat-keuangan-llm.md)

**Status:** ⬜ Belum mulai

---

> **Urutan kerja:** FE dulu (task yang menyentuh `app/`, pakai mock/fake), lalu BE (migrasi/Edge Function di `supabase/`), lalu Validasi + DoD. Jangan mulai BE sebelum FE bisa dipakai dengan data mock.
> **Gate:** jangan lanjut ke fitur berikutnya sebelum semua checkbox di TODO fitur dan checklist verifikasi selesai.

**Depends on:** F4, F5.

**Estimasi:** 2 dev-days.

## Task F14.1: Ekspor CSV

**Files:**
- Create: `app/lib/features/export/csv_exporter.dart`
- Create: `app/lib/features/export/export_screen.dart`
- Create: `app/test/features/export/csv_exporter_test.dart`

**Interfaces:**
- Produces `Future<File> exportCsv(DateTime from, DateTime to)`.

- [ ] **Step 1: Tulis test**

Test: header benar; nominal integer; tanggal format `YYYY-MM-DD`; kategori/dompet null jadi string kosong; sel berisi koma/quote/newline di-escape; sel diawali `=`, `+`, `-`, `@` diberi awalan `'`; UTF-8 BOM ada; file bernama `catat-export-YYYYMMDD-HHMM.csv`.

- [ ] **Step 2: Implementasi**

Kolom: `tanggal,waktu,jenis,nominal,kategori,dompet,catatan,status,sumber`. Gunakan `csv` package dengan `eol: '\r\n'`. Sanitasi formula sebelum menulis. Tulis ke direktori cache/share. Jangan pernah mengunggah file ke server.

- [ ] **Step 3: Verifikasi**

```bash
cd app && flutter test test/features/export/csv_exporter_test.dart
```

- [ ] **Step 4: Commit**

```bash
git add app/lib/features/export app/test/features/export
git commit -m "feat: add safe CSV export"
```

## Task F14.2: PDF ringkasan dan share sheet

**Files:**
- Create: `app/lib/features/export/pdf_exporter.dart`
- Modify: `app/lib/features/export/export_screen.dart`
- Create: `app/test/features/export/pdf_exporter_test.dart`

- [ ] **Step 1: Tulis test**

Test: PDF berisi total pemasukan/pengeluaran/sisa, tabel kategori, rentang tanggal; tidak berisi token/data sensitif; file bisa dibuka; ukuran wajar.

- [ ] **Step 2: Implementasi**

`pdf` package, halaman A4, font default. Ringkasan saja (bukan semua transaksi) untuk PDF; CSV untuk data lengkap. Share memakai `share_plus` dengan MIME `text/csv` / `application/pdf`. Tampilkan peringatan privasi "File ini berisi data keuanganmu."

- [ ] **Step 3: Verifikasi manual**

- [ ] CSV terbuka di Excel dan Google Sheets tanpa eksekusi rumus.
- [ ] PDF terbaca dan total benar.
- [ ] Share sheet muncul di Android.

- [ ] **Step 4: Commit**

```bash
git add app/lib/features/export app/test/features/export
git commit -m "feat: add PDF summary and share sheet"
```

## DoD F14

- [ ] CSV terbuka benar di Excel/Sheets tanpa eksekusi rumus.
- [ ] PDF ringkasan benar.
- [ ] File tidak pernah diunggah ke server.
- [ ] Peringatan privasi tampil.
- [ ] Premium gate jelas.

---


