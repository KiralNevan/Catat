# Setup Produksi — Supabase Cloud + AAB

**Tanggal:** 2026-12-11
**Project:** `bilangaja` (`kscsgrhtwyfqwjasbrsi`), region `ap-southeast-1`
**Status:** Infrastruktur + AAB siap; upload Play Console dan beberapa
konfigurasi eksternal masih menunggu akun pengguna.

## Yang sudah dikerjakan

- Project Supabase cloud baru dibuat (bukan mencampur project `monseeva`).
- 10 migrasi diterapkan lewat `supabase db push`:
  init, RLS, functions, merchant pattern, hardening, wallet transfers,
  client-owned defaults, function grants, metadata `llm_requests`
  (`20261218000100`), dan `wallet_rules` belajar koreksi dompet
  (`20261219000100`, 2026-12-18).
- Edge Functions dideploy:
  - `parse-transaction` (update `parse-v4` + retry selektif/timeout 6 dtk,
    lalu wallet rules Fase 4, 2026-12-18),
  - `delete-account`.
- Secret LLM di-set dari `supabase/.env` (nama saja):
  `LLM_API_KEY`, `LLM_BASE_URL`, `LLM_MODEL`.
- Auth produksi:
  - anonymous sign-in **aktif**,
  - manual linking **aktif**,
  - site URL `https://bilangaja.com`,
  - redirect `bilangaja://login-callback`,
  - Google provider aktif (client ID/secret dari env).
- `app/env/prod.local.json` diisi URL + publishable key (gitignored).
- Legacy `anon`/`service_role` API keys **disabled**; legacy JWT secret
  **revoked**. Functions diubah agar memakai `SUPABASE_PUBLISHABLE_KEYS` /
  `SUPABASE_SECRET_KEYS` (fallback legacy untuk lokal), lalu dideploy ulang.
- Uji setelah revoke: anonymous signup, `parse-transaction`, dan
  `delete-account` tetap lulus.
- AAB release clean build:
  `app/build/app/outputs/bundle/prodRelease/app-prod-release.aab`
  (67,8 MB), `jarsigner` → **jar verified**, CN `bilangaja.com`.
- APK release untuk uji internal:
  `app/build/app/outputs/flutter-apk/app-prod-release.apk` (70 MB).
- Symbol obfuscation: `app/build/symbols/`.

## Uji produksi (API)

- Anonymous signup → `parse-transaction`:
  - `es teh manis hangat 5000 gopay` → note bersih, amount 5000,
    status `confirmed`.
  - `jual saham untuk 10 juta` → note `jual saham`, amount 10000000,
    kind `income`, kategori `Lain-lain/income`, status `confirmed`.
- `delete-account` menghapus user uji (`delete=True`).
- RLS/default produksi dua akun:
  - user A: 4 dompet + 1 transfer,
  - user B: 3 dompet + 0 transfer.
- User uji sudah dihapus.

## Security Advisor produksi

- `db lint` produksi: **No schema errors found**.
- SECURITY DEFINER trigger/helper (`handle_new_user`, `validate_*`,
  `seed_user_defaults`, `set_updated_at`) sudah **revoke execute** dari
  `public`, `anon`, `authenticated`; warning advisor hilang.
- Sisa warning yang disengaja:
  - anonymous access policies (fitur anonymous sign-in; RLS tetap
    `user_id = auth.uid()`),
  - leaked password protection belum aktif (aktifkan di Auth settings
    dashboard).

## Wajib sebelum upload / rilis

1. **Rotasi kunci legacy**: output CLI sempat menampilkan legacy
   `service_role` JWT. Di Supabase Dashboard → Project Settings → JWT Keys,
   generate JWT secret baru (atau roll secret key) sebelum rilis.
   Aplikasi memakai **publishable key**, jadi tidak perlu rebuild hanya
   karena rotasi legacy anon/service key; verifikasi ulang setelah rotasi.
2. **Google Cloud Console**: tambahkan redirect URI
   `https://kscsgrhtwyfqwjasbrsi.supabase.co/auth/v1/callback` ke OAuth
   client Google. Tanpa ini tombol **Tautkan** gagal.
3. **Sentry/PostHog**: isi DSN/key di `prod.local.json` lalu rebuild AAB
   bila observability ingin aktif saat closed testing.
4. **Play Console**: upload AAB, isi Data safety, content rating, testers.
5. Jalankan regression rilis di perangkat dengan APK release produksi.

## Catatan

- `supabase db push` dipakai, bukan `db reset`; data produksi tidak
  dihapus.
- Jangan commit `app/env/prod.local.json`, `supabase/.env`, keystore, atau
  token.
- Build incremental profile/release pernah memakai snapshot Dart lama;
  selalu `flutter clean` sebelum AAB rilis final.
