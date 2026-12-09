# Verifikasi Fondasi FE (0F.1–0F.7)

**Tanggal:** 2026-12-09
**Lingkungan:** Windows, Flutter 3.44.0 stable, Dart 3.12.0, Deno 2.9.6, Supabase CLI 3.5.0
**Scope:** Fondasi klien + backend (0F.1–0F.7, 0B.1–0B.8, 0V.1–0V.5). CI PR masih menunggu.

## Perintah dan Hasil

| Perintah | Hasil |
|---|---|
| `dart run build_runner build` | Sukses; 110 output |
| `flutter analyze` | No issues found |
| `flutter test` | 46 tests passed |
| `flutter build apk --debug --flavor dev --dart-define-from-file=env/dev.json` | Sukses; `build/app/outputs/flutter-apk/app-dev-debug.apk` (179.505.758 bytes); Gradle 1358,7 detik |
| `deno fmt --check supabase/functions` | Sukses; 7 file |
| `deno lint supabase/functions` | Sukses; 7 file |
| `deno test --allow-read --allow-env --allow-net supabase/functions` | 27 tests passed |
| `supabase start` | Sukses; stack lokal jalan |
| `supabase db reset` | Sukses; 3 migrasi + seed |
| `supabase test db` | 3 file / 32 test passed |
| `supabase db lint` | No schema errors found |

## Cakupan yang Terverifikasi

- Scaffold Flutter + flavor `dev`/`staging`/`prod`.
- Env dan branding terpusat.
- Tema terang/gelap, token warna/spacing/typography.
- Komponen `MoneyText`, `TransactionCard`, `StatusChip`, `PrimaryButton`, `ErrorBanner`, `EmptyState`.
- Drift database: `transactions`, `wallets`, `categories`, `pending_captures`, `sync_meta`, `sync_outbox`.
- DAO transaksi, dompet, kategori, pending capture, sync meta, outbox.
- Sync engine skeleton + outbox + fake `EdgeClient`; test offline, sukses, gagal, pull.
- Parser Dart + fixture bersama `shared/parser_cases.json`; semua kasus lulus.
- Router/shell: tab Catat, Ringkasan, Profil.
- Analytics sanitizer dan Sentry/PostHog hook (no-op jika key kosong).

## Cakupan Backend

- `supabase/config.jsonc` + anonymous sign-in + manual linking.
- Migrasi skema MVP, RLS, trigger `auth.users`, seed kategori/dompet, kuota atomik, validasi kepemilikan.
- Parser TypeScript dengan fixture yang sama dengan Dart.
- LLM client + prompt + Zod schema + retry/timeout + metadata logging.
- pgTAP: schema, RLS dua akun, seed, kuota, trigger kepemilikan.
- CI: Flutter, Deno, Supabase reset + pgTAP.

## Catatan

- Cache Gradle dipindah ke `E:\dev-caches\gradle` karena disk C penuh; `C:\Users\Kiral\.gradle` sekarang junction ke sana.
- Golden test belum ditambahkan; saat ini test memakai `flutter_test` biasa.
- Build debug besar (179 MB) karena mode debug; ukuran release akan jauh lebih kecil.
- Supabase CLI 3.5 memakai `supabase/config.jsonc`, bukan `config.toml`; dokumen plan sudah disesuaikan.
- GitHub Actions CI run `48297391542` hijau untuk Flutter, Deno, dan Database. Gate Fondasi ditutup.
