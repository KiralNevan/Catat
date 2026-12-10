# Pencatat Keuangan LLM — Master Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use `superpowers:subagent-driven-development` (recommended) atau `superpowers:executing-plans` untuk mengeksekusi plan ini task-by-task. Semua langkah memakai checkbox (`- [ ]`).

**Goal:** Membangun aplikasi pencatat keuangan Gen Z berbasis percakapan (teks, suara, foto) yang offline-first, aman, dan biaya LLM-nya terkendali.

**Architecture:** Flutter + Riverpod + Drift (SQLite) di klien; Supabase (PostgreSQL + RLS + Auth + Edge Functions) di server. Nominal selalu dihitung parser deterministik; LLM hanya mengklasifikasi dan merapikan bahasa. Semua data pengguna dilindungi RLS, dan rahasia hanya ada di Edge Functions.

**Tech Stack:** Flutter 3.x (Dart), Riverpod, Drift, Supabase (PostgreSQL, Auth, Edge Functions/Deno, Storage), Zod, `fl_chart`, `flutter_local_notifications`, `home_widget`, `local_auth`, `speech_to_text`, RevenueCat + Google Play Billing, Sentry, PostHog, GitHub Actions.

**Spec:** [`../../../PRD-pencatat-keuangan-llm.md`](../../../PRD-pencatat-keuangan-llm.md)

**Plan per fitur:** [`features/README.md`](features/README.md) — **satu fitur = satu file** (F0, F1, F2, dst).

**Plan fase (fondasi, migrasi, rilis):**
- [`2026-12-09-pencatat-keuangan-llm-mvp.md`](2026-12-09-pencatat-keuangan-llm-mvp.md) — fondasi + index fitur + hardening MVP
- [`2026-12-09-pencatat-keuangan-llm-v1.1.md`](2026-12-09-pencatat-keuangan-llm-v1.1.md) — migrasi + index fitur + rilis V1.1
- [`2026-12-09-pencatat-keuangan-llm-v1.2.md`](2026-12-09-pencatat-keuangan-llm-v1.2.md) — migrasi + index fitur + iOS + rilis V1.2

---

## Global Constraints

Aturan ini berlaku untuk **semua** task, tanpa perlu diulang di tiap fitur.

- **Platform MVP:** Android saja. iOS masuk V1.2; web tidak direncanakan.
- **Mata uang:** rupiah utuh, disimpan sebagai `bigint`. Tidak ada desimal, tidak ada multi-currency.
- **Waktu:** database menyimpan `timestamptz` (UTC). Tampilan mengikuti `profiles.timezone`, default `Asia/Jakarta`.
- **Offline-first:** semua tulis ke SQLite dulu. UI membaca SQLite, bukan server. Server adalah sumber kebenaran setelah sinkronisasi.
- **Nominal:** hanya parser deterministik yang boleh menghasilkan nominal untuk transaksi teks/suara. LLM tidak diberi field `amount` pada schema parsing.
- **Batas input:** teks maksimal 500 karakter; maksimal 10 transaksi per kalimat; nominal `> 0` dan `< 100.000.000.000`.
- **Keamanan:** RLS aktif di semua tabel `public`. `service_role` dan API key LLM hanya di Edge Function secret. Tidak ada rahasia di APK, repo, atau log.
- **Privasi log:** log hanya metadata (fungsi, model, token, latency, status). Tidak ada teks transaksi, nominal, email, atau isi struk.
- **Prompt injection:** teks pengguna dan teks di gambar adalah data, bukan instruksi. LLM tidak punya tool. Output selalu divalidasi schema dan daftar ID tertutup.
- **Kode error:** `400 invalid_input`, `401 unauthorized`, `403 forbidden`, `413 too_large`, `429 quota_exceeded`, `502 llm_unavailable`, `500 internal`. Pesan ke pengguna berbahasa Indonesia, detail teknis hanya di log.
- **Nama produk:** masih TBD. Kode memakai codename `catat`. Semua string merek, application ID, dan nama tampilan dipusatkan di `app/lib/core/config/branding.dart` supaya rename sebelum rilis hanya menyentuh satu file + konfigurasi platform.
- **Bahasa UI:** Indonesia santai, kalimat pendek, tanpa jargon bank. Nada mengikuti `profiles.tone` (`serius`, `santai`, `galak`).
- **Testing:** setiap task punya test yang gagal dulu, lalu implementasi minimal, lalu test lulus. Tidak ada fitur tanpa test.
- **Aksesibilitas:** target touch 48dp, kontras WCAG AA, dukungan text scale sampai 1.3x, semua ikon punya label.
- **Kinerja:** cold start ke layar Catat < 2 detik di perangkat mid-range; render 200 kartu transaksi tanpa jank; query ringkasan < 100 ms untuk 10.000 transaksi.

