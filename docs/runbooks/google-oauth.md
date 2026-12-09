# Runbook — Google OAuth

Dokumen ini untuk mengaktifkan login Google di Supabase lokal dan produksi.

## 1. Google Cloud Console

1. Buat project di Google Cloud Console.
2. Isi **OAuth consent screen** (External), tambahkan scope `email` dan `profile`.
3. Buat **OAuth client ID** dengan tipe **Web application**.
4. Tambahkan **Authorized redirect URI**:
   - Lokal: `http://127.0.0.1:54321/auth/v1/callback`
   - Produksi: `https://<project-ref>.supabase.co/auth/v1/callback`
5. Simpan **Client ID** dan **Client Secret**.

## 2. Supabase lokal

Isi `supabase/.env` (file ini tidak di-commit):

```env
SUPABASE_AUTH_EXTERNAL_GOOGLE_CLIENT_ID=...
SUPABASE_AUTH_EXTERNAL_GOOGLE_SECRET=...
```

Lalu restart stack:

```bash
supabase stop --no-backup
supabase start
```

Config `supabase/config.jsonc` sudah:

- `enable_anonymous_sign_ins = true`
- `enable_manual_linking = true`
- provider Google aktif dengan env di atas
- redirect tambahan `catat://login-callback`

## 3. Supabase hosted

Di dashboard Supabase:

1. **Authentication → Providers → Google**.
2. Masukkan Client ID dan Client Secret yang sama.
3. Tambahkan redirect URL aplikasi `catat://login-callback` dan callback Supabase.
4. Pastikan **Anonymous Sign-Ins** dan **Manual Linking** aktif.

## 4. Uji

1. Buka app, catat beberapa transaksi sebagai anonim.
2. Profil → Tautkan → Lanjutkan dengan Google.
3. Selesaikan login di browser.
4. Kembali ke app; cek `profiles` dan transaksi masih memakai `user_id` yang sama.

Verifikasi provider tanpa login akun:

```bash
$line = (supabase status -o env | Select-String '^ANON_KEY=').Line
$env:SUPABASE_ANON_KEY = $line.Substring($line.IndexOf('=') + 1).Trim('"')
deno run --allow-env --allow-net scripts/google-oauth-smoke.ts
```

Script ini memastikan sign-in dan link-identity menghasilkan redirect ke `accounts.google.com` dengan `client_id`/`redirect_uri` benar. Konsen login Google tetap perlu dilakukan manual di browser.

Catatan: Google OAuth end-to-end hanya bisa diuji setelah Client ID/Secret asli terpasang. Tanpa itu, tombol Google akan menampilkan pesan konfigurasi.
