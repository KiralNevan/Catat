# AGENTS.md — Proyek BilangAja (bilangaja.com, codename `catat`)

Dokumen ini adalah aturan kerja untuk agent yang mengeksekusi proyek ini. Aturan global di `~/.config/opencode/AGENTS.md` tetap berlaku. Untuk urusan git, aturan global menang. Untuk alur kerja produk, dokumen ini menang.

---

## 1. Konteks Proyek

- **Produk:** **BilangAja** (domain `bilangaja.com`, cadangan `bilangaja.id`) — aplikasi mobile pencatat keuangan Gen Z berbasis percakapan (teks, suara, foto), maskot **Aja**. Wordmark logo tetap huruf kecil `bilangaja.com` dengan titik koin.
- **Codename internal:** `catat` (nama paket Dart dan namespace Android tetap `catat`; jangan disamakan dengan merek).
- **Merek:** semua string merek ada di `app/lib/core/config/branding.dart`, token visual di `app/lib/core/theme/`, dan panduan di `docs/branding/bilangaja.md`. `applicationId` rilis: `com.bilangaja.app`; dev: `com.bilangaja.app.dev`; scheme deep link: `bilangaja://`.
- **Status saat ini:** seluruh fitur MVP (F0–F8, F15, F18) selesai dan sudah masuk `main`. Sedang menyiapkan rilis MVP (rebranding bilangaja.com, signing, Play Console).
- **Target pertama:** Android MVP untuk closed testing. iOS menyusul di V1.2.
- **Prinsip:** offline-first, nominal dihitung kode (bukan LLM), koreksi satu tap, aman secara default, scope sempit dulu.

---

## 2. Dokumen Sumber Kebenaran

Baca dokumen ini sebelum mulai kerja:

| Dokumen | Fungsi |
|---|---|
| `PRD-pencatat-keuangan-llm.md` | Spesifikasi produk. Jika plan bertentangan dengan PRD, PRD menang kecuali gap sudah diputuskan di master plan bagian 2. |
| `docs/superpowers/plans/2026-12-09-pencatat-keuangan-llm-master.md` | Arsitektur, constraint global, keputusan penutup gap, urutan migrasi, sync, LLM, keamanan, CI/CD. |
| `docs/superpowers/plans/features/README.md` | Index plan per fitur. **Satu fitur = satu file**; mulai dari sini untuk detail fitur. |
| `docs/superpowers/plans/2026-12-09-pencatat-keuangan-llm-mvp.md` | Fondasi + index fitur + hardening/rilis MVP. |
| `docs/superpowers/plans/2026-12-09-pencatat-keuangan-llm-v1.1.md` | Migrasi + index fitur + rilis V1.1. |
| `docs/superpowers/plans/2026-12-09-pencatat-keuangan-llm-v1.2.md` | Migrasi + index fitur + iOS + rilis V1.2. |
| `docs/todos/README.md` | Aturan dan urutan eksekusi. |
| `docs/todos/mvp.md` | TODO per fitur MVP. |
| `docs/todos/v1.1.md` | TODO per fitur V1.1. |
| `docs/todos/v1.2.md` | TODO per fitur V1.2. |
| `docs/CHECKLIST-VERIFIKASI.md` | Checklist verifikasi fitur dan rilis. |

Plan fitur disimpan terpisah: `docs/superpowers/plans/features/mvp/F*.md`, `features/v1.1/F*.md`, dan `features/v1.2/F*.md`. Satu fitur = satu file. Jangan menyalin detail plan ke kode tanpa membaca file fitur terkait; plan memuat signature, schema, dan edge case yang harus diikuti.

---

## 3. Aturan Eksekusi Utama

