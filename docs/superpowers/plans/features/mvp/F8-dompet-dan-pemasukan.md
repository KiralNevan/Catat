# F8. Dompet dan pemasukan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) atau superpowers:executing-plans untuk mengeksekusi plan ini task-by-task. Langkah memakai checkbox (- [ ]).

**Fase:** MVP
**Plan fase:** [2026-12-09-pencatat-keuangan-llm-mvp.md](../../2026-12-09-pencatat-keuangan-llm-mvp.md)
**TODO:** [docs/todos/mvp.md](../../../../todos/mvp.md)
**PRD:** [PRD-pencatat-keuangan-llm.md](../../../../../PRD-pencatat-keuangan-llm.md)

**Status:** ✅ Selesai (otomatis + smoke PASS; build/HP digabung saat build berikutnya)

---

> **Urutan kerja:** FE dulu (task yang menyentuh `app/`, pakai mock/fake), lalu BE (migrasi/Edge Function di `supabase/`), lalu Validasi + DoD. Jangan mulai BE sebelum FE bisa dipakai dengan data mock.
> **Gate:** jangan lanjut ke fitur berikutnya sebelum semua checkbox di TODO fitur dan checklist verifikasi selesai.

**Depends on:** F1, F4.`n`n> Catatan implementasi: test RLS wallet memakai `supabase/tests/007_wallets_test.sql` (004 sudah dipakai F4). Dompet diedit lokal dulu lalu push; inferensi memakai nama dompet + alias umum, bukan nama merchant.

**Estimasi:** 2.5 dev-days.

## Task F8.1: CRUD dompet dan dompet default

**Files:**
- Create: `app/lib/features/wallets/wallet_list_screen.dart`
- Create: `app/lib/features/wallets/wallet_controller.dart`
- Create: `app/test/features/wallets/wallet_test.dart`
- Create: `supabase/tests/004_wallet_test.sql`

- [x] **Step 1: Tulis test**

Test: 3 dompet awal ada; tambah dompet; ganti nama; hapus dompet (soft delete) → transaksi terkait menjadi tanpa dompet; hanya satu default; mengganti default memindahkan flag.

- [x] **Step 2: Implementasi**

`WalletController.add/rename/delete/setDefault`. Soft delete `deleted_at`; transaksi lama tetap menyimpan `wallet_id` (FK `on delete set null` hanya saat hard delete). Validasi nama 1–40 karakter. Default wallet dipakai jika capture tidak menyebut dompet.

- [x] **Step 3: Verifikasi**

```bash
cd app && flutter test test/features/wallets
supabase test db
```

- [x] **Step 4: Commit**

```bash
git add app/lib/features/wallets app/test/features/wallets supabase/tests/004_wallet_test.sql
git commit -m "feat: add wallet management and default wallet"
```

## Task F8.2: Pemasukan dan inferensi dompet

**Files:**
- Modify: `app/lib/features/capture/capture_controller.dart`
- Modify: `supabase/functions/parse-transaction/index.ts`
- Create: `app/test/features/capture/income_test.dart`
- Create: `supabase/functions/parse-transaction/income_test.ts`

- [x] **Step 1: Tulis test**

Test: "gajian 5jt" → `kind=income`, kategori Gaji; "dapat transferan 200rb" → income; "pakai gopay makan 25rb" → wallet E-wallet; "tunai kopi 18rb" → wallet Tunai; tanpa sinyal dompet → default.

- [x] **Step 2: Implementasi**

LLM diberi daftar dompet dan kategori income. `wallet_id` hanya dari daftar. Jika teks menyebut nama dompet yang cocok, server boleh memilih langsung tanpa LLM. Jangan menebak dompet dari nama merchant.

- [x] **Step 3: Verifikasi**

```bash
cd app && flutter test test/features/capture/income_test.dart
deno test --allow-env --allow-net supabase/functions/parse-transaction
```

- [x] **Step 4: Commit**

```bash
git add app/lib/features/capture app/test/features/capture supabase/functions/parse-transaction
git commit -m "feat: support income and wallet inference"
```

## Task F8.3: Saldo dompet

**Files:**
- Create: `app/lib/features/wallets/wallet_balance.dart`
- Create: `app/test/features/wallets/wallet_balance_test.dart`

- [x] **Step 1: Tulis test**

Test: saldo = opening + income - expense; transaksi soft-deleted tidak dihitung; dompet tanpa transaksi = opening; saldo bisa negatif dan ditampilkan dengan warna peringatan.

- [x] **Step 2: Implementasi**

Query lokal `sum(case when kind='income' then amount else -amount end)` per wallet. Tampilkan di daftar dompet dan detail.

- [x] **Step 3: Commit**

```bash
git add app/lib/features/wallets app/test/features/wallets
git commit -m "feat: compute wallet balances locally"
```

## Task F8.4: Keamanan referensi dompet

- [x] Tambahkan test pgTAP: user A tidak bisa membuat transaksi dengan `wallet_id` milik user B; trigger menolak `invalid_wallet`.
- [x] Tambahkan test: user A tidak bisa memakai `category_id` milik user B; kategori global boleh.
- [ ] Commit: `test: enforce wallet and category ownership`.

## Task F8.1: Pemindahan dana antar dompet

Ditambahkan atas persetujuan pengguna 2026-12-11 (di luar PRD MVP awal).

- Tabel lokal `wallet_transfers` (schema v4) + DAO; tidak masuk
  `transactions`, sehingga tidak dihitung income/expense atau ringkasan.
- Saldo dompet = opening + income - expense + transfer masuk - transfer
  keluar.
- Sheet **Pindah dana** di tab Dompet: dompet asal, tujuan, nominal,
  catatan opsional; validasi dompet berbeda dan nominal > 0.
- Sync: `wallet_transfers` di-push/di-pull; RLS pemilik; trigger memvalidasi
  dompet asal/tujuan milik user yang sama.
- Daftar “Pemindahan terakhir” di layar Dompet.
- Test: DAO/saldo, controller, pgTAP RLS dua akun.
- Validasi UI perangkat menyusul setelah layar HP dibuka.

## DoD F8

- [x] Dompet awal ada dan bisa diubah.
- [x] Transaksi tanpa dompet masuk default.
- [x] Saldo benar dan offline.
- [x] Referensi lintas user ditolak database.
- [x] Pemindahan dana antar dompet tidak mengubah income/expense.

---


