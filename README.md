# BilangAja

**Bilang aja, nanti dicatat.**

BilangAja adalah aplikasi pencatat keuangan Gen Z berbasis percakapan (teks dan
suara) untuk Android. Offline-first: catatan disimpan di HP lebih dulu, nominal
dihitung deterministik di kode (bukan LLM), lalu disinkronkan aman ke Supabase.
Maskot: **Aja**. Wordmark: `bilangaja.com`.

## Status saat ini

- **Android MVP selesai**: F0–F8, F15, F18, plus transfer antar dompet manual,
  UX restructure, hardening performa, dan peningkatan LLM kategori/dompet
  Fase 0–4 (belajar rule kategori & dompet dari koreksi user).
- **Beta gratis**: [v0.1.0-beta.1](https://github.com/KiralNevan/bilangaja/releases/tag/v0.1.0-beta.1)
  (APK sideload dari GitHub Releases; belum di Play Store).
- **Produksi Supabase**: project `bilangaja` (`ap-southeast-1`); migrasi,
  Edge Functions, dan RLS sudah diterapkan.
- **Play Console** menunggu biaya developer $25.
- **V1.1 belum dimulai** (menunggu gate rilis MVP).

## Fitur utama

- Catat transaksi lewat teks atau suara, dengan koreksi satu tap.
- Kategori otomatis (rule deterministik + LLM saat perlu) dan belajar dari
  koreksi kategori/dompet.
- Dompet, pemasukan, dan transfer antar dompet.
- Ringkasan bulanan, kunci aplikasi (PIN/biometrik), widget dan shortcut,
  pengingat harian, serta hapus akun dan privasi.

## Stack

- **Mobile:** Flutter, Riverpod, Drift (SQLite), `go_router`.
- **Backend:** Supabase (PostgreSQL, Auth, Edge Functions/Deno).
- **Validasi:** `flutter_test`, Deno test, pgTAP; CI GitHub Actions.
- **LLM:** structured JSON tanpa tool, hanya setelah izin pengguna.

## Struktur repo

- `app/` — aplikasi Android Flutter (package internal `catat`, applicationId
  `com.bilangaja.app`).
- `supabase/` — migrasi SQL, Edge Functions, dan test pgTAP.
- `shared/` — `parser_cases.json` dan dataset evaluasi kategori/dompet.
- `scripts/` — evaluasi manual dan smoke test.
- `docs/` — PRD, plan, TODO, laporan test, runbook rilis, dan branding.

## Menjalankan pemeriksaan

```bash
cd app && dart run build_runner build --delete-conflicting-outputs
cd app && flutter analyze
cd app && flutter test
deno fmt --check supabase/functions
deno lint supabase/functions
deno test --allow-read --allow-env --allow-net supabase/functions
```

Untuk database lokal: `supabase db reset && supabase test db` (butuh Docker).

## Keamanan & privasi

- Tidak ada secret di repo; kunci produksi hanya di Supabase secrets dan file
  `*.local.json` yang di-ignore git.
- RLS aktif di semua tabel; `user_id` diambil dari JWT, bukan dari klien.
- Kebijakan privasi:
  https://kiralnevan.github.io/bilangaja/privacy-policy.html

Dokumen lengkap: [AGENTS.md](AGENTS.md),
[PRD](PRD-pencatat-keuangan-llm.md), [TODO MVP](docs/todos/mvp.md),
[identitas brand](docs/branding/bilangaja.md), dan
[runbook rilis](docs/runbook-release.md).
