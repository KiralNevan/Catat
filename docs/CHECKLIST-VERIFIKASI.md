# Checklist Verifikasi

Dokumen ini adalah checklist QA. Gunakan bersama TODO fitur dan plan per fitur:

- **Plan fitur** = satu file per fitur di `docs/superpowers/plans/features/{mvp,v1.1,v1.2}/`.
- **TODO fitur** = tracker pekerjaan spesifik fitur di `docs/todos/`.
- **Checklist ini** = gate umum yang harus lulus sebelum fitur/versi dianggap selesai.

Aturan: **jangan centang tanpa bukti**. Tempel command/hasil atau catatan uji manual di laporan.

---

## 0. Cara Pakai

1. Sebelum mulai fitur, baca bagian **Gate per Fitur**.
2. Setelah FE selesai, cek bagian **Frontend**.
3. Setelah BE selesai, cek bagian **Backend** + **Keamanan**.
4. Setelah integrasi, cek **Integrasi**, **Offline**, dan **DoD**.
5. Sebelum rilis versi, cek checklist rilis versi terkait.
6. Simpan bukti di `docs/test-reports/<fitur>.md` atau `<versi>-release.md`.

---

## 1. Gate per Fitur (Wajib)

### 1.1 Frontend

- [ ] Layar/route bisa dibuka dari navigasi yang benar.
- [ ] State **loading** terlihat dan tidak membuat UI freeze.
- [ ] State **empty** punya copy yang jelas dan aksi.
- [ ] State **error** menjelaskan apa yang terjadi + cara retry.
- [ ] State **offline** jelas; data lokal tetap bisa dibaca/ditulis.
- [ ] State **success** menampilkan data yang benar.
- [ ] State **needs_review** (jika relevan) menampilkan chip + aksi koreksi.
- [ ] Validasi input di UI (panjang, nominal, tanggal) berjalan.
- [ ] Tidak ada `DateTime.now()` tersebar; memakai clock yang bisa di-inject.
- [ ] Nominal memakai `MoneyText`/integer, bukan `double`.
- [ ] Widget/unit test untuk logika dan state utama lulus.
- [ ] Event analitik tercatat tanpa nominal/teks/PII.
- [ ] Aksesibilitas: label ikon, kontras, touch target 48dp, text scale 1.3x.
- [ ] Dark mode tidak rusak.
- [ ] Tidak ada overflow di layar kecil / font besar.

### 1.2 Backend

- [ ] Perubahan skema lewat file migrasi, bukan dashboard.
- [ ] Migrasi bisa diterapkan dari nol (`supabase db reset`).
- [ ] RLS aktif di tabel baru.
- [ ] Policy select/insert/update/delete sesuai kebutuhan; tidak ada `using (true)`.
- [ ] Trigger validasi kepemilikan referensi (wallet/category/goal/recurring/receipt).
- [ ] Edge Function memverifikasi JWT; `user_id` dari token.
- [ ] Body divalidasi Zod; batas panjang/tipe/format.
- [ ] Kuota/rate limit dipanggil sebelum operasi mahal.
- [ ] Error code konsisten; pesan ke pengguna tidak membocorkan detail.
- [ ] LLM tidak punya tool; output divalidasi schema; ID dari closed list.
- [ ] Tidak ada teks/nominal/gambar di log.
- [ ] Test Deno/pgTAP untuk happy path, error, dan dua akun.
- [ ] Deploy ke Supabase lokal/staging berhasil.

### 1.3 Integrasi

- [ ] FE memanggil endpoint yang benar (URL, method, body).
- [ ] Response server dipetakan ke model lokal dengan benar.
- [ ] Data tersimpan di SQLite dan UI ter-update.
- [ ] Refresh/rebuild tidak menghilangkan data.
- [ ] Error server ditampilkan dengan copy yang benar.
- [ ] Retry tidak menggandakan data (idempotensi).
- [ ] Offline → online: antrean diproses, tidak ada data hilang/duplikat.
- [ ] Kill app di tengah proses: data tidak korup.
- [ ] Dua perangkat: edit/delete tersinkron sesuai aturan.
- [ ] Tidak ada regresi fitur sebelumnya (smoke test).

### 1.4 Keamanan

