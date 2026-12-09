# F9. Anggaran per kategori

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) atau superpowers:executing-plans untuk mengeksekusi plan ini task-by-task. Langkah memakai checkbox (- [ ]).

**Fase:** V1.1
**Plan fase:** [2026-12-09-pencatat-keuangan-llm-v1.1.md](../../2026-12-09-pencatat-keuangan-llm-v1.1.md)
**TODO:** [docs/todos/v1.1.md](../../../../todos/v1.1.md)
**PRD:** [PRD-pencatat-keuangan-llm.md](../../../../../PRD-pencatat-keuangan-llm.md)

**Status:** ⬜ Belum mulai

---

> **Urutan kerja:** FE dulu (task yang menyentuh `app/`, pakai mock/fake), lalu BE (migrasi/Edge Function di `supabase/`), lalu Validasi + DoD. Jangan mulai BE sebelum FE bisa dipakai dengan data mock.
> **Gate:** jangan lanjut ke fitur berikutnya sebelum semua checkbox di TODO fitur dan checklist verifikasi selesai.

**Depends on:** F5, Task V11.0.

**Estimasi:** 2.5 dev-days.

## Task F9.1: Model dan query anggaran

**Files:**
- Create: `app/lib/core/db/tables/budgets.dart`
- Create: `app/lib/core/db/daos/budget_dao.dart`
- Create: `app/lib/features/budget/budget_queries.dart`
- Create: `app/test/features/budget/budget_queries_test.dart`

**Interfaces:**
- Produces:
```dart
class BudgetProgress {
  final String categoryId;
  final String categoryName;
  final int limit;
  final int spent;
  final double ratio;
}
List<BudgetProgress> loadBudgetProgress(DateTime month);
```

- [ ] **Step 1: Tulis test**

Test: limit 500000, spent 400000 → ratio 0.8; transaksi kategori lain tidak dihitung; transaksi soft-deleted tidak dihitung; bulan berbeda tidak tercampur; kategori tanpa budget tidak muncul.

- [ ] **Step 2: Implementasi query lokal**

`sum(amount) where category_id = ? and kind='expense' and occurred_at in month and deleted_at is null`. Gabungkan dengan tabel `budgets` bulan tersebut.

- [ ] **Step 3: Sinkronisasi**

Pull `budgets` dengan `updated_at > last_sync`; push perubahan dengan `upsert` `(user_id, category_id, month)`. `month` disimpan sebagai tanggal 1.

- [ ] **Step 4: Verifikasi**

```bash
cd app && flutter test test/features/budget
```

- [ ] **Step 5: Commit**

```bash
git add app/lib/core/db app/lib/features/budget app/test/features/budget
git commit -m "feat: add budget model and local progress queries"
```

## Task F9.2: Layar Anggaran

**Files:**
- Create: `app/lib/features/budget/budget_screen.dart`
- Create: `app/lib/features/budget/budget_editor_sheet.dart`
- Create: `app/lib/features/budget/budget_controller.dart`
- Modify: `app/lib/features/shell/main_shell.dart`
- Create: `app/test/features/budget/budget_screen_test.dart`

- [ ] **Step 1: Tulis test UI**

Test: tab Anggaran muncul; tambah budget; edit; hapus; progres berubah setelah transaksi baru; bulan kosong menampilkan empty state; nominal 0 ditolak.

- [ ] **Step 2: Implementasi UI**

Header bulan + total limit vs terpakai. Daftar kartu per kategori dengan progress bar. Warna: hijau <80%, oranye 80–99%, merah ≥100%. Tombol "+" membuka editor kategori + nominal. Swipe untuk hapus dengan undo.

- [ ] **Step 3: Verifikasi**

```bash
cd app && flutter test test/features/budget/budget_screen_test.dart
```

- [ ] **Step 4: Commit**

```bash
git add app/lib/features/budget app/lib/features/shell app/test/features/budget
git commit -m "feat: add budget screen and editor"
```

## Task F9.3: Banner peringatan 80% dan 100%

**Files:**
- Create: `app/lib/core/db/tables/budget_alerts.dart`
- Create: `app/lib/features/budget/budget_alert_controller.dart`
- Modify: `app/lib/features/capture/capture_screen.dart`
- Create: `app/test/features/budget/budget_alert_test.dart`

- [ ] **Step 1: Tulis test**

Test: transaksi yang membuat ratio melewati 80% memunculkan banner sekali; transaksi berikutnya tidak mengulang banner 80% di bulan yang sama; melewati 100% memunculkan banner 100%; bulan baru mengizinkan banner lagi; banner tidak muncul untuk kategori tanpa budget.

- [ ] **Step 2: Implementasi**

Tabel lokal `budget_alerts (user_id, category_id, month, threshold)`. Setelah insert/update transaksi, evaluasi budget terkait. Tampilkan banner di layar Catat, bukan push notification. Copy: "Budget nongkrong tinggal 20%." / "Budget nongkrong sudah habis." Tombol "Lihat" membuka Anggaran.

- [ ] **Step 3: Verifikasi**

```bash
cd app && flutter test test/features/budget/budget_alert_test.dart
```

- [ ] **Step 4: Commit**

```bash
git add app/lib/core/db app/lib/features/budget app/lib/features/capture app/test/features/budget
git commit -m "feat: add budget threshold banners"
```

## DoD F9

- [ ] Progres berubah langsung saat transaksi disimpan.
- [ ] Banner 80%/100% muncul sekali per bulan.
- [ ] Budget bisa diedit/dihapus.
- [ ] Data tersinkron lintas perangkat.

---


