# Verifikasi Pemindahan Dana Antar Dompet

**Tanggal:** 2026-12-11
**Status:** Implementasi + test otomatis selesai; uji UI perangkat pending.

## Cakupan

- Tabel lokal `wallet_transfers` (schema v4) terpisah dari `transactions`,
  jadi transfer tidak dihitung pemasukan/pengeluaran atau ringkasan.
- Saldo dompet: opening + income − expense + transfer masuk − transfer keluar.
- Sheet **Pindah dana** di tab Dompet:
  - dompet asal dan tujuan,
  - nominal > 0,
  - catatan opsional maksimal 120 karakter,
  - validasi dompet asal ≠ tujuan.
- Daftar “Pemindahan terakhir” (maksimal 3) di layar Dompet.
- Sync: push/pull `wallet_transfers`; RLS pemilik; trigger memvalidasi kedua
  dompet milik user yang sama.
- Perbaikan terkait: `pushWalletEdits` sekarang **upsert** dengan `user_id`,
  sehingga dompet baru yang dibuat offline ikut tersinkron (sebelumnya hanya
  update dan dompet baru tidak pernah masuk server).

## Bukti

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` | No issues found |
| `flutter test` | **212 tests passed** |
| `deno test` | **68 tests passed** |
| `supabase test db` (pgTAP/RLS) | **77 tests passed**, 9 file |
| `supabase db advisors` | No issues found |

Test baru:
- `saldo memperhitungkan transfer antar dompet`
- `controller memindahkan dana dan mengirim ke server`
- `009_wallet_transfers_test.sql`: user A bisa transfer, user B tidak
  melihat/memakai dompet A.

## Sisa

- Uji UI di HP belum dilakukan karena layar perangkat terkunci.
- Belum ada edit/hapus transfer atau pemilih tanggal; transfer memakai waktu
  sekarang.