- [ ] Uji dua akun: user A tidak bisa baca/tulis data user B.
- [ ] IDOR: mengganti ID di body/query tidak membuka data lain.
- [ ] `service_role`/API key LLM tidak ada di klien, repo, atau log.
- [ ] `plan`/`premium_until` tidak bisa diubah klien.
- [ ] Input injection (SQL/prompt/CSV) diuji.
- [ ] Prompt injection PRD 13.4 (teks/gambar) tidak mengubah perilaku.
- [ ] Nominal tetap dari parser (bukan LLM) untuk teks/suara.
- [ ] Struk: bucket privat, MIME/magic bytes/ukuran/dimensi divalidasi.
- [ ] File struk terhapus setelah konfirmasi/24 jam.
- [ ] Log tidak memuat PII.
- [ ] Dependency scan tidak menemukan kritis.
- [ ] Supabase Security Advisor tidak menemukan kritis.

### 1.5 Offline & Performa

- [ ] Fitur inti bisa dibuka tanpa internet.
- [ ] Capture offline masuk antrean dan diproses saat online.
- [ ] Ringkasan/daftar tetap benar saat offline.
- [ ] Tidak ada spinner tanpa akhir saat offline.
- [ ] Query utama < 100 ms untuk 10.000 transaksi.
- [ ] Scroll 200 kartu tanpa jank.
- [ ] Cold start < 2 detik di perangkat mid-range.
- [ ] Tidak ada memory leak obvious (chart/animasi).

### 1.6 DoD Fitur

- [ ] Semua checkbox TODO fitur tercentang.
- [ ] Semua command wajib lulus.
- [ ] Checklist 1.1–1.5 lulus.
- [ ] Dokumentasi/runbook diperbarui jika perlu.
- [ ] Tidak ada known blocker.
- [ ] Status TODO → `✅ Selesai`.

---

## 2. Checklist Rilis MVP

**Prasyarat:** F0–F8 (termasuk F8.1 pemindahan dana), F15, F18 semua
`✅ Selesai`.

### 2.1 Regresi

- [ ] Onboarding → capture teks → suara → edit → hapus → ringkasan.
- [ ] Dompet, pemasukan, saldo, pemindahan dana antar dompet.
- [ ] Kunci aplikasi, widget, pengingat.
- [ ] Hapus akun + data hilang.
- [ ] Offline → online tanpa duplikat.
- [ ] Dua perangkat: sync edit/delete.
- [ ] Tidak ada regresi setelah upgrade versi.

### 2.2 Keamanan

- [ ] Checklist keamanan global bagian 5 lulus.
- [ ] RLS dua akun untuk semua tabel MVP.
- [ ] Security Advisor bersih.
- [ ] Tidak ada secret di APK/AAB/repo.
- [ ] Build rilis obfuscate + simbol Sentry.
- [ ] `allowBackup=false`, HTTP polos dilarang.
- [ ] Hapus akun menghapus semua data + storage.

### 2.3 Kualitas

- [ ] `flutter analyze` bersih.
- [ ] `flutter test` hijau.
- [ ] `deno fmt/lint/test` hijau.
- [ ] `supabase db reset` + `supabase test db` hijau.
- [ ] Crash-free sessions ≥ 99% di internal testing.
- [ ] Tidak ada ANR/crash blocker.

### 2.4 Play Store

- [ ] Branding BilangAja: ikon, nama, splash, widget, dark mode.
- [ ] Checklist Play Store bagian 6 lulus.
- [ ] Internal testing 5+ penguji.
- [ ] Closed testing 12+ penguji / 14 hari (sesuai kebijakan terbaru).
- [ ] Listing, screenshot, ikon, deskripsi, privacy URL, Data safety.
- [ ] Content rating.
- [ ] Staged rollout 5–10% → pantau.

### 2.5 Operasional

- [ ] Sentry/PostHog menerima event.
- [ ] Alert biaya LLM + error 5xx.
- [ ] Backup DB harian; restore diuji.
- [ ] Runbook rollback/matikan LLM/rotasi kunci.
- [ ] Support email/FAQ.
- [ ] Biaya LLM < Rp3.000/pengguna aktif/bulan pada data uji.

### Gate MVP

- [ ] Semua 2.1–2.5 tercentang.
- [ ] Catatan rilis di `docs/test-reports/mvp-release.md`.
- [ ] Status TODO MVP → `✅ MVP Selesai`.

---

## 3. Checklist Rilis V1.1

**Prasyarat:** F9, F10, F17, F19 `✅ Selesai`.

### 3.1 Regresi

- [ ] Semua checklist MVP bagian 2.1 lulus.
- [ ] Budget: progress, banner 80/100, edit/hapus.
- [ ] Recurring: catch-up 2 bulan, Feb/31, pause/hapus.
- [ ] Premium: beli, restore, cancel, expiration.
- [ ] Streak: grace mingguan, badge, share card.
- [ ] Tidak ada regresi pada fitur MVP.

