# F4. Daftar transaksi dan koreksi

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) atau superpowers:executing-plans untuk mengeksekusi plan ini task-by-task. Langkah memakai checkbox (- [ ]).

**Fase:** MVP
**Plan fase:** [2026-12-09-pencatat-keuangan-llm-mvp.md](../../2026-12-09-pencatat-keuangan-llm-mvp.md)
**TODO:** [docs/todos/mvp.md](../../../../todos/mvp.md)
**PRD:** [PRD-pencatat-keuangan-llm.md](../../../../../PRD-pencatat-keuangan-llm.md)

**Status:** ✅ Selesai (otomatis + build + edit di HP PASS; dua perangkat disimulasikan)

---

> **Urutan kerja:** FE dulu (task yang menyentuh `app/`, pakai mock/fake), lalu BE (migrasi/Edge Function di `supabase/`), lalu Validasi + DoD. Jangan mulai BE sebelum FE bisa dipakai dengan data mock.
> **Gate:** jangan lanjut ke fitur berikutnya sebelum semua checkbox di TODO fitur dan checklist verifikasi selesai.

**Depends on:** F1, Task 0.5.

**Estimasi:** 3 dev-days.

## Task F4.1: Daftar per hari

**Files:**
- Create: `app/lib/features/transactions/transaction_list_screen.dart`
- Create: `app/lib/features/transactions/transaction_list_controller.dart`
- Create: `app/lib/features/transactions/widgets/transaction_card.dart`
- Create: `app/test/features/transactions/transaction_list_test.dart`

- [x] **Step 1: Tulis test**

Test: transaksi dikelompokkan per hari; total harian benar; transaksi soft-deleted tidak tampil; urutan terbaru di atas; 200 item tidak error.

- [x] **Step 2: Implementasi**

`ListView.builder` + header hari. Format tanggal `EEEE, d MMMM` dengan `intl` locale `id_ID`. Total harian di header. Kartu menampilkan nominal, kategori, jam, note, status.

- [x] **Step 3: Verifikasi**

```bash
cd app && flutter test test/features/transactions/transaction_list_test.dart
```

- [x] **Step 4: Commit**

```bash
git add app/lib/features/transactions app/test/features/transactions
git commit -m "feat: add grouped transaction list"
```

## Task F4.2: Edit, hapus, dan undo

**Files:**
- Create: `app/lib/features/transactions/transaction_detail_sheet.dart`
- Create: `app/lib/features/transactions/undo_controller.dart`
- Create: `app/test/features/transactions/transaction_edit_test.dart`

- [x] **Step 1: Tulis test**

Test: ubah nominal/kategori/tanggal/dompet → tersimpan; validasi nominal >0; hapus → hilang dari daftar; tombol "Urungkan" 5 detik mengembalikan; setelah 5 detik tidak bisa undo; "Urungkan semua" untuk satu `client_id`.

- [x] **Step 2: Implementasi**

Sheet memakai form dengan `TextFormField` nominal (format ribuan), dropdown kategori/dompet, date picker. Simpan lokal dulu, set `updated_at = now()`, lalu push ke Supabase. Hapus = set `deleted_at`; undo = set null.

- [x] **Step 3: Implementasi undo batch**

Simpan `client_id` yang dihapus di `UndoController`; "Urungkan semua" mengembalikan semua baris dengan `client_id` itu. Timer 5 detik; jika app ditutup, undo hilang (soft delete tetap ada sampai sync).

- [x] **Step 4: Verifikasi**

```bash
cd app && flutter test test/features/transactions/transaction_edit_test.dart
```

- [x] **Step 5: Commit**

```bash
git add app/lib/features/transactions app/test/features/transactions
git commit -m "feat: add transaction edit, delete, and undo"
```

## Task F4.3: Sinkronisasi edit dan soft delete

**Files:**
- Modify: `app/lib/core/sync/sync_engine.dart`
- Modify: `app/lib/core/db/daos/transaction_dao.dart`
- Create: `app/test/core/sync/edit_conflict_test.dart`

- [x] **Step 1: Tulis test konflik**

Test: dua perangkat mengedit transaksi yang sama; `updated_at` terbaru menang; soft delete dari perangkat A menghapus di perangkat B setelah pull.

- [x] **Step 2: Implementasi**

Push edit memakai `upsert` dengan `id` dan `updated_at`; server trigger `set_updated_at` menimpa. Pull membandingkan `updated_at`. Jangan menghapus baris lokal yang masih `pending`.

- [x] **Step 3: Verifikasi**

```bash
cd app && flutter test test/core/sync/edit_conflict_test.dart
```

- [x] **Step 4: Commit**

```bash
git add app/lib/core/sync app/lib/core/db app/test/core/sync
git commit -m "feat: sync transaction edits and soft deletes"
```

## DoD F4

- [x] Perubahan muncul di perangkat lain setelah sinkronisasi.
- [x] Transaksi terhapus tidak muncul di ringkasan.
- [x] Undo 5 detik dan undo semua berfungsi.
- [x] Validasi nominal ada di UI dan database.

---


