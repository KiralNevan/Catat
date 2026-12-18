# Runbook Rilis bilangaja.com

Dokumen operasional untuk closed testing dan rilis MVP. Jangan menaruh secret
di repo; file `*.local.json`, keystore, dan key.properties berada di luar git.

## 1. Prasyarat

- Akun Play Console + aplikasi `com.bilangaja.app` terdaftar.
- Project Supabase cloud (produksi) + project staging.
- API key penyedia LLM produksi (hanya di Edge Function secrets).
- Sentry DSN dan PostHog key (opsional tapi disarankan).
- Keystore rilis: `~/.bilangaja/bilangaja-release.jks` + `key.properties`.
  **Backup sekarang** ke password manager/drive terenkripsi. Kehilangan
  keystore berarti tidak bisa update aplikasi di Play Store.

## 2. Konfigurasi production

0. Login Supabase CLI (wajib, sekali):
   ```bash
   supabase login
   ```
   Alternatif non-interaktif: buat Personal Access Token di dashboard
   Supabase, lalu jalankan `supabase login --token <token>` dari terminal
   lokal. **Jangan** menaruh token di repo, chat, atau file yang di-commit.
   Setelah login, `supabase projects list` harus menampilkan project.
1. Buat `app/env/prod.local.json` (di-ignore git):
   ```json
   {
     "FLAVOR": "prod",
     "SUPABASE_URL": "https://<project>.supabase.co",
     "SUPABASE_ANON_KEY": "<anon-key>",
     "SENTRY_DSN": "<dsn>",
     "POSTHOG_KEY": "<key>",
     "POSTHOG_HOST": "https://us.i.posthog.com"
   }
   ```
2. Hubungkan CLI: `supabase link --project-ref <ref>`.
3. Push skema: `supabase db push` (atau `supabase migration up` di staging).
   **Jangan** `supabase db reset` di project produksi. Migrasi yang harus
   masuk termasuk `wallet_transfers` dan default `user_id = auth.uid()`.
4. Deploy functions:
   ```bash
   supabase functions deploy parse-transaction
   supabase functions deploy delete-account
   ```
5. Set secrets (jangan commit):
   ```bash
   supabase secrets set LLM_API_KEY=... LLM_BASE_URL=... LLM_MODEL=...
   ```
6. Auth:
   - Anonymous sign-in aktif.
   - Redirect URL `bilangaja://login-callback` ada di allow-list.
   - Email confirmation untuk akun tertaut.
7. Storage: bucket privat `receipts` (V1.2) atau biarkan kosong; fungsi hapus
   akun menangani bucket yang belum ada.

## 3. Build artefak

```bash
cd app
flutter clean
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
cd ..
deno fmt --check supabase/functions
deno lint supabase/functions
deno test --allow-read --allow-env --allow-net supabase/functions
supabase db reset && supabase test db
cd app
flutter build appbundle --release --flavor prod \
  --obfuscate --split-debug-info=build/symbols \
  --dart-define-from-file=env/prod.local.json
```

- Unggah `app/build/app/outputs/bundle/prodRelease/app-prod-release.aab`.
- Simpan `app/build/symbols/` untuk Sentry/`flutter symbolize`; jangan unggah
  ke Play.
- Verifikasi: `jarsigner -verify app-prod-release.aab` → "jar verified".
- Jangan unggah AAB yang dibangun dengan `env/prod.json` kosong atau debug key.

## 4. Play Console

- Listing: judul Play Store **BilangAja: Catat Duit Suara** (27 karakter),
  nama aplikasi **BilangAja**,
  deskripsi, screenshot, feature graphic, ikon 512×512
  (`docs/branding/icon-1024.png`). Domain utama bilangaja.com, cadangan
  bilangaja.id. Detail: `docs/branding/store-listing.md`.
- Privacy policy: https://kiralnevan.github.io/bilangaja/privacy-policy.html
- Data safety:
  - Data keuangan (nominal, catatan) dikumpulkan, terenkripsi saat transit,
    bisa dihapus.
  - Teks catatan dibagikan ke penyedia AI setelah izin.
  - Tidak ada penjualan data.
- Content rating: aplikasi keuangan, bukan judi.
- Target audiens: 13+ (verifikasi kebijakan Play).
- Internal testing 5+ penguji, lalu closed testing sesuai kebijakan terbaru.
- Staged rollout 5–10% setelah crash-free ≥ 99%.

## 4A. Distribusi gratis (tanpa Play Console)

Gunakan bila Play Console $25 ditunda:

```bash
gh release create v0.1.0-beta.N \
  app/build/app/outputs/flutter-apk/app-prod-release.apk \
  --prerelease --title "BilangAja Beta 0.1.N" \
  --notes-file <catatan-rilis>
```

- APK harus release-signed dan memakai `env/prod.local.json`.
- Sertakan checksum SHA-256.
- Jelaskan bahwa ini sideload, bukan Play Store, dan update tidak otomatis.
- Bila nanti pindah ke Play App Signing, tester mungkin perlu
  uninstall/reinstall.
- Catat di `docs/test-reports/beta-release.md`.

## 5. Monitoring

- Sentry: crash/ANR; simbol dari `build/symbols`.
- PostHog: event non-sensitif; pastikan sanitizer membuang teks/nominal.
- Alert Supabase: error 5xx Edge Function dan biaya LLM harian.
- Log tidak boleh memuat teks, nominal, email, atau isi struk.

## 6. Rollback dan insiden

- **Matikan LLM:** hapus/rotate `LLM_API_KEY` di Supabase secrets; parse tetap
  lokal dan transaksi menjadi `needs_review`.
- **Rollback aplikasi:** hentikan rollout Play Store, naikkan versionCode baru.
- **Rotasi kunci:** Supabase anon key (update env + rebuild), LLM key, keystore
  tidak bisa dirotasi tanpa kehilangan update—jaga backup.
- **Data hilang:** restore backup Supabase harian; uji restore di staging
  minimal sekali sebelum rilis.
- **Hapus akun gagal:** cek Edge Function log (tanpa PII), pastikan JWT valid,
  lalu ulangi dari aplikasi.

## 7. Checklist sebelum unggah

- [ ] `main` hijau (Flutter, Deno, Database).
- [ ] Semua R0.5–R11 di `docs/todos/mvp.md` tercentang.
- [ ] Privacy URL dapat dibuka.
- [ ] AAB ditandatangani release key, bukan debug.
- [ ] `applicationId` `com.bilangaja.app`; versionCode naik.
- [ ] Tidak ada `*.local.json`, keystore, atau secret di commit.
- [ ] Uji hapus akun di build rilis.
- [ ] Catat hasil di `docs/test-reports/mvp-release.md`.