---

## 1. Peta Fase dan Ketergantungan

```
Fondasi (repo, tema, DB, RLS, sync, parser, LLM, CI)
   │
   ├── F0 Onboarding & akun
   │      ├── F1 Catat teks ── F2 Catat suara
   │      │      ├── F3 Kategori otomatis
   │      │      └── F4 Daftar & koreksi ── F5 Ringkasan
   │      ├── F8 Dompet & pemasukan
   │      ├── F7 Pengingat
   │      └── F18 Hapus akun
   ├── F15 Kunci aplikasi ── F6 Widget
   │
   ├── V1.1: F9 Anggaran, F10 Berulang, F17 Premium, F19 Streak
   └── V1.2: F11 Tanya data, F12 Insight, F13 Struk, F14 Ekspor, F16 Target
```

Aturan eksekusi:
1. Fondasi harus selesai dan lulus CI sebelum F0.
2. F1 harus selesai sebelum F3, F4, F8.
3. F4 harus selesai sebelum F5, F9, F19.
4. F0 harus selesai sebelum F18 (butuh akun nyata) dan F17 (butuh identitas pembelian).
5. Fase berikutnya tidak dimulai sebelum fase sebelumnya rilis ke track yang ditargetkan.

---

## 2. Keputusan yang Menutup Gap PRD

PRD v0.1 punya beberapa lubang. Plan ini memakai keputusan berikut; jika PRD diperbarui, samakan dengan tabel ini.

