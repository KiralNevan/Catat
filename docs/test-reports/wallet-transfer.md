# Verifikasi Pemindahan Dana Antar Dompet

**Tanggal:** 2026-12-11
**Status:** ✅ Selesai — test otomatis + uji UI perangkat lulus.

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

## Uji Perangkat (2026-12-11)

- Tab Dompet → **Pindah dana** terbuka di build profile.
- Transfer uji **Rp1.000** dari **E-wallet → Rekening bank**:
  - E-wallet `-Rp900.000` → `-Rp901.000`
  - Rekening bank `Rp3.500.000` → `Rp3.501.000`
  - **Pemindahan terakhir** menampilkan `E-wallet → Rekening bank Rp1.000`
  - baris lokal `sync_status=synced`
- Ringkasan tidak terpengaruh: masuk `Rp3.500.000`, keluar `Rp900.000`,
  sisa `+Rp2.600.000`.
- Cold start profile terukur **1,27–1,55 dtk** (3 percobaan, layar terbuka).
- Catatan: transfer uji Rp1.000 masih tersimpan karena belum ada UI hapus.

## Sisa

- Belum ada edit/hapus transfer atau pemilih tanggal; transfer memakai waktu
  sekarang.
- Transfer lewat kalimat suara/teks belum didukung; saat ini lewat tombol
  Dompet.