1. **Satu fitur sampai selesai, baru lanjut fitur berikutnya.** Jangan mengerjakan dua fitur sekaligus, kecuali fondasi awal.
2. **Urutan per fitur: Frontend → Backend → Validasi.** Frontend dibangun dengan state lokal/mock, lalu backend disambungkan, lalu validasi end-to-end.
3. **Fondasi adalah pengecualian.** Fondasi (repo, tema, Drift, parser, schema, RLS, LLM client, CI) harus ada lebih dulu. Fondasi tetap dipecah FE → BE → validasi di `docs/todos/mvp.md`.
4. **Jangan mulai fitur berikutnya sebelum gate fitur sekarang tercentang semua.** Gate ada di akhir setiap fitur di file TODO.
5. **Update todo setiap kali menyelesaikan task.** Centang `[x]`, ubah baris `Status:`, dan tambahkan catatan singkat jika ada penyimpangan.
6. **Bukti sebelum klaim selesai.** Jalankan test/command yang relevan dan tempel hasilnya di catatan task atau laporan. Jangan menulis "selesai" tanpa bukti.
7. **Test dulu, lalu implementasi.** Untuk logika baru: tulis test yang gagal → jalankan → implementasi minimal → test lulus → commit.
8. **Jangan diam-diam menyimpang dari plan.** Jika menemukan gap, catat di TODO/plan, jelaskan keputusan, baru lanjut. Jika keputusan mengubah arsitektur, update master plan.
9. **Jangan mengubah PRD tanpa diminta.** Jika perlu klarifikasi, tulis pertanyaan di TODO atau tanya pengguna.
10. **Jangan menambah fitur di luar PRD.** Scope creep adalah risiko utama proyek solo.

---

## 4. Urutan Fitur yang Wajib Diikuti

### MVP

```
0. Fondasi (wajib)
1. F0  Onboarding dan akun
2. F1  Catat lewat teks
3. F2  Catat lewat suara
4. F4  Daftar transaksi dan koreksi
5. F3  Kategori otomatis dan belajar dari koreksi
6. F5  Ringkasan bulanan
7. F8  Dompet dan pemasukan
8. F15 Kunci aplikasi (PIN/biometrik)
9. F6  Widget dan shortcut
10. F7 Pengingat harian
11. F18 Hapus akun dan privasi
12. Rilis MVP (closed testing)
```

Alasan urutan:
- F4 sebelum F3 karena F3 membutuhkan sheet koreksi transaksi dari F4.
- F15 sebelum F6 karena widget harus menghormati app lock.
- F18 terakhir sebelum rilis agar semua data yang perlu dihapus sudah ada.

### V1.1

```
1. F9  Anggaran per kategori
2. F10 Transaksi berulang
3. F17 Langganan premium
4. F19 Streak, lencana, dan rekap bagikan
5. Rilis V1.1 (produksi)
```

### V1.2

```
1. F11 Tanya jawab dengan data sendiri
2. F12 Insight mingguan
3. F13 Scan struk dan screenshot m-banking
4. F14 Ekspor data
5. F16 Target tabungan
6. Kesiapan iOS
7. Rilis V1.2
```

Jangan mengubah urutan tanpa memperbarui file TODO dan menjelaskan alasannya.

---

## 5. Stack dan Konvensi

### 5.1 Stack

- **Mobile:** Flutter 3.x, Dart, Riverpod, Drift (SQLite), `go_router`.
- **Backend:** Supabase (PostgreSQL, Auth, Edge Functions/Deno, Storage).
- **Validasi:** Zod di Edge Functions, pgTAP untuk RLS/SQL, `flutter_test`/`mocktail` untuk klien.
- **LLM:** model murah via `_shared/llm.ts`; structured JSON; tanpa tool.
- **Observability:** Sentry (crash), PostHog (event non-sensitif).
- **CI:** GitHub Actions.
- **Billing:** RevenueCat + Google Play Billing; App Store nanti.

### 5.2 Uang dan Waktu

- Nominal rupiah **integer** (`bigint`), tanpa desimal. Format tampilan `Rp25.000`.
- Database menyimpan `timestamptz` UTC. Tampilan mengikuti `profiles.timezone` (default `Asia/Jakarta`).
- Jangan memakai `double` untuk uang.
- Tanggal periode ringkasan/budget dihitung di klien dengan helper yang diuji, bukan `DateTime.now()` tersebar.

### 5.3 ID dan Idempotensi

- Transaksi memakai `client_id` UUID v4 dari klien + `item_index`.
- Transaksi berulang memakai UUID v5 deterministik dari `rule_id:due_date`.
- Jangan mengirim `user_id` dari klien; server mengambil dari JWT.
- Semua hapus transaksi adalah soft delete (`deleted_at`).

### 5.4 Batas Input

- Teks maksimal 500 karakter.
- Maksimal 10 transaksi per kalimat.
- Nominal `> 0` dan `< 100.000.000.000`.
- Pattern merchant 2–40 karakter, hanya huruf/angka/spasi/tanda hubung.
- Pertanyaan Tanya maksimal 300 karakter.

### 5.5 Kode Error