| Gap di PRD | Keputusan plan | Alasan |
|---|---|---|
| F16 menyebut `goal_contributions`, tapi tabelnya tidak ada | Tidak memakai tabel terpisah. Tambah `transactions.goal_id` (nullable, FK ke `goals`). Progres target = jumlah transaksi kategori Tabungan yang punya `goal_id`. | Satu sumber data, hapus transaksi otomatis mengurangi progres, tidak ada duplikasi ledger. |
| F0 memakai `seed_default_categories()` tapi fungsinya tidak ada | Definisikan `seed_user_defaults(p_user uuid)` yang menyalin kategori global (`user_id is null`) dan membuat 3 dompet awal. Dipanggil trigger `auth.users`. | Kategori global tetap jadi template; salinan per user bisa diedit/dihapus. |
| F8 tidak punya bagian Keamanan | Tambah validasi kepemilikan `wallet_id`, `category_id`, dan `goal_id` lewat trigger database + validasi Zod di edge function. | RLS melindungi baris, tetapi tidak otomatis mencegah referensi ke UUID milik pengguna lain. |
| F13 bilang schema LLM "sama dengan F1", padahal F1 tidak punya `amount` | Alur struk dua langkah: `parse-receipt` mengembalikan preview (termasuk `total` dari LLM multimodal) → pengguna konfirmasi → `confirm-receipt` menyimpan. Nominal divalidasi batas dan wajib dikonfirmasi; tidak pernah auto-save. | Struk tidak punya teks yang bisa diparse, jadi nominal harus dari LLM, tetapi tetap dengan gerbang manusia dan validasi. |
| F16 dan F17 tidak punya Kriteria selesai | Ditambahkan di plan fase V1.2 dan V1.1. | Konsistensi dengan janji bagian 7 PRD. |
| F18 menghapus `auth.users` dari klien | Tambah Edge Function `delete-account` dengan service role, verifikasi sesi baru, hapus Storage, lalu `auth.admin.deleteUser`. | Klien tidak boleh memegang service role. |
| `transactions` tidak punya `created_at` | Tambah `created_at timestamptz not null default now()`. | Dibutuhkan untuk snapshot awal sinkronisasi dan urutan stabil. |
| Idempotensi transaksi berulang tidak punya kolom | Tambah `transactions.recurring_rule_id` dan `recurring_due_date`, dengan unique index parsial. | Mencegah dobel saat aplikasi dibuka setelah 2 bulan. |
| F17 hanya punya `profiles.plan` | Tambah `profiles.premium_until` dan tabel `billing_events` untuk idempotensi webhook. | Status premium harus bisa kedaluwarsa dan webhook bisa terkirim ulang. |
| F12 insight belum punya tempat cache | Tambah tabel `insights (user_id, week_start, payload jsonb)` unik per minggu. | Menghemat biaya LLM dan konsisten lintas perangkat. |
| F13 belum punya metadata lampiran | Tambah tabel `receipts` (path, status, hasil parse, `delete_after`). | Satu struk bisa menghasilkan beberapa transaksi dan perlu dibersihkan terjadwal. |
| F14 ekspor belum punya nama file/format | Format `catat-export-YYYYMMDD-HHMM.csv`, UTF-8 BOM, PDF ringkasan opsional. | Kompatibel Excel Indonesia dan mudah dibagikan. |

Keputusan teknis tambahan:
- **Parser ganda dengan fixture bersama.** Parser Dart untuk preview lokal dan parser TypeScript untuk server. Keduanya wajib lulus `shared/parser_cases.json` yang sama. Server tetap otoritatif.
- **Kegagalan LLM tidak menghilangkan data.** Jika parser berhasil tetapi LLM gagal, simpan transaksi `status = 'needs_review'`, kategori null, dan kembalikan `warnings: ["llm_unavailable"]`. Klien menampilkan chip "Perlu dicek" dan opsi coba lagi.
- **Kategori default disalin per user.** User bisa mengganti nama/menghapus. Baris global tidak pernah diubah user.
- **Semua ID dibuat klien** (`uuid v4`) untuk transaksi; ID kategori/dompet dari server.
- **Prompt versioning.** Setiap prompt punya `PROMPT_VERSION` yang dicatat di `llm_requests` supaya perubahan kualitas bisa dilacak.

---

## 3. Struktur Repositori Target

```
repo/
  app/                                  # Flutter
    lib/
      main.dart
      app.dart
      core/
        config/{branding.dart, env.dart}
        theme/{colors.dart, typography.dart, spacing.dart, app_theme.dart}
        db/{app_database.dart, tables/, daos/, migrations/}
        api/{supabase_api.dart, edge_client.dart, models/}
        sync/{sync_engine.dart, outbox_queue.dart}
        parser/{amount_parser.dart, text_splitter.dart}
        security/{app_lock.dart, pin_hasher.dart, secure_store.dart}
        analytics/analytics.dart
        widgets/{money_text.dart, transaction_card.dart, status_chip.dart,
                 primary_button.dart, empty_state.dart, error_banner.dart}
      features/
        onboarding/ capture/ transactions/ summary/ wallets/ settings/
        budget/ recurring/ ask/ insights/ receipt/ export/ goals/
        premium/ streak/ notifications/ widget_bridge/
    test/
    integration_test/
    android/  ios/
  supabase/
    migrations/
      20261209000100_init.sql
      20261209000200_rls.sql
      20261209000300_functions.sql
      20270101000100_v11_budgets_recurring_billing.sql
      20270201000100_v12_reports_goals_receipts.sql
    functions/
      _shared/{auth.ts, errors.ts, llm.ts, parser.ts, schema.ts, quota.ts, report.ts}
      parse-transaction/
      parse-receipt/
      confirm-receipt/
      ask-data/
      weekly-insight/
      delete-account/
      billing-webhook/
    tests/                              # pgTAP
    seed.sql
    config.jsonc
  shared/
    parser_cases.json                   # fixture bersama Dart + Deno
    llm_fixtures/                       # respons LLM rekaman untuk test
  PRD-pencatat-keuangan-llm.md          # saat ini di root repo
  docs/
    superpowers/plans/...
  .github/workflows/{ci.yml, deploy-staging.yml, release.yml}
```

