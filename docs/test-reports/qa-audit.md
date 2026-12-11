# Audit Bug FE + BE — 2026-12-11

**Lingkungan:** Flutter 3.44.0, Deno 2.9.x, Supabase lokal, Infinix X678B
(`com.bilangaja.app.dev`), branch `feat/branding-bilangaja`.

## Ringkasan

Tidak ditemukan crash atau kegagalan test. Audit menemukan beberapa bug
perilaku dan dua temuan hardening database; semuanya sudah diperbaiki.

## Frontend

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` | No issues found |
| `flutter test` | **212 tests passed** |
| Build profile AOT | `app-dev-profile.apk` (103 MB) terpasang |
| Log aplikasi | Tidak ada exception/crash aplikasi |
| Sweep UI perangkat | Tertunda: layar HP terkunci saat audit |

Bug yang ditemukan dan diperbaiki:
- Koreksi kategori lewat chip tidak menyimpan aturan “selalu”, sehingga
  `piscok` berikutnya tetap `needs_review`. Sekarang chip memakai flow
  yang sama dengan sheet: **Selalu untuk "piscok"?**
- Transaksi pengeluaran tidak bisa diubah menjadi pemasukan karena dropdown
  kategori difilter oleh jenis lama. Ditambahkan dropdown **Jenis**
  (Pengeluaran/Pemasukan); kategori ikut berganti dan `transactions.kind`
  tersimpan.
- `jual saham untuk 10 juta` dianggap pengeluaran. Ditambahkan kata kunci
  pemasukan dan pemilihan kategori `Lain-lain` yang sadar jenis.
- Note masih membawa nominal/dompet (`bakso malang 15000 bca`). Nominal,
  nama dompet, dan kata sambung menggantung sekarang dibersihkan.
- Cache Ringkasan bisa menampilkan data akun lama setelah ganti akun.
  Cache sekarang di-reset saat `session.userId` berubah.
- Dompet baru yang dibuat offline tidak pernah masuk server karena
  `pushWalletEdits` hanya `update`. Sekarang memakai `upsert` + `user_id`.
- Pemindahan dana antar dompet belum ada; ditambahkan atas persetujuan
  pengguna (tabel `wallet_transfers`, sheet Pindah dana, sync, RLS).

## Backend

| Pemeriksaan | Hasil |
|---|---|
| `deno test --allow-read --allow-env --allow-net supabase/functions` | **68 passed** |
| `supabase test db` (pgTAP/RLS) | **72 passed**, 8 file |
| `supabase db lint` | No schema errors |
| `supabase db advisors` | **No issues found** setelah hardening |
| Log edge function | Tidak ada error aplikasi |

Temuan dan perbaikan:
- `set_updated_at()` memakai `search_path` mutable. Migrasi
  `20261211000100_hardening.sql` menetapkan `search_path = ''`.
- `categories` punya dua policy permissive untuk SELECT. Policy
  `write own categories` dipecah menjadi insert/update/delete, sehingga
  SELECT hanya memakai satu policy.

## Catatan / Sisa

- Data lama tidak dimigrasikan otomatis; note/kategori lama perlu
  diedit/hapus manual.
- Pemilihan pattern merchant masih memilih kata terpanjang; untuk nama
  multi-kata bisa lebih lebar dari yang diinginkan.
- Full sync masih berjalan saat app dibuka (sudah dideduplikasi, belum
  inkremental).
- Sweep UI menyeluruh (semua tab, app lock, widget, deep link) menunggu
  layar HP dibuka.


