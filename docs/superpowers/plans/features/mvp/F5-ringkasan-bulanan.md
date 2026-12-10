# F5. Ringkasan bulanan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) atau superpowers:executing-plans untuk mengeksekusi plan ini task-by-task. Langkah memakai checkbox (- [ ]).

**Fase:** MVP
**Plan fase:** [2026-12-09-pencatat-keuangan-llm-mvp.md](../../2026-12-09-pencatat-keuangan-llm-mvp.md)
**TODO:** [docs/todos/mvp.md](../../../../todos/mvp.md)
**PRD:** [PRD-pencatat-keuangan-llm.md](../../../../../PRD-pencatat-keuangan-llm.md)

**Status:** ✅ Selesai (otomatis PASS; build/HP digabung saat build berikutnya)

---

> **Urutan kerja:** FE dulu (task yang menyentuh `app/`, pakai mock/fake), lalu BE (migrasi/Edge Function di `supabase/`), lalu Validasi + DoD. Jangan mulai BE sebelum FE bisa dipakai dengan data mock.
> **Gate:** jangan lanjut ke fitur berikutnya sebelum semua checkbox di TODO fitur dan checklist verifikasi selesai.

**Depends on:** F4.`n`n> Catatan implementasi: bar kategori memakai `LinearProgressIndicator` horizontal, bukan `fl_chart`; batas bulan memakai paket `timezone` (IANA).

**Estimasi:** 2 dev-days.

## Task F5.1: Query ringkasan dan pemilih bulan

**Files:**
- Create: `app/lib/features/summary/summary_screen.dart`
- Create: `app/lib/features/summary/summary_controller.dart`
- Create: `app/lib/features/summary/summary_queries.dart`
- Create: `app/test/features/summary/summary_queries_test.dart`

**Interfaces:**
- Produces:
```dart
class MonthlySummary {
  final int income;
  final int expense;
  final int balance;
  final Map<String, int> byCategory;
  final List<TopExpense> topExpenses;
}
MonthlySummary loadSummary(DateTime month, {int? paydayDay});
```

- [x] **Step 1: Tulis test**

Test: pemasukan/pengeluaran/sisa benar; kategori terurut; top 5 benar; bulan kosong → nol; transaksi di luar bulan tidak ikut; `paydayDay=25` memakai 25 bulan ini sampai 24 bulan depan.

- [x] **Step 2: Implementasi query lokal**

Semua dari SQLite. Gunakan `DateTime` lokal untuk batas bulan, konversi ke UTC saat query. `paydayDay` menggeser awal periode; jika null, awal bulan kalender.

- [x] **Step 3: Implementasi UI**

Kartu total pemasukan, pengeluaran, sisa. Pemilih bulan (`showDatePicker` mode bulan/tahun atau custom picker). Grafik batang horizontal per kategori dengan `fl_chart`. Daftar 5 pengeluaran terbesar. Empty state "Belum ada catatan bulan ini".

- [x] **Step 4: Verifikasi**

```bash
cd app && flutter test test/features/summary
```

- [x] **Step 5: Commit**

```bash
git add app/lib/features/summary app/test/features/summary
git commit -m "feat: add monthly summary with local aggregation"
```

## Task F5.2: Konsistensi angka dan timezone

**Files:**
- Create: `app/test/features/summary/summary_consistency_test.dart`
- Modify: `app/lib/features/summary/summary_controller.dart`

- [x] **Step 1: Tulis test properti**

Test: untuk 100 transaksi acak, `summary.expense == sum(cards.expense)`; transaksi pukul 23.59 WIB masuk hari/bulan yang benar; transaksi 00.01 WIB tidak masuk bulan sebelumnya.

- [x] **Step 2: Implementasi**

Buat helper `DateRange monthRange(DateTime now, String timezone, int? paydayDay)` yang diuji sendiri. Jangan memakai `DateTime.now()` langsung di widget; inject clock.

- [x] **Step 3: Verifikasi**

```bash
cd app && flutter test test/features/summary
```

- [x] **Step 4: Commit**

```bash
git add app/lib/features/summary app/test/features/summary
git commit -m "test: enforce summary totals and timezone boundaries"
```

## DoD F5

- [x] Total ringkasan = jumlah kartu pada periode sama.
- [x] Bekerja offline.
- [x] Pemilih bulan dan top 5 benar.
- [x] Timezone dan tanggal gajian dihormati.

---


