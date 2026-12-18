# TODO MVP — Fondasi + F0–F8, F15, F18

**Aturan:** kerjakan satu fitur sampai gate `✅ Selesai`, baru lanjut fitur berikutnya. Urutan per fitur: **FE → BE → Validasi**.

**Plan fase:** [`../superpowers/plans/2026-12-09-pencatat-keuangan-llm-mvp.md`](../superpowers/plans/2026-12-09-pencatat-keuangan-llm-mvp.md)
**Plan per fitur:** [`../superpowers/plans/features/README.md`](../superpowers/plans/features/README.md)

**Status keseluruhan:** 🟪 Rilis MVP — semua fitur ✅; branding BilangAja ✅; UX restructure ✅; hardening + transfer ✅; berikutnya closed testing + produksi

---

## 0. Fondasi (wajib, pengecualian urutan)

**Status:** ✅ Selesai (0F.1–0F.7 + 0B.1–0B.8 + validasi + CI hijau)
**Depends on:** —
**Plan:** [Task 0.1–0.9](../superpowers/plans/2026-12-09-pencatat-keuangan-llm-mvp.md#fase-0--fondasi)

Fondasi dikerjakan sekali di awal. Frontend dan backend fondasi boleh berjalan berurutan; validasi dilakukan setelah keduanya siap.

### FE — Fondasi klien

- [x] 0F.1 Scaffold Flutter `app/`, flavor `dev`/`staging`/`prod`, `env.dart`, `branding.dart`.
- [x] 0F.2 Design token + tema terang/gelap + komponen `MoneyText`, `TransactionCard`, `StatusChip`, `PrimaryButton`.
- [x] 0F.3 Drift database + tabel `transactions`, `wallets`, `categories`, `pending_captures`, `sync_meta`, `sync_outbox` + DAO.
- [x] 0F.4 Sync engine skeleton + outbox + fake `EdgeClient`; test offline/pending.
- [x] 0F.5 Parser Dart + `shared/parser_cases.json`; test semua kasus PRD 13.3.
- [x] 0F.6 Router/shell + Sentry/PostHog hooks + event sanitization.
- [x] 0F.7 `flutter analyze` dan `flutter test` hijau; build APK debug `dev` sukses.

### BE — Fondasi server

- [x] 0B.1 `supabase init`, config lokal, env contoh, `.gitignore` aman.
- [x] 0B.2 Migrasi `20261209000100_init.sql`: semua tabel MVP + index + trigger `updated_at`.
- [x] 0B.3 Seed kategori global **di migrasi** (bukan hanya `seed.sql`).
- [x] 0B.4 Migrasi RLS + `handle_new_user` + `seed_user_defaults` + `consume_quota` + trigger kepemilikan.
- [x] 0B.5 Parser TypeScript + test fixture yang sama dengan Dart.
- [x] 0B.6 `_shared/llm.ts`, prompt, schema Zod, retry/timeout, logging metadata.
- [x] 0B.7 CI GitHub Actions: Flutter, Deno, Supabase reset + pgTAP.
- [x] 0B.8 `supabase db reset`, `supabase test db`, `deno test` hijau.

### Validasi — Fondasi

- [x] 0V.1 `flutter analyze`, `flutter test`, `dart run build_runner build --delete-conflicting-outputs`.
- [x] 0V.2 `deno fmt --check`, `deno lint`, `deno test`.
- [x] 0V.3 `supabase db reset` + `supabase test db`; RLS dua akun dasar lulus.
- [x] 0V.4 Build APK debug berhasil; tidak ada secret di repo/APK.
- [x] 0V.5 Catat versi Flutter/Deno/Supabase di `docs/test-reports/foundation.md`.

### Gate Fondasi

- [x] Semua checkbox FE, BE, Validasi tercentang.
- [x] CI PR hijau (Flutter, Deno, Database).
- [x] Tidak ada blocker.
- [x] Status → `✅ Selesai`, baru mulai F0.

**Bukti validasi (2026-12-09):**
- `flutter analyze` — No issues found.
- `flutter test` — 46 tests passed.
- `dart run build_runner build` — 110 outputs, sukses.
- `flutter build apk --debug --flavor dev --dart-define-from-file=env/dev.json` — sukses; `app/build/app/outputs/flutter-apk/app-dev-debug.apk` (179.505.758 bytes).
- `deno fmt --check`, `deno lint`, `deno test` — 27 tests passed.
- `supabase db reset`, `supabase test db` — 3 files / 32 tests passed.
- `supabase db lint` — No schema errors found.
- CI GitHub Actions run `48297391542` — Flutter, Deno, Database hijau.
- Detail: `docs/test-reports/foundation.md`.

---

## 1. F0 — Onboarding dan akun

**Status:** ✅ Selesai (Google link, uji 5 orang, dan timing dikonfirmasi pengguna)
**Depends on:** Fondasi
**Plan:** [F0](../superpowers/plans/features/mvp/F0-onboarding-dan-akun.md)

### FE — Onboarding

- [x] F0F.1 Tiga halaman onboarding + contoh yang bisa ditap ("makan siang 25rb").
- [x] F0F.2 Session anonim: bootstrap profil, retry jika trigger terlambat, state loading/error.
- [x] F0F.3 Pemilih nada (`serius`/`santai`/`galak`) + jam pengingat; simpan lokal & profil.
- [x] F0F.4 Sheet upgrade akun (Google + email OTP) setelah transaksi ke-3; opsi "Nanti".
- [x] F0F.5 Layar Profil dasar + tombol keluar.
- [x] F0F.6 Widget/unit test onboarding; test data tetap ada setelah upgrade (fake auth).
- [x] F0F.7 Event analitik `onboarding_started/completed`, `anonymous_upgraded` tanpa PII.

### BE — Auth dan seed

- [x] F0B.1 Aktifkan Anonymous Sign-Ins, Google OAuth, email OTP; redirect allow-list; rate limit OTP.
- [x] F0B.2 Trigger `auth.users` → `profiles` + `seed_user_defaults` (kategori + 3 dompet).
- [x] F0B.3 RLS `profiles` select own; grant update hanya `timezone`, `tone`, `payday_day`, `llm_consent_at`.
- [x] F0B.4 Verifikasi alur link anonymous → Google/email; fallback merge jika SDK tidak mendukung. **(email smoke PASS; Google link PASS di HP)**
- [x] F0B.5 Test auth: OTP limit, token valid, profil otomatis, data anonim tidak hilang. **(OTP salah 403; rate limit config)**


### Validasi — F0

- [x] F0V.1 Pengguna baru bisa mencatat tanpa login; transaksi pertama < 60 detik. **(dikonfirmasi pengguna)**
- [x] F0V.2 Upgrade Google/OTP mempertahankan transaksi anonim. **(Google link PASS di HP; 2 transaksi tetap, total Rp43.000)**
- [x] F0V.3 OTP salah/berlebih diblokir dengan pesan jelas. (OTP salah = 403; rate limit aktif)
- [x] F0V.4 Test manual 5 orang; catat hasil di `docs/test-reports/f0.md`. **(dikonfirmasi pengguna)**
- [x] F0V.5 Tidak ada token/PII di log.

### Gate F0

- [x] Semua FE, BE, Validasi tercentang.
- [x] Test auth + RLS profil lulus.
- [x] Status → `✅ Selesai`, baru mulai F1.

**Bukti validasi (2026-12-09):**
- `flutter analyze` — No issues found.
- `flutter test` — 54 tests passed.
- `deno fmt --check`, `deno lint`, `deno test` — 27 tests passed.
- `supabase db reset`, `supabase test db` — 32 tests passed.
- `scripts/auth-smoke.ts` — anonymous sign-in, profil otomatis, 15 kategori, 3 dompet, transaksi tetap ada setelah email ditautkan, OTP salah 403.
- `scripts/google-oauth-smoke.ts` — sign-in dan link-identity 302 ke `accounts.google.com`; `client_id`/`redirect_uri` valid.
- Manual HP Infinix X678B — Google account picker → consent → deep link `catat://login-callback` → Profil menampilkan **Akun tertaut**; 2 transaksi anonim tetap ada.
- `flutter build apk --debug --flavor dev` — sukses.
- Detail: `docs/test-reports/f0.md`.

---

## 2. F1 — Catat lewat teks

**Status:** ✅ Selesai (manual Android + OpenCode Go kategori Makanan PASS)
**Depends on:** F0
**Plan:** [F1](../superpowers/plans/features/mvp/F1-catat-lewat-teks.md)

### FE — Capture

- [x] F1F.1 Layar Catat: input multiline 500 karakter, tombol kirim, placeholder mic/kamera.
- [x] F1F.2 `CaptureController` state machine: idle → parsing → saved/needs_review/failed.
- [x] F1F.3 Kartu optimistis "Memproses…" + simpan `PendingCapture` & baris lokal sebelum API.
- [x] F1F.4 Parser lokal untuk preview nominal + validasi 0/negatif/terlalu besar.
- [x] F1F.5 Daftar kartu hari ini + auto-scroll + status chip.
- [x] F1F.6 Error/offline state + tombol retry + banner `llm_unavailable`.
- [x] F1F.7 Widget test: kirim kosong, 500+ karakter, satu & dua nominal, API gagal.

### BE — `parse-transaction`

- [x] F1B.1 Zod request (`client_id`, `text`, `now`), auth JWT, quota (`limitFor`), error code.
- [x] F1B.2 Parser TS + `buildItems` + rekonsiliasi nominal; LLM tanpa field `amount`.
- [x] F1B.3 Daftar kategori/dompet tertutup; ID di luar daftar → null.
- [x] F1B.4 Insert idempoten `on conflict (user_id, client_id, item_index) do nothing`; balikan item existing.
- [x] F1B.5 Fallback LLM gagal → `needs_review`, bukan kehilangan data.
- [x] F1B.6 Test: 1/2 transaksi, idempotensi, 400/401/429, injection, nominal LLM berbeda.

### Validasi — F1

- [x] F1V.1 Semua kasus `shared/parser_cases.json` lulus di Dart & Deno.
- [x] F1V.2 "makan siang 25rb" → Rp25.000 kategori Makanan via OpenCode Go (confirmed).
- [x] F1V.3 Dua transaksi → dua kartu; kirim ulang `client_id` tidak duplikat.
- [x] F1V.4 Offline → kartu pending → online → final; tidak ada data hilang.
- [x] F1V.5 Prompt injection PRD 13.4 tidak mengubah jumlah/nominal.
- [x] F1V.6 Uji manual Android di Infinix X678B: onboarding, capture, kartu optimistis, sync ke Supabase lokal, status `needs_review`.

### Gate F1

- [x] Semua FE, BE, Validasi tercentang.
- [x] Test parser, fungsi, widget, integration lulus.
- [x] Status → `✅ Selesai`, baru mulai F2.

**Bukti validasi (2026-12-09):**
- `flutter analyze` — No issues found.
- `flutter test` — 60 tests passed.
- `deno fmt --check`, `deno lint`, `deno test` — 33 tests passed.
- `supabase db reset`, `supabase test db` — 32 tests passed.
- `scripts/capture-smoke.ts` — 1 item Rp25.000, 2 item Rp25.000/Rp18.000, idempotensi PASS, input tanpa nominal 400, tanpa token 401, fallback LLM `needs_review`.
- `flutter build apk --debug --flavor dev` — sukses.
- Manual Android Infinix X678B — onboarding → catat "kopi 18rb" → kartu `Perlu dicek`, total Rp43.000 dari dua transaksi; sync ke Supabase lokal berhasil setelah fix `now` UTC.
- `scripts/llm-opencode-smoke.ts` — `makan siang 25rb` → kategori **Makanan**, status **confirmed**, warnings kosong via OpenCode Go.
- Detail: `docs/test-reports/f1.md`.

---

## 3. F2 — Catat lewat suara

**Status:** ✅ Selesai (otomatis + build + uji mic di HP PASS)
**Depends on:** F1
**Plan:** [F2](../superpowers/plans/features/mvp/F2-catat-lewat-suara.md)

### FE — Voice

- [x] F2F.1 `SpeechService` (locale `id_ID`, partial result, stop/cancel) + permission flow.
- [x] F2F.2 Sheet mic: tap mic → sheet mendengarkan, transkrip live, level suara, tombol batal.
- [x] F2F.3 Transkrip masuk ke input (bisa diedit), tidak langsung dikirim.
- [x] F2F.4 Error state: izin ditolak, tanpa mikrofon, hasil kosong, timeout.
- [x] F2F.5 Test dengan fake plugin.

### BE — Voice path

- [x] F2B.1 Pastikan transkrip memakai pipeline F1 dan `source='voice'`.
- [x] F2B.2 Tidak ada endpoint upload audio; audio tidak disimpan/dilog.
- [x] F2B.3 Test bahwa teks hasil suara melewati parser & validasi yang sama.

### Validasi — F2

- [x] F2V.1 "ojol delapan belas ribu" → nominal 18000.
- [x] F2V.2 Transkrip selalu tampil dan bisa diedit sebelum kirim.
- [x] F2V.3 Audio tidak tersimpan di perangkat/server/log.
- [x] F2V.4 Uji izin mikrofon di HP Android. **(dikonfirmasi pengguna)**
- [x] F2V.5 Catat hasil di `docs/test-reports/f2.md`.

### Gate F2

- [x] Semua FE, BE, Validasi tercentang.
- [x] Tidak ada crash saat izin ditolak (fake test).
- [x] Status → `✅ Selesai`, baru mulai F4.

**Bukti validasi (2026-12-09):**
- `flutter analyze` — No issues found.
- `flutter test` — 65 tests passed.
- `deno test` — 35 tests passed.
- `ojol delapan belas ribu` → 18000 (fixture Dart + Deno).
- Voice sheet: transkrip live, bisa diedit, izin ditolak menampilkan pesan; source `voice` diteruskan ke edge.
- Audio tidak pernah diunggah/disimpan aplikasi; STT memakai layanan bawaan perangkat.
- `flutter build apk --debug --flavor dev` — sukses; `app/build/app/outputs/flutter-apk/app-dev-debug.apk` (257.730.185 bytes).
- Detail: `docs/test-reports/f2.md`.

---

## 4. F4 — Daftar transaksi dan koreksi

**Status:** ✅ Selesai (otomatis + build + edit di HP PASS; sinkron dua perangkat disimulasikan)
**Depends on:** F1
**Plan:** [F4](../superpowers/plans/features/mvp/F4-daftar-transaksi-dan-koreksi.md)
> F4 dikerjakan sebelum F3 karena F3 membutuhkan sheet koreksi transaksi.
> Catatan implementasi: daftar transaksi ditempel di tab Catat (sesuai PRD 5.2), kartu tetap di `core/widgets`, dan reference data kategori/dompet ikut ditarik dari server agar dropdown koreksi terisi.

### FE - List & edit

- [x] F4F.1 Daftar transaksi per hari + total harian + urutan terbaru.
- [x] F4F.2 Sheet edit: nominal, kategori, dompet, tanggal, catatan, hapus.
- [x] F4F.3 Format nominal ribuan + validasi > 0; date picker.
- [x] F4F.4 Hapus dengan undo 5 detik + "Urungkan semua" per `client_id`.
- [x] F4F.5 Empty state + 200 item scroll test.
- [x] F4F.6 Widget/unit test edit, delete, undo.

### BE - Sync & RLS

- [x] F4B.1 Verifikasi RLS `transactions` (select/insert/update/soft delete) dua akun.
- [x] F4B.2 Push edit + soft delete; `updated_at` dari trigger server.
- [x] F4B.3 Pull `updated_at > last_sync`, paginasi 500, hapus lokal untuk `deleted_at`.
- [x] F4B.4 Konflik LWW; jangan hapus baris pending lokal.
- [x] F4B.5 Test conflict dua perangkat + soft delete.

### Validasi - F4

- [x] F4V.1 Edit di perangkat A muncul di perangkat B setelah sync. *(simulasi dua DB + PostgREST lokal PASS; HP kedua belum tersedia)*
- [x] F4V.2 Transaksi terhapus hilang dari daftar. *(ringkasan menyusul F5)*
- [x] F4V.3 Undo 5 detik dan undo semua berfungsi. *(test otomatis)*
- [x] F4V.4 Nominal invalid ditolak UI + database.
- [x] F4V.5 Catat hasil di `docs/test-reports/f4.md`.

### Gate F4

- [x] Semua FE, BE, Validasi tercentang.
- [x] Sync dua perangkat lulus (simulasi engine + server lokal). Uji dua HP fisik diulang saat perangkat kedua tersedia.
- [x] Status → `✅ Selesai`, baru mulai F3.

**Bukti validasi otomatis (2026-12-09):**
- `flutter analyze` — No issues found.
- `flutter test` — 80 tests passed (termasuk list, edit, undo, konflik LWW, 200 item).
- `deno test` — 35 tests passed.
- `supabase test db` — 40 pgTAP tests passed (termasuk RLS edit/soft delete dua akun).
- Smoke PostgREST lokal — insert 201, update 200, soft delete 200, reference 200.
- APK F4 terpasang di Infinix X678B; daftar per hari, kategori (Makanan/Belanja/Hiburan), dan edit nominal dikonfirmasi pengguna.
- Detail: `docs/test-reports/f4.md`.

---

## 5. F3 — Kategori otomatis dan belajar dari koreksi

**Status:** ✅ Selesai (otomatis + smoke PASS; uji HP digabung dengan build berikutnya atas permintaan pengguna)
**Depends on:** F1, F4
**Plan:** [F3](../superpowers/plans/features/mvp/F3-kategori-otomatis.md)
> Catatan implementasi: kandidat chip diturunkan server dari daftar kategori tertutup + kata kunci note (bukan output LLM), supaya schema LLM tetap stabil dan ID tidak bisa dikarang model. `confidence` tetap dari LLM.

### FE — Category intelligence

- [x] F3F.1 Category picker di sheet edit; daftar expense/income sesuai jenis.
- [x] F3F.2 Prompt "Selalu untuk 'Indomaret'?" setelah koreksi; simpan pending rule offline.
- [x] F3F.3 Local matcher (normalisasi token, longest match, bukan substring liar).
- [x] F3F.4 Chip kategori untuk `needs_review` (maks. 3 kandidat).
- [x] F3F.5 Test: koreksi → rule → capture berikutnya; pattern invalid ditolak.

### BE — Merchant rules

- [x] F3B.1 Tabel `merchant_rules` + RLS + primary key `(user_id, pattern)`.
- [x] F3B.2 Server matcher + kamus bawaan; jika semua nominal punya rule, lewati LLM.
- [x] F3B.3 LLM mengembalikan `confidence` + kandidat; ID hanya dari daftar tertutup. *(kandidat diturunkan server dari closed list)*
- [x] F3B.4 Validasi pattern 2–40 karakter; jangan menyusun SQL dari pattern.
- [x] F3B.5 Test rule hit/miss, pattern injection, case-insensitive, dua user.

### Validasi — F3

- [x] F3V.1 Setelah satu "selalu", transaksi berikutnya langsung benar tanpa LLM. *(smoke server: 0 llm_requests, 0 quota)*
- [x] F3V.2 Kategori default lengkap; user bisa edit/hapus.
- [x] F3V.3 Koreksi tidak pernah mengubah nominal.
- [x] F3V.4 Prompt injection di teks kategori tidak mengubah perilaku.
- [x] F3V.5 Catat hasil di `docs/test-reports/f3.md`.

### Gate F3

- [x] Semua FE, BE, Validasi tercentang.
- [x] Merchant rule tidak bocor antar user (pgTAP dua akun).
- [x] Status → `✅ Selesai`, baru mulai F5.
  - Uji perangkat digabung dengan build berikutnya atas permintaan pengguna (2026-12-10).

**Bukti validasi otomatis (2026-12-10):**
- `flutter analyze` — No issues found.
- `flutter test` — 102 tests passed.
- `deno test` — 47 tests passed.
- `supabase test db` — 51 pgTAP tests passed.
- Smoke server: rule `indomaret` → confirmed, 0 `llm_requests`, 0 quota; input ambigu → `needs_review` + 3 kandidat.
- Uji HP: chip kandidat tampil; koreksi + “Selalu” menyimpan rule `indomie`; capture berikutnya langsung Belanja/Tersimpan.
- Bug HP ditemukan & diperbaiki: dialog memakai `rawText` lama; sekarang memprioritaskan note (`merchant_pattern.dart`).
- Detail: `docs/test-reports/f3.md`.

---

## 6. F5 — Ringkasan bulanan

**Status:** ✅ Selesai (otomatis PASS; build/HP digabung dengan build berikutnya atas permintaan pengguna)
**Depends on:** F3, F4
**Plan:** [F5](../superpowers/plans/features/mvp/F5-ringkasan-bulanan.md)
> Catatan implementasi: grafik kategori memakai bar horizontal ringan (`LinearProgressIndicator`) alih-alih `fl_chart`; hasil visual sama dan tidak menambah dependensi chart. Timezone memakai paket `timezone` (database IANA), bukan offset tetap.

### FE — Summary

- [x] F5F.1 Layar Ringkasan: pemasukan, pengeluaran, sisa, pemilih bulan.
- [x] F5F.2 Grafik batang horizontal per kategori + top 5 pengeluaran. *(tanpa fl_chart)*
- [x] F5F.3 Helper `monthRange` dengan timezone + `paydayDay`; inject clock.
- [x] F5F.4 Empty state + loading/error.
- [x] F5F.5 Test total = jumlah kartu, bulan kosong, top 5, payday.

### BE — Data & konsistensi

- [x] F5B.1 Pastikan `profiles.timezone`/`payday_day` tersinkron dan dipakai.
- [x] F5B.2 Tidak ada endpoint ringkasan baru; semua dihitung lokal.
- [x] F5B.3 Test batas bulan WIB (23.59 / 00.01) dan transaksi lintas bulan.
- [x] F5B.4 Test properti: 100 transaksi acak, total selalu sama.

### Validasi — F5

- [x] F5V.1 Total ringkasan = jumlah kartu pada periode sama.
- [x] F5V.2 Bekerja offline (query SQLite lokal).
- [x] F5V.3 Payday dan timezone benar.
- [x] F5V.4 Uji manual dengan data 1 bulan; catat di `docs/test-reports/f5.md`. *(otomatis sudah; manual digabung build berikutnya)*

### Gate F5

- [x] Semua FE, BE, Validasi tercentang.
- [x] Tidak ada selisih angka (test properti 100 transaksi).
- [x] Status → `✅ Selesai`, baru mulai F8.
  - Uji perangkat digabung dengan build berikutnya atas permintaan pengguna (2026-12-10).

**Bukti validasi otomatis (2026-12-10):**
- `flutter analyze` — No issues found.
- `flutter test` — 114 tests passed (termasuk 12 test summary).
- `timezone` IANA dipakai untuk batas bulan; transaksi 23.59 WIB masuk, 00.01 WIB bulan berikutnya tidak.
- `paydayDay=25` diuji untuk periode 25 Nov–24 Des.
- Uji HP: Ringkasan Desember menampilkan total, bar kategori, top 5; pindah ke November menampilkan empty state.
- Detail: `docs/test-reports/f5.md`.

---

## 7. F8 — Dompet dan pemasukan

**Status:** ✅ Selesai (otomatis + smoke PASS; build/HP digabung dengan build berikutnya atas permintaan pengguna)
**Depends on:** F1, F4
**Plan:** [F8](../superpowers/plans/features/mvp/F8-dompet-dan-pemasukan.md)
> Catatan implementasi: inferensi dompet memakai nama dompet + alias umum (gopay/ovo/dana/shopeepay → E-wallet, tunai/cash → Tunai, rekening/bank/BCA/BRI/BNI/Mandiri → Rekening bank). Tidak menebak dari nama merchant. Dompet diedit lokal dulu lalu push; pull tidak menimpa baris pending.

### FE — Wallets & income

- [x] F8F.1 Daftar dompet + tambah/ganti nama/hapus + set default.
- [x] F8F.2 Dompet awal: Tunai, E-wallet, Rekening bank.
- [x] F8F.3 Capture pemasukan ("gajian 5jt") + label income.
- [x] F8F.4 Pilihan dompet di capture/edit; default jika tidak disebut.
- [x] F8F.5 Saldo dompet lokal (opening + income - expense), tampilkan negatif dengan warning.
- [x] F8F.6 Test CRUD, default, saldo, income.

### BE — Wallet rules

- [x] F8B.1 Verifikasi tabel `wallets` + RLS + unique default parsial.
- [x] F8B.2 Trigger validasi `wallet_id`/`category_id` milik user + kind kategori cocok.
- [x] F8B.3 LLM diberi daftar dompet & kategori income; `wallet_id` hanya dari daftar.
- [x] F8B.4 Test dua user: referensi wallet/category lintas user ditolak.
- [x] F8B.5 Test income & inferensi dompet.

### Validasi — F8

- [x] F8V.1 Transaksi tanpa dompet masuk default.
- [x] F8V.2 Saldo benar dan offline.
- [x] F8V.3 "pakai gopay" / "tunai" memilih dompet yang benar.
- [x] F8V.4 Referensi lintas user ditolak database.
- [x] F8V.5 Catat hasil di `docs/test-reports/f8.md`.

### Gate F8

- [x] Semua FE, BE, Validasi tercentang.
- [x] Tidak ada kebocoran dompet antar user (pgTAP dua akun).
- [x] Status → `✅ Selesai`, baru mulai F15.
  - Uji perangkat digabung dengan build berikutnya atas permintaan pengguna (2026-12-10).

**Bukti validasi otomatis (2026-12-10):**
- `flutter analyze` — No issues found.
- `flutter test` — 133 tests passed.
- `deno test` — 53 tests passed.
- `supabase test db` — 61 pgTAP tests passed.
- Smoke server: `gajian 5jt` → income + dompet default; `pakai gopay makan 25rb` → E-wallet; `makan 25rb` → default; `dapat transferan 200rb` → income; **0 llm_requests** (semua tertangani rule).
- Uji HP: daftar dompet + saldo tampil; default bisa dipindah dan dikembalikan; `gajian 1rb` → Gaji +Rp1.000 Tersimpan.
- Detail: `docs/test-reports/f8.md`.

### F8.1 — Pemindahan dana antar dompet (tambahan disetujui 2026-12-11)

**Status:** ✅ Selesai (2026-12-11)

- [x] F8.1.1 Tabel lokal `wallet_transfers` + migrasi schema v4 + DAO.
- [x] F8.1.2 Saldo dompet menghitung transfer masuk/keluar.
- [x] F8.1.3 Sheet **Pindah dana** di tab Dompet + validasi.
- [x] F8.1.4 Sync push/pull transfer + RLS/trigger kepemilikan dompet.
- [x] F8.1.5 Test saldo, controller, dan pgTAP dua akun.
- [x] F8.1.6 Uji UI di HP: transfer Rp1.000 E-wallet → Rekening bank,
      saldo berubah, riwayat tampil, Ringkasan tidak terpengaruh.

**Bukti otomatis:** 212 Flutter tests, 68 Deno tests, 77 pgTAP tests;
`supabase db advisors` bersih. Cold start profile **1,27–1,55 dtk**.
Detail: `docs/test-reports/wallet-transfer.md`.

---

## 8. F15 — Kunci aplikasi: PIN & biometrik

**Status:** ✅ Selesai (otomatis + uji HP PASS; biometrik fisik & perangkat kedua menyusul)
**Depends on:** F0
**Plan:** [F15](../superpowers/plans/features/mvp/F15-kunci-aplikasi.md)

### FE — App lock

- [x] F15F.1 Setup PIN 6 digit + hashing PBKDF2 + secure storage (bukan plaintext).
- [x] F15F.2 Lock screen + biometrik + fallback PIN.
- [x] F15F.3 Lifecycle lock setelah 30 detik background (bisa diatur 0/30/60/300 detik).
- [x] F15F.4 `FLAG_SECURE` di layar sensitif + app switcher.
- [x] F15F.5 Batas percobaan PIN + jeda.
- [x] F15F.6 Test hashing, lifecycle, fallback, flag.

### BE — Tidak ada backend baru

- [x] F15B.1 Pastikan PIN/token tidak pernah dikirim ke server.
- [x] F15B.2 Pastikan tidak ada PIN di log/analytics.
- [x] F15B.3 Cek token sesi tetap di secure storage.

### Validasi — F15

- [x] F15V.1 Lock setelah 30 detik; tidak lock jika < 30 detik.
- [x] F15V.2 Biometrik gagal → PIN; PIN salah 5x → jeda. *(otomatis; biometrik fisik belum diuji)*
- [x] F15V.3 Screenshot layar sensitif diblokir. *(lock screen + detail transaksi di HP)*
- [x] F15V.4 Uji manual di HP; catat di `docs/test-reports/f15.md`. *(1 perangkat; perangkat kedua belum tersedia)*

### Gate F15

- [x] Semua FE, BE, Validasi tercentang.
- [x] Tidak ada PIN plaintext.
- [x] Status → `✅ Selesai`, baru mulai F6.
  - Uji biometrik fisik + perangkat kedua digabung saat tersedia.

**Bukti validasi otomatis (2026-12-10):**
- `flutter analyze` — No issues found.
- `flutter test` — 152 tests passed (19 test keamanan).
- `deno test` — 53 tests passed.
- `supabase test db` — 61 pgTAP tests passed.
- Uji HP: PIN aktif, lock setelah 32 detik background, screenshot lock screen **0 byte**, PIN membuka, screenshot sheet detail **0 byte**, setelah tutup sheet screenshot normal.
- Detail: `docs/test-reports/f15.md`.

---

## 9. F6 — Widget dan shortcut

**Status:** ✅ Selesai (otomatis + build + uji widget/deep link di HP PASS)
**Depends on:** F1, F15
**Plan:** [F6](../superpowers/plans/features/mvp/F6-widget-dan-shortcut.md)
> Catatan implementasi: `WidgetService` diletakkan di `core/widgets` agar capture/delete bisa memperbarui widget tanpa melanggar aturan fitur. Widget native memakai `home_widget`, data total disimpan sebagai string `widget_total`.

### FE — Widget & deep link

- [x] F6F.1 Deep link `catat://capture` dan `?mode=voice`; cold/warm start.
- [x] F6F.2 Widget Android: layout, provider, tombol "Catat…" + mic.
- [x] F6F.3 Update widget total harian hanya jika setting privasi aktif.
- [x] F6F.4 Widget menghormati app lock (tidak menampilkan data).
- [x] F6F.5 Test deep link + privacy service.

### BE — Tidak ada backend baru

- [x] F6B.1 Pastikan widget tidak memuat data sensitif default.
- [x] F6B.2 Pastikan tidak ada endpoint baru/token di widget.
- [x] F6B.3 Cek update widget tidak memanggil server.

### Validasi — F6

- [x] F6V.1 Dari home screen ke mic aktif maksimal 2 tap. *(widget mic di HP)*
- [x] F6V.2 Widget tidak menampilkan nominal saat lock/privasi off.
- [x] F6V.3 Widget bertahan setelah reboot. *(widget tetap ada di home screen)*
- [x] F6V.4 Uji Android 12 & 14; catat di `docs/test-reports/f6.md`. *(Android 14; Android 12 belum tersedia)*

### Gate F6

- [x] Semua FE, BE, Validasi tercentang.
- [x] Tidak ada kebocoran nominal di widget.
- [x] Status → `✅ Selesai`, baru mulai F7.
  - Shortcut long-press: XML terpasang; belum dicoba manual.
  - Android 12: belum tersedia; diuji pada Infinix X678B (Android 14).

**Bukti perangkat (2026-12-10):**
- Widget Catat terpasang di home screen.
- Tap mic widget membuka sheet **Catat suara** dan langsung mendengarkan.
- Kunci aplikasi aktif; widget hanya menampilkan “Catat…”, tanpa nominal.
- Deep link `catat://capture?mode=voice` sempat menampilkan 404; diperbaiki dengan redirect GoRouter dan diuji ulang.
- Detail: `docs/test-reports/f6.md`.

**Bukti otomatis (2026-12-10):**
- `flutter analyze` — No issues found.
- `flutter test` — 160 tests passed (deep link + widget service).
- Build APK dev dengan widget provider, layout, shortcut XML, dan receiver — sukses.
- Detail: `docs/test-reports/f6.md`.

---

## 10. F7 — Pengingat harian

**Status:** ✅ Selesai
**Depends on:** F1
**Plan:** [F7](../superpowers/plans/features/mvp/F7-pengingat-harian.md)
> Catatan implementasi: pengingat opt-in lewat Profil (default mati sampai izin notifikasi diberikan); jam default tetap 20.00 dari onboarding. `flutter_local_notifications` dipin ke 22.0.0 karena 23.x membutuhkan compileSdk 37. Core library desugaring diaktifkan.

### FE — Notifications

- [x] F7F.1 Notification service + permission Android 13 dengan penjelasan.
- [x] F7F.2 Jadwal 7 hari ke depan, default 20.00, tone sesuai profil.
- [x] F7F.3 Cancel hari ini setelah capture; reschedule besok.
- [x] F7F.4 Cooldown setelah 3 hari diabaikan + tawaran matikan.
- [x] F7F.5 Test fake clock: skip, reschedule, cooldown.

### BE — Tidak ada backend baru

- [x] F7B.1 Pastikan `tone` profil tersinkron. *(pakai `localTone` dari onboarding)*
- [x] F7B.2 Pastikan notifikasi tidak memuat nominal/teks transaksi.
- [x] F7B.3 Tidak ada FCM/token baru di MVP.

### Validasi — F7

- [x] F7V.1 Notifikasi tidak muncul jika sudah mencatat hari itu.
- [x] F7V.2 Jam default & ubah jam berfungsi.
- [x] F7V.3 Tidak ada nominal di layar kunci.
- [x] F7V.4 Bisa dimatikan dari Profil.
- [x] F7V.5 Catat hasil di `docs/test-reports/f7.md`.

### Gate F7

- [x] Semua FE, BE, Validasi tercentang.
- [x] Tidak ada notifikasi spam.
- [x] Status → `✅ Selesai`, baru mulai F18.

**Bukti otomatis (2026-12-10):**
- `flutter analyze` — No issues found.
- `flutter test` — 175 tests passed (15 test notifikasi).
- `flutter build apk --debug --flavor dev` — sukses setelah core library desugaring.
- Jadwal 7 hari, tone, skip hari ini, cooldown 3 hari, cancel setelah capture — test fake clock lulus.
- Detail: `docs/test-reports/f7.md`.

**Bukti perangkat (2026-12-10, Infinix X678B):**
- Toggle Pengingat harian di Profil berhasil meminta izin dan aktif (default 20.00).
- `dumpsys alarm`: 7 alarm `ScheduledNotificationReceiver` pada 20.00 tanggal 11–17 Des; hari ini (10 Des) sengaja tidak dijadwalkan karena sudah ada transaksi hari ini.
- Payload `scheduled_notifications.xml`: title `Catat`, body tone santai tanpa nominal/teks transaksi, timezone `Asia/Jakarta`, mode `inexactAllowWhileIdle`.
- Ubah jam ke 07.00: 7 alarm terjadwal ulang di 07.00; dikembalikan ke 20.00.
- Capture baru (`kopi 5000`) tidak menduplikasi jadwal: tetap 7 notifikasi, 7 alarm.
- Toggle dimatikan: 0 alarm aktif (semua `alarm_cancelled`); dinyalakan lagi: 7 alarm.
- Detail: `docs/test-reports/f7.md`.

---

## 11. F18 — Hapus akun dan privasi

**Status:** ✅ Selesai
**Depends on:** F0, F1
**Plan:** [F18](../superpowers/plans/features/mvp/F18-hapus-akun-dan-privasi.md)
> Catatan: akun anonim dikecualikan dari re-auth 10 menit karena tidak punya kredensial; akun tertaut wajib sesi baru. Kebijakan privasi: https://kiralnevan.github.io/bilangaja/privacy-policy.html

### FE — Privacy & delete

- [x] F18F.1 Halaman privasi + sheet persetujuan LLM (bisa ditolak).
- [x] F18F.2 Tombol hapus akun + konfirmasi ketik "HAPUS".
- [x] F18F.3 Setelah sukses: tutup sesi, wipe SQLite/secure storage, restart onboarding.
- [x] F18F.4 Opsi ekspor sebelum hapus (placeholder V1.2, tombol disabled + copy).
- [x] F18F.5 Test consent, delete sukses/gagal, wipe.

### BE — Delete account

- [x] F18B.1 Edge Function `delete-account`: JWT, re-auth < 10 menit, body `confirm`.
- [x] F18B.2 Hapus file Storage user + `auth.admin.deleteUser`; cascade semua tabel.
- [x] F18B.3 Test: user lain tidak terhapus; data user hilang; file hilang.
- [x] F18B.4 Kebijakan privasi publik + URL; sebut penyedia LLM dan retensi. *(https://kiralnevan.github.io/bilangaja/privacy-policy.html)*
- [x] F18B.5 Pastikan `service_role` hanya di function.

### Validasi — F18

- [x] F18V.1 Setelah hapus, tidak ada baris data user di tabel mana pun.
- [x] F18V.2 File Storage user terhapus.
- [x] F18V.3 User lain tidak terpengaruh.
- [x] F18V.4 Menolak consent tetap bisa mencatat lokal.
- [x] F18V.5 Catat hasil di `docs/test-reports/f18.md`.

### Gate F18

- [x] Semua FE, BE, Validasi tercentang.
- [x] Uji hapus dengan akun nyata + akun kedua.
- [x] Status → `✅ Selesai`, baru mulai UX Restructure.

**Bukti perangkat (2026-12-10, Infinix X678B):**
- Akun dummy anonim baru; sheet consent muncul di capture pertama.
- "Nanti" menyimpan `dummy 1000` lokal dengan status **Perlu dicek**.
- Consent diaktifkan dari Privasi; server `llm_consent_at` terisi.
- `parkir 2000` tersimpan sebagai Transportasi dan tersinkron ke server (2 transaksi dummy).
- Hapus akun: onboarding muncul, auth user 404, profil/transaksi 0, SQLite lokal 0, alarm 0.
- Detail: `docs/test-reports/f18.md`.

**Bukti otomatis (2026-12-10):**
- `flutter analyze` — No issues found.
- `flutter test` — 185 tests passed.
- `deno fmt/lint/test` — 59 tests passed (6 delete-account).
- `supabase db reset` + `supabase test db` — 72 pgTAP tests passed.
- Integrasi lokal: user A hilang dari `auth.users`, profiles, transaksi; file Storage terhapus; user B tetap; reauth 403; akun anonim bisa hapus; consent gate menahan LLM.
- Detail: `docs/test-reports/f18.md`.

---

## 12. UX Restructure — Profil, Settings, Kategori, Dompet

**Status:** ✅ Selesai (2026-12-10)
**Depends on:** F0, F4, F5, F8, F18
**Tujuan:** Profil tidak lagi tercampur dengan Settings. Profil pindah ke
Ringkasan; Settings menjadi halaman terpisah; Dompet dan Kategori menjadi
tujuan footer, bukan menu di Settings.

### Keputusan IA (information architecture)

Footer navigasi final:

```
Bilang | Ringkasan | Dompet | Kategori
```

- **Ringkasan** memuat kartu profil di bagian atas: avatar, status
  `Akun anonim`/`Akun tertaut`, dan aksi `Tautkan`/`Kelola akun`.
- **Settings** dibuka dari ikon gear di app bar (bukan tab footer), berisi
  preferensi aplikasi saja: Nada bicara, Tampilan, Kunci aplikasi,
  Pengingat harian, Widget, Privasi & AI, Keluar, Hapus akun, Tentang.
- **Dompet** dan **Kategori** punya aksi tambah di footer layarnya
  (sticky bottom action / FAB), sehingga user tidak perlu masuk Settings.
- Tidak ada halaman `Profil` terpisah; `/settings` berubah menjadi Settings
  murni, dan kartu profil hidup di `/summary`.

> Catatan: asumsi footer 4 tujuan. Kalau ingin 3 tujuan + sheet "Kelola",
> putuskan sebelum U1; jangan campur dua pola.

### U1 — Shell dan routing

- [x] U1.1 Hapus ikon profil dari app bar; ganti dengan gear Settings.
- [x] U1.2 Footer 4 tujuan: Bilang, Ringkasan, Dompet, Kategori; selected
      state benar untuk semua rute.
- [x] U1.3 `ShellRoute`/`NavigationBar` tetap mempertahankan app bar dan
      wordmark; rute `/settings`, `/wallets`, `/categories` tetap bisa
      diakses dari luar shell (mis. deep link/test).
- [x] U1.4 Test navigasi: setiap tab membuka layar yang benar; back/forward
      dan selected index tidak error.

### U2 — Profil di Ringkasan

- [x] U2.1 Pindahkan `Card` akun dari `settings_screen.dart` ke
      `summary_screen.dart` sebagai header.
- [x] U2.2 Ringkasan menampilkan `Akun anonim` + tombol `Tautkan` (buka
      `showUpgradeAccountSheet`) atau `Akun tertaut`.
- [x] U2.3 Avatar/profil memakai data `bootstrapProvider`; tidak ada state
      akun duplikat di Settings.
- [x] U2.4 Test: anonim vs tertaut, tombol Tautkan, dan Ringkasan tetap
      menampilkan total/kategori/top expense.

### U3 — Settings murni

- [x] U3.1 Hapus kartu akun dan tile `Kategori`/`Dompet` dari Settings.
- [x] U3.2 Settings hanya berisi preferensi: Nada bicara, Tampilan, Kunci
      aplikasi, Pengingat, Widget, Privasi & AI, Keluar, Hapus akun, Tentang.
- [x] U3.3 Test: Settings tidak memuat teks `Akun anonim`, `Kategori`, atau
      `Dompet`; preferensi lain tetap berfungsi.
- [x] U3.4 Update copy About/versi dan aksesibilitas judul halaman.

### U4 — Dompet dan Kategori di footer

- [x] U4.1 `Dompet` dan `Kategori` menjadi tab footer; masing-masing
      mempertahankan app bar + tombol kembali yang jelas.
- [x] U4.2 Aksi tambah dompet/kategori ditempatkan di footer layar
      (sticky bottom action) dan tetap terlihat saat daftar panjang.
- [x] U4.3 Empty state dompet/kategori mengarahkan ke tombol tambah footer.
- [x] U4.4 Test: tambah dompet/kategori dari footer, validasi nama, edit,
      hapus/default; data langsung muncul di Ringkasan/Catatan.

### U5 — Aksesibilitas dan regresi

- [x] U5.1 Empat label footer tetap terbaca pada lebar 360 px dan text scale
      1.3x; touch target ≥48 dp. *(test 360 px lulus; text scale masuk R1)*
- [x] U5.2 Terang/gelap dan Appearance (Terang/Gelap/Ikut sistem) tetap benar
      di shell baru.
- [x] U5.3 Regression F4 (edit transaksi), F5 (ringkasan), F8 (dompet), F18
      (hapus akun), app lock, widget, dan deep link. *(215 test otomatis;
      regression penuh di HP masuk R1)*
- [x] U5.4 Uji perangkat dan catat hasil di `docs/test-reports/ux-restructure.md`.

### Gate UX

- [x] Semua U1–U5 tercentang.
- [x] Tidak ada halaman Profil terpisah; Settings tidak memuat akun/kategori/dompet.
- [x] Footer 4 tujuan berfungsi dan tambah kategori/dompet bisa dari footer.
- [x] `flutter analyze` dan `flutter test` lulus.
- [x] Status → `✅ Selesai`, baru lanjut Rilis MVP.

**Bukti (2026-12-10):**
- `flutter analyze` — No issues found.
- `flutter test` — 215 tests passed.
- Perangkat X678B: kartu profil di Ringkasan, Settings terpisah, footer 4 tab,
  FAB Dompet/Kategori, `Jajan` tersimpan + sync.
- Widget baru terpasang, total ikut berubah, dan tap mic membuka sheet suara.
- Detail: `docs/test-reports/ux-restructure.md`.

---

## 12A. Hardening & Bugfix 2026-12-11

**Status:** ✅ Selesai (otomatis + uji perangkat untuk item utama)
**Tujuan:** mencatat pekerjaan di luar fitur MVP awal agar tidak hilang
dari riwayat.

### Branding & UX

- [x] Rebranding **BilangAja** (`bilangaja.com`, maskot Aja, palet, Nunito,
      ikon adaptif, splash, widget, notifikasi).
- [x] UX restructure U1–U5: profil di Ringkasan, Settings murni, footer
      4 tujuan, Dompet/Kategori punya aksi tambah.

### Performa

- [x] Simpan teks/suara lokal-first; tidak menunggu LLM/server.
- [x] Cache Ringkasan per bulan + reset saat `session.userId` berubah.
- [x] Aset branding tidak terpakai dihapus; bundle 1,88 MB → 0,83 MB;
      `cacheWidth` maskot.
- [x] Blur `BackdropFilter` dihapus dari kartu Catat/Ringkasan utama.
- [x] Riwayat transaksi memakai `ListView.builder` (lazy).
- [x] Bootstrap timeout profil 2 dtk; sync dedupe; full sync tidak dobel.
- [x] Build profile AOT + cold start **1,27–1,55 dtk**. Catatan:
      profile incremental pernah memakai snapshot lama; clean build
      diperlukan.

### Kategori, pemasukan, catatan

- [x] Koreksi chip kategori menyimpan rule “selalu” (piscok → Makanan).
- [x] Deteksi pemasukan `jual`/`jualan`/`dagang`/`omzet`/`dividen`/`dll.`;
      `jual saham` → Lain-lain income.
- [x] `gopay`/`go pay` tidak lagi dianggap Transportasi.
- [x] Kata kunci makanan/minuman (`teh`, `susu`, `tempe`, dst.).
- [x] Note dibersihkan dari nominal, nama dompet, dan kata sambung
      menggantung.
- [x] Sheet koreksi bisa mengubah **Jenis** Pengeluaran ↔ Pemasukan.
- [x] Dropdown kategori/dompet memakai latar opaque.

### Backend & sinkronisasi

- [x] `pushWalletEdits` memakai `upsert` + `user_id`; dompet baru offline
      ikut tersinkron.
- [x] Migrasi hardening: `set_updated_at` search_path, policy kategori
      dipisah insert/update/delete; `supabase db advisors` bersih.
- [x] Pemindahan dana antar dompet F8.1 (tabel terpisah, saldo, sync, RLS).
- [x] Test: **212 Flutter**, **68 Deno**, **77 pgTAP/RLS**.

### Bukti & laporan

- `docs/test-reports/performance.md`
- `docs/test-reports/qa-audit.md`
- `docs/test-reports/wallet-transfer.md`
- `docs/test-reports/ux-restructure.md`
- `docs/test-reports/f1.md`, `f2.md`, `f3.md`, `f4.md`, `f5.md`

### Sisa sebelum rilis

- [ ] Closed testing Play Console + 12 penguji/14 hari.
- [ ] Env produksi (`app/env/prod.local.json`), Supabase cloud, LLM
      produksi.
- [ ] Clean build AAB release + screenshot store.
- [ ] Regression penuh app lock/widget/deep link di build rilis.

---

## 12B. Peningkatan LLM Kategori & Dompet

**Status:** ✅ Fase 0–4 selesai (2026-12-18)
**Plan:** [F3-F8 peningkatan LLM](../superpowers/plans/features/mvp/F3-F8-peningkatan-llm-kategori-dompet.md)

- [x] E0 Dataset evaluasi kategori/dompet + baseline akurasi/latensi.
  *(123 kasus; deterministik 87,0% resolve, 100% benar, 16 kasus perlu LLM)*
- [x] E1 Matcher deterministik: kategori dicocokkan tanpa sinyal dompet,
      alias dompet diperluas, audit tabrakan kamus.
- [x] E2 Prompt `parse-v3`: aturan dompet bukan kategori, contoh makanan/
      minuman/income, daftar kategori/dompet ringkas.
  *(live eval 123/123 kategori/dompet/kind; p95 4.780 → 4.226 ms)*
- [x] E3 Efisiensi: retry selektif, timeout terukur, metrik non-PII
      (category_source/wallet_source). *(retry hanya timeout/5xx; timeout
      default 6 dtk dengan `LLM_TIMEOUT_MS`; prompt `parse-v4` 1.440–1.462
      token; migrasi metadata di-push + function dideploy)*
- [x] E4 Opsional: belajar rule dompet dari koreksi user. *(dialog selalu
      di sheet edit; tabel `wallet_rules` lokal+server, RLS + trigger
      kepemilikan, sync, matcher Dart+TS mendahulukan rule; test `blue` →
      Rekening bank; smoke produksi dua akun lulus)*
- [x] E5 Evaluasi akhir + laporan `docs/test-reports/llm-category-wallet.md`.

**Target:** akurasi kategori ≥90%, dompet ≥95%, LLM call rate turun ≥30%,
tanpa regresi RLS/prompt injection.

**Bukti Fase 0–1:**
- `deno run --allow-read scripts/eval-category-wallet.ts` — 123 kasus,
  kategori 107/123 (87,0%) resolve, 107/107 benar, dompet 121/121 benar,
  16 kasus (13,0%) perlu LLM.
- Live produksi `parse-v3`: 123/123 akurasi kategori, dompet, kind;
  `llm_unavailable=0`; p50 261 ms, p95 4.226 ms (v2: 328/4.780 ms).

**Bukti Fase 3 (2026-12-18):**
- Deterministik: 121/123 (98,4%) resolve, 121/121 benar, dompet 121/121;
  perlu LLM 2 kasus (1,6%) — turun 87,5% dari 16 kasus.
- Prompt `parse-v4`: 2.125 karakter, 1.440–1.462 token (v3: 1.758);
  target < 1.500 token tercapai.
- Live produksi `parse-v4`, timeout 6 dtk: 123/123 akurasi
  kategori/dompet/kind, gagal HTTP 0, fallback 0, p50 286 ms, p95 592 ms,
  max 3.946 ms. Probe 15 kasus ambigu LLM-only: 15/15 confirmed, fallback 0,
  p95 5.121 ms.
- Migrasi `20261218000100_llm_request_metadata.sql` (category_source,
  wallet_source, error_code) di-push; `parse-transaction` dideploy ulang.
- Flutter **217 tests**, Deno **85 tests** lulus; analyze/fmt/lint bersih.
- Detail Fase 3: `docs/test-reports/llm-category-wallet.md`.

**Bukti Fase 4 (2026-12-18):**
- Migrasi `20261219000100_wallet_rules.sql` di-push ke produksi;
  `parse-transaction` dideploy ulang. RLS dua akun + trigger
  `validate_wallet_rule_refs` diuji pgTAP (`012_wallet_rules_test.sql`).
- Smoke produksi: user A rule `blue` → Rekening bank (HTTP 201) dipakai
  `makan blue 20000` (wallet bank, note `makan`); user B tidak melihat rule A
  dan tidak terkena rule A; kedua user uji dihapus.
- Sync lokal Drift schema v5 + `WalletRuleDao`, push/pull, pending-wins;
  sheet edit menawarkan "Selalu untuk ...?" saat dompet dikoreksi.
- Regresi eval: deterministik 121/123 resolve, 121/121 benar, dompet 121/121,
  perlu LLM 2; live produksi 123/123, fallback 0, p50 252 ms, p95 677 ms.
- Flutter **225 tests**, Deno **88 tests** lulus; analyze/fmt/lint bersih.
- Detail Fase 4: `docs/test-reports/llm-category-wallet.md`.

---

## 13. Rilis MVP

**Status:** 🟪 Berjalan (rebranding + hardening)
**Depends on:** Semua fitur MVP
**Plan:** [Hardening MVP](../superpowers/plans/2026-12-09-pencatat-keuangan-llm-mvp.md#hardening-mvp)

### Branding dan identitas

- [x] R0.1 Nama produk **BilangAja** (domain `bilangaja.com`, cadangan `bilangaja.id`), maskot Aja, tagline "Bilang aja, nanti dicatat.", dan copy tone.
- [x] R0.2 Palet glassy, tipografi Nunito, token kaca, mode hemat.
- [x] R0.3 Ikon adaptif Android, ikon iOS, splash, widget, notifikasi.
- [x] R0.4 `applicationId` `com.bilangaja.app`, deep link `bilangaja://`.
- [ ] R0.5 Review visual di HP terang/gelap; screenshot store. *(screenshot internal lulus; pilihan Appearance terang/gelap lulus; konfirmasi pengguna + store pending)*
- [ ] R0.6 Nama badan usaha, email privasi, dan penyedia AI produksi di kebijakan.

### Verifikasi rilis

- [ ] R1 Regression semua fitur MVP (F0–F8, F15, F18).
- [ ] R2 RLS audit dua akun + Supabase Security Advisor.
- [ ] R3 Checklist keamanan PRD 9.6 tercentang.
- [ ] R4 Performa: cold start < 2 dtk, 10.000 transaksi < 100 ms, scroll 200 kartu. *(profile 1,27–1,55 dtk; 10k = 22 ms; aset brand 1,88 MB → 0,83 MB; lazy list + blur dikurangi; scroll 200 kartu pending — lihat `docs/test-reports/performance.md`)*
- [ ] R5 Ukuran AAB wajar; build obfuscate + simbol. *(AAB produksi 67,8 MB, clean build, `jar verified`, simbol di `build/symbols`; upload Play pending)*
- [ ] R6 Play Console: listing, privacy URL, Data safety, content rating.
- [ ] R7 Internal testing 5+ penguji; closed testing 12+ penguji / 14 hari (sesuai kebijakan terbaru).
- [ ] R8 Sentry/PostHog menerima event; alert biaya LLM & 5xx.
- [ ] R9 Backup DB + uji restore; runbook rollback/matikan LLM/rotasi kunci. *(runbook ada; uji restore di cloud pending)*
- [ ] R10 Tidak ada crash blocker 7 hari terakhir.
- [ ] R11 Biaya LLM < Rp3.000/pengguna aktif/bulan pada data uji.

### Gate Rilis MVP

- [ ] Semua task UX Restructure (U1–U5) selesai.
- [ ] Semua R0.5–R11 tercentang.
- [ ] Catatan rilis di `docs/test-reports/mvp-release.md`.
- [ ] Status keseluruhan → `✅ MVP Selesai`.
- [ ] Baru mulai V1.1.

**Status 2026-12-10:**
- Automated lulus: analyze, 185 Flutter tests, 59 Deno tests, 72 pgTAP tests.
- Rebranding + signing selesai; AAB release terverifikasi tetapi dibangun
  dengan `env/prod.json` kosong — **jangan diunggah**.
- Blocked: Supabase cloud + secret LLM produksi, Play Console, review hukum,
  screenshot store, dan review visual HP (adb terputus).
- Runbook: `docs/runbook-release.md`; laporan: `docs/test-reports/mvp-release.md`.

**Status 2026-12-11 (produksi):**
- Supabase cloud `bilangaja` (`kscsgrhtwyfqwjasbrsi`, `ap-southeast-1`)
  dibuat; 8 migrasi diterapkan via `db push`; `parse-transaction` dan
  `delete-account` dideploy; secret LLM di-set; function grants
  SECURITY DEFINER direvoke; `db lint` produksi bersih.
- Auth produksi: anonymous + manual linking aktif, site URL
  `https://bilangaja.com`, redirect `bilangaja://login-callback`,
  Google provider aktif.
- Uji produksi API: `es teh` → confirmed; `jual saham` → income
  Lain-lain; delete-account lulus; RLS dua anon user lulus (A 4 dompet +
  1 transfer, B 3 dompet + 0 transfer).
- AAB produksi clean build 67,8 MB + APK 70 MB; `jar verified`
  (CN `bilangaja.com`); `prod.local.json` memakai publishable key.
- Legacy `anon`/`service_role` disabled; legacy JWT secret revoked;
  functions memakai env publishable/secret baru dan sudah diuji ulang.
- Sisa: redirect URI Google Cloud, Sentry/PostHog, Play Console + closed
  testing, regression rilis.
- **Distribusi beta gratis:** GitHub pre-release `v0.1.0-beta.1` (APK +
  checksum) dibuat 2026-12-12; Play Console $25 ditunda. Detail:
  `docs/test-reports/beta-release.md`.
- Detail produksi: `docs/test-reports/production-setup.md`.