Aturan struktur:
- Satu file maksimal ~300 baris. Fitur besar dipecah per widget/service.
- `core/` tidak boleh mengimpor `features/`.
- `features/A` tidak boleh mengimpor `features/B`; komunikasi lewat provider atau `core/`.
- Semua akses Supabase lewat `core/api`; widget tidak memanggil `Supabase.instance` langsung.
- Semua query Drift lewat DAO; widget tidak menulis SQL.

---

## 4. Urutan Migrasi Database

| Migrasi | Isi | Fase |
|---|---|---|
| `20261209000100_init.sql` | `profiles`, `wallets`, `categories`, `transactions`, `merchant_rules`, `usage_log`, `llm_requests` + index + trigger `updated_at` | MVP |
| `20261209000200_rls.sql` | RLS semua tabel, policy, grant kolom `profiles`, trigger validasi kepemilikan | MVP |
| `20261209000300_functions.sql` | `handle_new_user`, `seed_user_defaults`, `consume_quota`, `validate_transaction_refs` | MVP |
| `20261210000100_merchant_pattern_check.sql` | check format pattern `merchant_rules` (2–40, karakter aman) untuk F3 | MVP |
| `20270101000100_v11_budgets_recurring_billing.sql` | `budgets`, `recurring_rules`, kolom recurring di `transactions`, `premium_until`, `billing_events` | V1.1 |
| `20270201000100_v12_reports_goals_receipts.sql` | `goals`, `transactions.goal_id`, `receipts`, `insights`, `run_report`, `weekly_insight_inputs` | V1.2 |

Aturan migrasi:
- Tidak ada perubahan skema lewat dashboard produksi.
- Setiap migrasi harus kompatibel mundur dengan versi aplikasi sebelumnya (tambah kolom nullable dulu, hapus nanti).
- `supabase db reset` harus bersih dari nol.
- Seed kategori global hanya di `seed.sql`; seed per user lewat trigger.

---

## 5. Protokol Sinkronisasi

Status baris lokal: `pending`, `synced`, `needs_review`, `failed`.

Alur capture:
1. Pengguna mengirim teks. Aplikasi menyimpan `pending_capture` lokal dengan `client_id` UUID dan teks mentah.
2. Parser Dart mengekstrak nominal dan menampilkan kartu sementara berstatus **Memproses**.
3. Jika online, panggil `parse-transaction` dengan `client_id`, teks, dan `now`.
4. Server memproses, menyimpan dengan `on conflict (user_id, client_id, item_index) do nothing`, lalu mengembalikan item final.
5. Aplikasi menghapus baris pending untuk `client_id` itu dan memasukkan item final ke SQLite.
6. Jika offline/gagal, baris pending tetap ada dan masuk antrean outbox. Backoff eksponensial 2, 4, 8, 16, 32 detik; berhenti setelah 5 percobaan dan tampilkan "Perlu dicoba lagi".

Pull:
- `select * from transactions where user_id = auth.uid() and updated_at > :last_sync order by updated_at limit 500`.
- Simpan `last_sync` = `updated_at` terbesar yang diterima.
- Baris `deleted_at` tidak null dihapus dari lokal.
- Konflik: `updated_at` terbaru menang. Untuk edit lokal yang belum terkirim, edit menang dan `updated_at` lokal dinaikkan; server menerima LWW.