### 3.2 Billing

- [ ] Produk Play Console aktif; harga benar.
- [ ] RevenueCat entitlement `premium` benar.
- [ ] Webhook signature diverifikasi.
- [ ] Event duplikat tidak menggandakan status.
- [ ] `profiles.plan`/`premium_until` hanya berubah dari webhook.
- [ ] Restore purchases berfungsi.
- [ ] Grace period/expiration diuji.
- [ ] Kebijakan pembayaran digital dipatuhi.

### 3.3 Data

- [ ] RLS `budgets`, `recurring_rules`, `billing_events` dua akun.
- [ ] Unique index recurring mencegah duplikat.
- [ ] Budget/recurring sync lintas perangkat.
- [ ] Tidak ada data billing sensitif di log.

### 3.4 Rilis

- [ ] Migrasi ke staging; deploy `billing-webhook`.
- [ ] Build AAB produksi.
- [ ] Staged rollout 5% → 20% → 50% → 100%.
- [ ] Pantau crash/5xx/biaya.
- [ ] Runbook billing diperbarui.
- [ ] Catatan rilis di `docs/test-reports/v11-release.md`.

### Gate V1.1

- [ ] Semua 3.1–3.4 tercentang.
- [ ] Status TODO V1.1 → `✅ V1.1 Selesai`.

---

## 4. Checklist Rilis V1.2

**Prasyarat:** F11–F14, F16, iOS `✅ Selesai`.

### 4.1 Regresi

- [ ] Semua checklist MVP + V1.1 lulus.
- [ ] Ask: pertanyaan biasa, perbandingan, out-of-scope.
- [ ] Insight: angka traceable, cache, premium.
- [ ] Receipt: parse, preview, konfirmasi, cleanup.
- [ ] Export: CSV/PDF, formula injection, share.
- [ ] Goals: progress, income diabaikan, hapus transaksi.
- [ ] Tidak ada regresi fitur lama.

### 4.2 AI & Angka

- [ ] Semua angka di Ask/Insight berasal dari SQL.
- [ ] Prompt injection teks/gambar lulus.
- [ ] LLM tidak punya tool/SQL bebas.
- [ ] Closed list kategori/dompet.
- [ ] Nominal struk divalidasi + dikonfirmasi.
- [ ] Sanitasi angka insight berfungsi.
- [ ] Biaya LLM per fitur < target.

### 4.3 Struk & Storage

- [ ] Bucket privat; policy per user.
- [ ] Validasi path, magic bytes, ukuran, dimensi.
- [ ] File dihapus setelah konfirmasi/24 jam.
- [ ] Cleanup job berjalan + alert jika gagal.
- [ ] Nomor rekening tidak di log.
- [ ] User lain tidak bisa akses file.

### 4.4 Ekspor

- [ ] CSV terbuka di Excel/Sheets tanpa eksekusi rumus.
- [ ] PDF benar.
- [ ] File tidak diunggah ke server.
- [ ] Peringatan privasi tampil.
- [ ] Premium gate benar.

### 4.5 iOS

- [ ] Sign in with Apple.
- [ ] Privacy labels.
- [ ] TestFlight internal/external.
- [ ] App Review notes.
- [ ] Tidak ada blocker review.
- [ ] Perilaku sama dengan Android untuk fitur inti.

### 4.6 Rilis

- [ ] Migrasi V1.2 ke staging; deploy semua fungsi baru.
- [ ] `pg_cron` cleanup aktif dan diuji.
- [ ] RLS `goals`, `receipts`, `insights` dua akun.
- [ ] Build AAB + iOS; staged rollout.
- [ ] Runbook cleanup/biaya/rollback.
- [ ] Catatan rilis di `docs/test-reports/v12-release.md`.

### Gate V1.2

- [ ] Semua 4.1–4.6 tercentang.
- [ ] Status TODO V1.2 → `✅ V1.2 Selesai`.

---

## 5. Checklist Keamanan Global

