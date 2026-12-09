# F10. Transaksi berulang

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) atau superpowers:executing-plans untuk mengeksekusi plan ini task-by-task. Langkah memakai checkbox (- [ ]).

**Fase:** V1.1
**Plan fase:** [2026-12-09-pencatat-keuangan-llm-v1.1.md](../../2026-12-09-pencatat-keuangan-llm-v1.1.md)
**TODO:** [docs/todos/v1.1.md](../../../../todos/v1.1.md)
**PRD:** [PRD-pencatat-keuangan-llm.md](../../../../../PRD-pencatat-keuangan-llm.md)

**Status:** ⬜ Belum mulai

---

> **Urutan kerja:** FE dulu (task yang menyentuh `app/`, pakai mock/fake), lalu BE (migrasi/Edge Function di `supabase/`), lalu Validasi + DoD. Jangan mulai BE sebelum FE bisa dipakai dengan data mock.
> **Gate:** jangan lanjut ke fitur berikutnya sebelum semua checkbox di TODO fitur dan checklist verifikasi selesai.

**Depends on:** F1, F4, Task V11.0.

**Estimasi:** 3 dev-days.

## Task F10.1: Model aturan dan generator

**Files:**
- Create: `app/lib/core/db/tables/recurring_rules.dart`
- Create: `app/lib/core/db/daos/recurring_dao.dart`
- Create: `app/lib/features/recurring/recurring_generator.dart`
- Create: `app/test/features/recurring/recurring_generator_test.dart`

**Interfaces:**
- Produces:
```dart
class RecurringGenerator {
  Future<List<Transaction>> generateDue({
    required DateTime now,
    required List<RecurringRule> rules,
    required List<Transaction> existing,
  });
}
```

- [ ] **Step 1: Tulis test**

Test:
1. Aturan bulanan mulai 1 Jan, app dibuka 1 Mar → 2 transaksi (1 Feb, 1 Mar), bukan 0/4.
2. Aturan mingguan mulai Senin, dibuka 3 minggu kemudian → 3 transaksi.
3. Aturan bulanan tanggal 31 → Februari memakai 28/29, April memakai 30.
4. Aturan nonaktif tidak menghasilkan transaksi.
5. Aturan yang dihapus tidak menghasilkan transaksi.
6. Transaksi yang sudah ada tidak diduplikasi.
7. Zona waktu Asia/Jakarta: due date tetap tanggal kalender lokal.

- [ ] **Step 2: Implementasi generator**

Iterasi dari `start_date` sampai `now`, buat due date sesuai freq. Untuk monthly, clamp ke akhir bulan. Untuk weekly, tambah 7 hari. Lewati due date yang sudah ada di `existing` atau `recurring_due_date`. Hasilkan maksimal 60 transaksi per pemanggilan (cegah loop).

- [ ] **Step 3: Idempotensi client_id**

Gunakan UUID v5 dengan namespace tetap + `"$ruleId:$dueDate"`; `item_index=0`; `source='recurring'`. Server unique index `(recurring_rule_id, recurring_due_date)` menjadi jaring pengaman.

- [ ] **Step 4: Verifikasi**

```bash
cd app && flutter test test/features/recurring/recurring_generator_test.dart
```

- [ ] **Step 5: Commit**

```bash
git add app/lib/core/db app/lib/features/recurring app/test/features/recurring
git commit -m "feat: add recurring transaction generator with catch-up"
```

## Task F10.2: Layar aturan berulang

**Files:**
- Create: `app/lib/features/recurring/recurring_screen.dart`
- Create: `app/lib/features/recurring/recurring_editor_sheet.dart`
- Create: `app/lib/features/recurring/recurring_controller.dart`
- Modify: `app/lib/features/settings/settings_screen.dart`
- Create: `app/test/features/recurring/recurring_screen_test.dart`

- [ ] **Step 1: Tulis test UI**

Test: buat aturan bulanan; edit nominal; pause; hapus; transaksi otomatis ditandai "otomatis"; transaksi otomatis bisa diedit seperti biasa.

- [ ] **Step 2: Implementasi**

Form: jenis, nominal, kategori, dompet, catatan, frekuensi, tanggal mulai. Daftar aturan dengan status aktif/pause. Saat app dibuka, jalankan generator sebelum render daftar transaksi. Tampilkan banner "2 transaksi otomatis ditambahkan" dengan aksi lihat.

- [ ] **Step 3: Verifikasi**

```bash
cd app && flutter test test/features/recurring
```

- [ ] **Step 4: Commit**

```bash
git add app/lib/features/recurring app/lib/features/settings app/test/features/recurring
git commit -m "feat: add recurring rules UI"
```

## Task F10.3: Sinkronisasi dan konflik

**Files:**
- Modify: `app/lib/core/sync/sync_engine.dart`
- Create: `app/test/features/recurring/recurring_sync_test.dart`

- [ ] **Step 1: Tulis test**

Test: dua perangkat membuka app bersamaan → hanya satu transaksi per due date; edit nominal aturan tidak mengubah transaksi lama; hapus aturan tidak menghapus transaksi lama.

- [ ] **Step 2: Implementasi**

Push transaksi dengan `recurring_rule_id`/`recurring_due_date`; server unique index menolak duplikat. Klien menangani error 409 dengan select existing. Aturan disinkronkan seperti tabel lain.

- [ ] **Step 3: Verifikasi**

```bash
cd app && flutter test test/features/recurring
```

- [ ] **Step 4: Commit**

```bash
git add app/lib/core/sync app/test/features/recurring
git commit -m "feat: sync recurring rules and prevent duplicates"
```

## DoD F10

- [ ] App tidak dibuka 2 bulan → 2 transaksi, bukan 0/4.
- [ ] Tanggal 31 dan Februari benar.
- [ ] Aturan pause/hapus tidak menghasilkan transaksi baru.
- [ ] Transaksi otomatis bisa diedit/dihapus.

---


