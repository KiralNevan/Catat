# F16. Target tabungan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) atau superpowers:executing-plans untuk mengeksekusi plan ini task-by-task. Langkah memakai checkbox (- [ ]).

**Fase:** V1.2
**Plan fase:** [2026-12-09-pencatat-keuangan-llm-v1.2.md](../../2026-12-09-pencatat-keuangan-llm-v1.2.md)
**TODO:** [docs/todos/v1.2.md](../../../../todos/v1.2.md)
**PRD:** [PRD-pencatat-keuangan-llm.md](../../../../../PRD-pencatat-keuangan-llm.md)

**Status:** ⬜ Belum mulai

---

> **Urutan kerja:** FE dulu (task yang menyentuh `app/`, pakai mock/fake), lalu BE (migrasi/Edge Function di `supabase/`), lalu Validasi + DoD. Jangan mulai BE sebelum FE bisa dipakai dengan data mock.
> **Gate:** jangan lanjut ke fitur berikutnya sebelum semua checkbox di TODO fitur dan checklist verifikasi selesai.

**Depends on:** F4, Task V12.0.

**Estimasi:** 2.5 dev-days.

## Task F16.1: Model goal dan progres

**Files:**
- Create: `app/lib/core/db/tables/goals.dart`
- Create: `app/lib/core/db/daos/goal_dao.dart`
- Create: `app/lib/features/goals/goal_queries.dart`
- Create: `app/test/features/goals/goal_queries_test.dart`

**Interfaces:**
- Produces:
```dart
class GoalProgress {
  final Goal goal;
  final int saved;
  final double ratio;
  final int? weeklySuggestion;
}
List<GoalProgress> loadGoals();
```

- [ ] **Step 1: Tulis test**

Test: saved = sum transaksi `goal_id` non-deleted dengan `kind='expense'`; transaksi tanpa goal dan transaksi income tidak dihitung; hapus transaksi mengurangi progres; target 6.000.000, saved 1.000.000, due 10 minggu → saran 500.000/minggu; due lewat → saran null + copy "target lewat"; tanpa due date → saran null.

- [ ] **Step 2: Implementasi**

Query lokal: `sum(amount) where goal_id = ? and kind = 'expense' and deleted_at is null`. `weeklySuggestion = ceil((target - saved) / max(weeksRemaining, 1))`; jika saved ≥ target, 0; jika due date sudah lewat, null. Jangan menjanjikan bunga/investasi.

- [ ] **Step 3: Verifikasi**

```bash
cd app && flutter test test/features/goals/goal_queries_test.dart
```

- [ ] **Step 4: Commit**

```bash
git add app/lib/core/db app/lib/features/goals app/test/features/goals
git commit -m "feat: add savings goal progress queries"
```

## Task F16.2: UI goal dan penautan transaksi

**Files:**
- Create: `app/lib/features/goals/goal_screen.dart`
- Create: `app/lib/features/goals/goal_editor_sheet.dart`
- Create: `app/lib/features/goals/goal_controller.dart`
- Modify: `app/lib/features/transactions/transaction_detail_sheet.dart`
- Modify: `app/lib/features/shell/main_shell.dart`
- Create: `app/test/features/goals/goal_screen_test.dart`

- [ ] **Step 1: Tulis test**

Test: buat goal; edit; hapus; progres berubah saat transaksi ditautkan; transaksi bisa dilepas dari goal; ring progress benar; target 0 ditolak; nama >60 ditolak.

- [ ] **Step 2: Implementasi**

Tab **Target** di Profil (bukan bottom nav) atau kartu di Ringkasan. Form: nama, target, tenggat opsional. Detail goal: progress ring, saved/target, saran mingguan, daftar transaksi terkait, tombol "Tautkan transaksi" (pilih transaksi kategori Tabungan yang belum punya goal). Edit transaksi menampilkan dropdown goal.

- [ ] **Step 3: Sinkronisasi**

`goals` CRUD via Supabase; `transactions.goal_id` ikut sync. Trigger memastikan goal milik user.

- [ ] **Step 4: Verifikasi**

```bash
cd app && flutter test test/features/goals
```

- [ ] **Step 5: Commit**

```bash
git add app/lib/features/goals app/lib/features/transactions app/lib/features/shell app/test/features/goals
git commit -m "feat: add savings goals UI and transaction linking"
```

## DoD F16

- [ ] Progres dari transaksi Tabungan yang ditautkan.
- [ ] Saran mingguan benar saat due date ada.
- [ ] Tidak ada janji bunga/investasi.
- [ ] Goal dan tautan tersinkron.

---