Aturan penting:
- Jangan pernah mengirim `user_id` dari klien; server mengambil dari JWT.
- Jangan pernah memakai `client_id` yang sama untuk capture berbeda.
- Semua hapus adalah soft delete (`deleted_at`), kecuali `merchant_rules` dan draft lokal.
- Sinkronisasi tidak boleh memblokir UI; indikator status kecil di app bar.

---

## 6. Pipeline LLM

Empat fungsi LLM:

| Fungsi | Input | Output | Model |
|---|---|---|---|
| `parse-transaction` | teks + daftar kategori/dompet + `now` | item terstruktur tanpa nominal | kecil/murah |
| `parse-receipt` | gambar struk + daftar kategori | preview nominal/toko/tanggal + confidence | multimodal murah |
| `ask-data` | pertanyaan + daftar kategori | maksimal 2 spesifikasi laporan | kecil/murah |
| `weekly-insight` | agregat angka mingguan | 2–3 kalimat | kecil |

Aturan:
- Prompt sistem tetap; input pengguna dikirim sebagai JSON terpisah di pesan `user`.
- Structured output / JSON schema; validasi ulang dengan Zod.
- Tidak ada tool, function calling, atau akses database dari LLM.
- Timeout 8 detik; satu retry untuk error schema/5xx; tidak retry untuk 4xx.
- `llm_requests` mencatat `prompt_version`, `model`, token, latency, `ok`; tanpa isi teks.
- Semua panggilan lewat `_shared/llm.ts`; provider bisa diganti lewat env `LLM_PROVIDER` dan `LLM_MODEL`.
- Biaya dilacak per fungsi; alert harian jika token melewati 2x baseline.

---

## 7. Baseline Keamanan

- **RLS:** semua tabel `public`; uji dengan dua akun di pgTAP dan integration test.
- **Service role:** hanya di Edge Functions (`delete-account`, `billing-webhook`, `confirm-receipt`, cleanup). Tidak pernah dikirim ke klien.
- **Kepemilikan referensi:** trigger `validate_transaction_refs` memastikan `wallet_id`, `category_id`, `goal_id`, `recurring_rule_id` milik user yang sama atau kategori global.
- **Kuota:** `consume_quota` atomik; anonim 10/hari, gratis 30/hari, premium 300/hari.
- **Auth:** token di `flutter_secure_storage`; OTP rate limit; redirect OAuth allow-list.
- **Prompt injection:** uji otomatis dari PRD 13.4; output schema + closed list.
- **Storage:** bucket privat; policy path `{user_id}/...`; validasi MIME dan ukuran; hapus otomatis.
- **Log:** tidak ada teks/nominal; `request_id` untuk korelasi.
- **Dependensi:** Dependabot, `flutter pub outdated`, `deno audit` (atau `osv-scanner`), lockfile di commit.
- **Rilis:** `--obfuscate --split-debug-info`, `allowBackup=false`, larangan HTTP polos, 2FA semua akun operator.

---

## 8. Strategi Testing

| Lapisan | Alat | Contoh |
|---|---|---|
| Parser | Dart test + Deno test, fixture bersama | semua kasus PRD 13.3 + kasus tambahan |
| Database/RLS | pgTAP di `supabase test db` | user A tidak bisa baca/tulis data user B |
| Edge function | Deno test dengan Supabase lokal + LLM fake | idempotensi, quota, schema, prompt injection |
| State/UI | `flutter_test`, `mocktail` | kartu transaksi, state capture, undo |
| Integrasi | `integration_test` + Supabase lokal | capture offline → online → muncul di ringkasan |
| Manual Android | checklist perangkat | widget, notifikasi, biometrik, Play Billing sandbox |