- [ ] RLS aktif di semua tabel `public`.
- [ ] Tidak ada tabel tanpa policy yang tidak sengaja.
- [ ] Uji dua akun untuk setiap tabel baru.
- [ ] `user_id` selalu dari JWT.
- [ ] Trigger kepemilikan referensi aktif.
- [ ] `service_role` hanya di Edge Function.
- [ ] API key LLM hanya di secret server.
- [ ] Tidak ada secret di repo/APK/log.
- [ ] Zod di semua input fungsi.
- [ ] Kuota atomik; uji permintaan paralel.
- [ ] `plan`/`premium_until` tidak bisa diubah klien.
- [ ] Webhook signature + idempotensi.
- [ ] Prompt injection teks/gambar lulus.
- [ ] Output LLM divalidasi schema + closed list.
- [ ] Nominal teks/suara dari parser.
- [ ] Struk: path, MIME, magic bytes, ukuran, dimensi.
- [ ] Storage privat + cleanup.
- [ ] CSV injection dicegah.
- [ ] Log hanya metadata.
- [ ] Build obfuscate; `allowBackup=false`; no cleartext.
- [ ] Dependency scan bersih.
- [ ] Security Advisor bersih.
- [ ] Hapus akun menghapus semua data + storage.
- [ ] 2FA operator (Supabase, GitHub, Play, LLM, domain).
- [ ] Backup/restore diuji.
- [ ] Prosedur rotasi kunci ada.

---

## 6. Checklist Play Store

- [ ] Akun Play Console terdaftar + verifikasi identitas.
- [ ] Application ID final (bukan `id.kiral.catat` sementara) — rename sebelum rilis.
- [ ] Ikon, feature graphic, screenshot (phone + tablet jika perlu).
- [ ] Deskripsi singkat/panjang, kata kunci.
- [ ] Kebijakan privasi URL publik.
- [ ] Formulir Data safety akurat.
- [ ] Content rating.
- [ ] Target API level terbaru.
- [ ] Track internal testing.
- [ ] Closed testing sesuai kebijakan terbaru.
- [ ] Staged rollout.
- [ ] Support email.
- [ ] Halaman "hapus akun" jelas di listing/kebijakan.
- [ ] Tidak ada klaim finansial menyesatkan.
- [ ] Pembayaran digital memakai Play Billing.

---

## 7. Checklist App Store

- [ ] Apple Developer Program aktif.
- [ ] Bundle ID final.
- [ ] Sign in with Apple jika ada login sosial.
- [ ] Privacy nutrition labels.
- [ ] Kebijakan privasi URL publik.
- [ ] Permission strings (mikrofon, kamera, foto) jelas.
- [ ] TestFlight internal + external.
- [ ] App Review notes: LLM, data, akun anonim, hapus akun.
- [ ] In-App Purchase produk + sandbox.
- [ ] Tidak ada link pembayaran eksternal yang melanggar kebijakan.
- [ ] Screenshot + deskripsi.
- [ ] Tidak ada crash blocker.
- [ ] Uji di perangkat fisik (Face ID, kamera, notifikasi).

---

## 8. Checklist Performa

- [ ] Cold start < 2 detik (mid-range).
- [ ] Warm start < 1 detik.
- [ ] Query ringkasan < 100 ms untuk 10.000 transaksi.
- [ ] Scroll 200 kartu tanpa jank.
- [ ] Grafik tidak memblokir UI.
- [ ] Ukuran AAB/APK wajar (< 30 MB).
- [ ] Tidak ada memory leak di chart/share card.
- [ ] Battery: tidak ada polling agresif.
- [ ] Network: tidak ada request berulang tanpa backoff.
- [ ] Gambar struk dikompres sebelum upload.

---

## 9. Command Verifikasi

Jalankan sebelum merge:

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

Build rilis:

```bash
cd app && flutter build appbundle --release --flavor prod \
  --dart-define-from-file=env/prod.json \
  --obfuscate --split-debug-info=build/symbols
```

Cek secret:

```bash
git grep -nE "service_role|sk-|LLM_API_KEY|REVENUECAT_WEBHOOK_SECRET" -- . ':!*.md'
```

Cek TODO tersisa:

```bash
git grep -n "\- \[ \]" docs/todos
```

---

## 10. Format Laporan Verifikasi

Simpan di `docs/test-reports/<nama>.md`:

```md
# Verifikasi <Fitur/Versi>

Tanggal:
Perangkat/OS:
Build/commit:

## Hasil

| Area | Hasil | Bukti |
|---|---|---|
| Unit test | Lulus | `flutter test` — 128 passed |
| RLS dua akun | Lulus | `supabase test db` — 24 passed |
| Offline → online | Lulus | manual, airplane mode |
| Prompt injection | Lulus | 10 kasus PRD 13.4 |
| Performa | Lulus | cold start 1.6s |

## Temuan

- ...

## Keputusan

- ...
```
