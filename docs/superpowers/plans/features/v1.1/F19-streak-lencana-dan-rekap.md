# F19. Streak, lencana, dan rekap bagikan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) atau superpowers:executing-plans untuk mengeksekusi plan ini task-by-task. Langkah memakai checkbox (- [ ]).

**Fase:** V1.1
**Plan fase:** [2026-12-09-pencatat-keuangan-llm-v1.1.md](../../2026-12-09-pencatat-keuangan-llm-v1.1.md)
**TODO:** [docs/todos/v1.1.md](../../../../todos/v1.1.md)
**PRD:** [PRD-pencatat-keuangan-llm.md](../../../../../PRD-pencatat-keuangan-llm.md)

**Status:** ⬜ Belum mulai

---

> **Urutan kerja:** FE dulu (task yang menyentuh `app/`, pakai mock/fake), lalu BE (migrasi/Edge Function di `supabase/`), lalu Validasi + DoD. Jangan mulai BE sebelum FE bisa dipakai dengan data mock.
> **Gate:** jangan lanjut ke fitur berikutnya sebelum semua checkbox di TODO fitur dan checklist verifikasi selesai.

**Depends on:** F4, F5.

**Estimasi:** 2.5 dev-days.

## Task F19.1: Streak dengan hari libur mingguan

**Files:**
- Create: `app/lib/core/db/tables/streak_state.dart`
- Create: `app/lib/features/streak/streak_service.dart`
- Create: `app/test/features/streak/streak_test.dart`

**Interfaces:**
- Produces:
```dart
class StreakState {
  final int current;
  final int longest;
  final DateTime? lastCaptureDate;
  final DateTime? graceUsedWeekStart;
}
StreakState updateStreak(StreakState state, DateTime today);
```

- [ ] **Step 1: Tulis test**

Test:
1. Catat hari ini → current 1.
2. Catat besok → 2.
3. Bolos 1 hari, grace belum dipakai minggu ini → streak tetap (current +1).
4. Bolos 2 hari berturut → reset ke 1.
5. Bolos 1 hari lagi di minggu yang sama → reset (grace hanya 1/minggu).
6. Minggu baru → grace tersedia lagi.
7. Catat 2x sehari → tidak menambah streak.

- [ ] **Step 2: Implementasi**

Simpan state lokal di Drift. Minggu dimulai Senin (Asia/Jakarta). Saat capture sukses, panggil `updateStreak`. Jangan menghitung dari transaksi berulang otomatis? Hitung; pengguna tetap punya catatan hari itu.

- [ ] **Step 3: Verifikasi**

```bash
cd app && flutter test test/features/streak/streak_test.dart
```

- [ ] **Step 4: Commit**

```bash
git add app/lib/core/db app/lib/features/streak app/test/features/streak
git commit -m "feat: add weekly-grace streak logic"
```

## Task F19.2: Lencana

**Files:**
- Create: `app/lib/features/streak/badge_service.dart`
- Create: `app/lib/features/streak/badge_screen.dart`
- Create: `app/test/features/streak/badge_test.dart`

- [ ] **Step 1: Tentukan lencana**

`first_capture`, `streak_7`, `streak_30`, `budget_kept` (tidak melewati budget selama 1 bulan), `record_keeper` (100 transaksi). Simpan di tabel lokal `earned_badges (id, earned_at)`.

- [ ] **Step 2: Tulis test**

Test: capture pertama → `first_capture`; streak 7 → `streak_7`; lencana tidak dobel; lencana tampil di profil.

- [ ] **Step 3: Implementasi UI**

Grid lencana dengan ikon sederhana, tanggal diperoleh, dan lencana terkunci menampilkan syarat. Tidak ada notifikasi push untuk lencana; cukup banner in-app.

- [ ] **Step 4: Commit**

```bash
git add app/lib/features/streak app/test/features/streak
git commit -m "feat: add badges and profile grid"
```

## Task F19.3: Kartu rekap yang bisa dibagikan

**Files:**
- Create: `app/lib/features/streak/share_card_screen.dart`
- Create: `app/lib/features/streak/share_card_renderer.dart`
- Create: `app/test/features/streak/share_card_test.dart`

- [ ] **Step 1: Tulis test**

Test: default tidak menampilkan nominal absolut; toggle "tampilkan nominal" menampilkan; kartu memuat kategori teratas, persentase, bulan; render 1080x1920 tanpa overflow; share sheet dipanggil.

- [ ] **Step 2: Implementasi**

`RepaintBoundary` + `toImage(pixelRatio: 3)`. Template: warna tema, judul "Rekap [bulan]", top 3 kategori dengan persentase, streak. Default privasi: nominal disembunyikan. Tombol share memakai `share_plus` dengan file PNG di cache.

- [ ] **Step 3: Verifikasi manual**

- [ ] Kartu terbaca di Instagram Story.
- [ ] Tidak ada data sensitif default.
- [ ] Teks tidak terpotong di font scale 1.3.

- [ ] **Step 4: Commit**

```bash
git add app/lib/features/streak app/test/features/streak
git commit -m "feat: add shareable monthly recap card"
```

## DoD F19

- [ ] Streak tidak putus oleh satu hari libur per minggu.
- [ ] Lencana tidak dobel dan bisa dilihat.
- [ ] Rekap default aman dibagikan.
- [ ] Tidak ada mekanik yang menghukum pengguna.

---