Perintah wajib sebelum merge:
```bash
cd app && flutter analyze && flutter test
cd app && dart run build_runner build --delete-conflicting-outputs
deno fmt --check supabase/functions && deno lint supabase/functions
deno test --allow-env --allow-net supabase/functions
supabase db reset && supabase test db
```

Aturan test:
- Tidak ada test yang memanggil LLM asli di CI. Pakai `shared/llm_fixtures/`.
- Test prompt injection wajib ada dan harus lulus sebelum rilis.
- Setiap bug yang ditemukan setelah rilis mendapat test regresi.
- Golden test untuk `MoneyText`, `TransactionCard`, dan kartu rekap.

---

## 9. CI/CD

| Pemicu | Langkah |
|---|---|
| Pull request | analyze, test, build_runner check, Deno fmt/lint/test, `supabase db reset`, pgTAP, dependency scan |
| Merge ke `main` | deploy migrasi + fungsi ke staging, build APK staging, upload internal |
| Tag `v*` | approval manual, deploy produksi (migrasi → fungsi → aplikasi), build AAB, upload Play internal |

Rahasia: `SUPABASE_ACCESS_TOKEN`, `SUPABASE_DB_PASSWORD`, `LLM_API_KEY`, `REVENUECAT_WEBHOOK_SECRET`, keystore base64, Sentry token. Gunakan environment protection untuk produksi.

---

## 10. Estimasi Kasar

| Fase | Isi | Estimasi ideal (dev-days) | Kalender solo paruh waktu |
|---|---|---|---|
| Fondasi | repo, tema, DB, RLS, sync, parser, LLM, CI | 8–10 | 3 minggu |
| MVP | F0–F8, F15, F18 + hardening | 20–24 | 7–9 minggu |
| V1.1 | F9, F10, F17, F19 | 10–12 | 4–5 minggu |
| V1.2 | F11–F14, F16 + iOS readiness | 14–18 | 5–7 minggu |

Estimasi ini lebih konservatif dari PRD karena sudah memasukkan testing, error state, dan hardening. Kalibrasi setelah 2 minggu pertama; jika melewati 1.5x estimasi, potong scope (contoh: tunda F6 widget atau F13 struk).

---

## 11. Definition of Done Global

Sebuah fitur baru dianggap selesai jika:
- [ ] Semua task di plan fitur tercentang.
- [ ] Unit + widget + integration test lulus di CI.
- [ ] Tidak ada akses data lintas user (diuji dengan 2 akun).
- [ ] Error/offline/loading state punya tampilan dan copy yang jelas.
- [ ] Event analitik fitur tercatat (tanpa nominal/teks).
- [ ] Tidak ada teks/nominal di log.
- [ ] Aksesibilitas: label, kontras, touch target, text scale.
- [ ] Dokumentasi singkat di `docs/` atau komentar kode untuk keputusan non-obvious.
- [ ] Feature flag / kill switch bila fitur memanggil LLM atau uang.
- [ ] Runbook diperbarui bila ada operasi baru (cron, webhook, cleanup).

---

## 12. Cara Memakai Plan Ini

1. Baca master ini dan PRD bagian yang relevan.
2. Buka plan fase untuk **Fondasi/Migrasi/Rilis**, lalu buka file fitur di [`features/`](features/) sesuai urutan. Satu fitur = satu file.
3. Repo belum tentu berupa git repo. Inisialisasi di Task 0.1. Jangan commit langsung ke `main`; buat branch per fase, misalnya `feat/mvp-foundation`, `feat/v1.1`, `feat/v1.2`.
4. Satu task = satu commit. Jangan gabungkan dua task dalam satu commit.
5. Setiap task: tulis test yang gagal → jalankan → implementasi minimal → test lulus → commit.
6. Setelah setiap fitur, jalankan checklist DoD fitur + DoD global.
7. Jangan menambah fitur di luar PRD tanpa memperbarui plan dan PRD.
8. Jika menemukan konflik antara plan dan PRD, PRD menang kecuali konflik itu sudah diputuskan di bagian 2 master ini.