Gunakan kode konsisten: `400 invalid_input`, `401 unauthorized`, `403 forbidden`, `403 premium_required`, `404 not_found`, `409 conflict`, `413 too_large`, `429 quota_exceeded`, `502 llm_unavailable`, `500 internal`.

Pesan ke pengguna berbahasa Indonesia dan menjelaskan langkah berikutnya. Detail teknis hanya di log server.

### 5.6 Struktur Kode

```
app/lib/
  core/{config,theme,db,api,sync,parser,security,analytics,widgets}/
  features/{onboarding,capture,transactions,summary,wallets,budget,
            recurring,ask,insights,receipt,export,goals,premium,streak,
            notifications,widget_bridge,settings,security}/
supabase/
  migrations/
  functions/_shared/
  functions/{parse-transaction,parse-receipt,confirm-receipt,ask-data,
             weekly-insight,delete-account,billing-webhook,cleanup-receipts}/
  tests/
shared/
  parser_cases.json
  llm_fixtures/
```

Aturan:
- `core/` tidak mengimpor `features/`.
- `features/A` tidak mengimpor `features/B`; komunikasi lewat provider atau `core/`.
- Widget tidak memanggil `Supabase.instance` langsung; gunakan `core/api`.
- Widget tidak menulis SQL; gunakan DAO.
- Satu file maksimal ~300 baris; pecah jika lebih.

---

## 6. Workflow Per Fitur

Sebelum mulai, buka file fitur yang sesuai di `docs/superpowers/plans/features/{mvp,v1.1,v1.2}/`. File itu memuat detail teknis fitur tersebut; jangan mengerjakan dari TODO saja.

### 6.1 Frontend (FE)

Tujuan: fitur bisa dipakai dengan data lokal/mock, semua state terlihat.

- Buat route/layar dan state Riverpod.
- Buat tabel/DAO Drift jika fitur menyimpan data lokal.
- Gunakan interface/fake untuk API backend; jangan menunggu backend selesai.
- Tangani state: loading, empty, error, offline, success, needs_review.
- Tulis widget/unit test.
- Tambahkan event analitik non-sensitif.
- Cek aksesibilitas: label, kontras, touch target, text scale.
- **Selesai FE jika:** layar bisa dibuka, semua state bisa dipicu lewat fake, test lulus.

### 6.2 Backend (BE)

Tujuan: data, aturan, dan keamanan server siap.

- Tulis migrasi SQL (bukan ubah dashboard).
- Aktifkan RLS dan policy untuk tabel baru.
- Tambahkan trigger validasi kepemilikan (`wallet_id`, `category_id`, `goal_id`, `recurring_rule_id`, `receipt_id`).
- Tulis/ubah Edge Function dengan Zod, auth, quota, dan error code.
- Pastikan LLM tidak punya tool dan tidak menerima data di luar kebutuhan.
- Tulis test Deno/pgTAP.
- Deploy ke Supabase lokal/staging.
- **Selesai BE jika:** endpoint/DB bisa dipakai, test lulus, RLS dua akun lulus.

### 6.3 Validasi

Tujuan: membuktikan FE + BE bekerja bersama dan aman.

- Integration test: FE → BE → data tersimpan → UI berubah.
- Uji offline → online dan retry.
- Uji dua akun untuk RLS/IDOR.
- Uji input invalid, batas panjang, nominal, dan prompt injection.
- Uji manual di perangkat Android (dan iOS jika relevan).
- Cek tidak ada teks/nominal/PII di log.
- Update checklist verifikasi dan TODO.
- **Selesai validasi jika:** semua test dan checklist fitur tercentang, tidak ada blocker.

### 6.4 Gate Fitur

Fitur baru boleh dianggap selesai jika:

- [ ] Semua task FE, BE, dan Validasi di TODO tercentang.
- [ ] Semua test wajib lulus.
- [ ] Checklist verifikasi fitur lulus.
- [ ] Definition of Done global lulus.
- [ ] Tidak ada known blocker.
- [ ] Status di TODO diubah menjadi `✅ Selesai`.

**Jangan mulai fitur berikutnya sebelum gate ini selesai.**

---

## 7. Testing

Aturan:
- Tidak ada test yang memanggil LLM asli di CI. Gunakan `shared/llm_fixtures/`.
- Parser Dart dan TypeScript wajib lulus `shared/parser_cases.json`.
- RLS wajib diuji dengan dua akun; bukan hanya dengan anon key.
- Setiap bug yang ditemukan setelah rilis mendapat test regresi.
- Golden test untuk `MoneyText`, `TransactionCard`, dan kartu rekap.

Command wajib sebelum merge:

```bash
cd app && dart run build_runner build --delete-conflicting-outputs
cd app && flutter analyze
cd app && flutter test
deno fmt --check supabase/functions
deno lint supabase/functions
deno test --allow-env --allow-net supabase/functions
supabase db reset
supabase test db
```

Untuk fitur yang menyentuh UI, tambahkan integration test atau checklist manual di TODO.

---

## 8. Keamanan

Aturan keras:
- **Jangan pernah** menaruh `service_role`, API key LLM, atau secret webhook di aplikasi, repo, atau log.
- RLS aktif di semua tabel `public`.
- `user_id` selalu dari JWT, bukan body/query.
- Validasi kepemilikan referensi di database, bukan hanya di UI.
- Semua input Edge Function divalidasi Zod.
- LLM tidak punya tool, tidak menulis SQL, dan tidak menerima data pengguna lain.
- Nominal untuk teks/suara hanya dari parser deterministik.
- Struk: bucket privat, validasi MIME/magic bytes/ukuran/dimensi, hapus setelah konfirmasi/24 jam.
- Prompt injection diuji dengan daftar PRD 13.4, termasuk gambar struk.
- Log hanya metadata; jangan log teks, nominal, email, atau isi struk.
- Webhook billing memverifikasi signature dan idempoten.
- Status premium hanya dari server (`profiles.plan`, `profiles.premium_until`), bukan klien.
- Build rilis: `--obfuscate --split-debug-info`; `allowBackup=false`; larang HTTP polos.
- Aktifkan 2FA di Supabase, GitHub, Play Console, LLM provider, dan domain.
- Jalankan Supabase Security Advisor sebelum rilis.

Detail lengkap ada di master plan bagian 7 dan PRD bagian 9.

---

## 9. Git

Aturan global tetap berlaku:

1. Cek `git status -sb`.
2. Buat branch sebelum staging: `feat/mvp-foundation`, `feat/mvp-capture`, `feat/v1.1-budget`, dst.
3. Stage path yang berubah saja; **jangan** `git add -A` atau `git add .`.
4. Commit dengan pesan jelas, contoh:
   - `feat(capture): add optimistic transaction card`
   - `feat(api): add idempotent parse-transaction`
   - `test(rls): add two-account isolation tests`
   - `fix(sync): prevent duplicate pending captures`
5. Push branch dan buka PR. Jangan push langsung ke `main`.
6. Jangan `git push --force` ke branch bersama.
7. Jika repo belum diinisialisasi, lakukan di Task 0.1 dengan branch kerja, bukan `main`.

Satu task = satu commit. Jangan mencampur FE, BE, dan validasi dalam satu commit besar kecuali benar-benar terkait.

---

## 10. Definition of Done Global

Fitur selesai jika:

- [ ] Semua TODO fitur tercentang.
- [ ] Test unit/widget/integration lulus.
- [ ] RLS dua akun lulus (jika ada data baru).
- [ ] Error/offline/loading state jelas.
- [ ] Event analitik fitur tercatat tanpa nominal/teks.
- [ ] Tidak ada PII di log.
- [ ] Aksesibilitas dasar lulus.
- [ ] Dokumentasi/runbook diperbarui jika ada operasi baru.
- [ ] Tidak ada known blocker.
- [ ] Status TODO diubah menjadi `✅ Selesai`.

DoD versi ada di `docs/CHECKLIST-VERIFIKASI.md`.

---

## 11. Komunikasi dan Pelaporan

Saat melaporkan progress, sebutkan:

1. Fitur dan fase yang sedang dikerjakan.
2. Task yang selesai (dengan bukti test/command).
3. Task berikutnya.
4. Blocker atau keputusan yang perlu diambil pengguna.
5. File yang berubah.

Jangan melaporkan "selesai" jika gate fitur belum lulus. Jangan menyembunyikan test yang gagal.

---

## 12. Jika Ragu

Urutan pengambilan keputusan:

1. PRD.
2. Master plan bagian 2 (gap resolution) dan global constraints.
3. Plan fase untuk detail teknis.
4. TODO fitur.
5. Jika masih ambigu, tanya pengguna dan catat pertanyaannya di TODO.

Jangan mengarang keputusan produk atau keamanan tanpa persetujuan.
