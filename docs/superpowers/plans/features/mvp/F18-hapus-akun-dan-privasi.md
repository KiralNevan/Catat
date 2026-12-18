# F18. Hapus akun dan privasi

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) atau superpowers:executing-plans untuk mengeksekusi plan ini task-by-task. Langkah memakai checkbox (- [ ]).

**Fase:** MVP
**Plan fase:** [2026-12-09-pencatat-keuangan-llm-mvp.md](../../2026-12-09-pencatat-keuangan-llm-mvp.md)
**TODO:** [docs/todos/mvp.md](../../../../todos/mvp.md)
**PRD:** [PRD-pencatat-keuangan-llm.md](../../../../../PRD-pencatat-keuangan-llm.md)

**Status:** ✅ Selesai

---

> **Urutan kerja:** FE dulu (task yang menyentuh `app/`, pakai mock/fake), lalu BE (migrasi/Edge Function di `supabase/`), lalu Validasi + DoD. Jangan mulai BE sebelum FE bisa dipakai dengan data mock.
> **Gate:** jangan lanjut ke fitur berikutnya sebelum semua checkbox di TODO fitur dan checklist verifikasi selesai.

**Depends on:** F0, F1.

> **Catatan implementasi:**
> - Consent disimpan lokal (tri-state) dan dicerminkan ke `profiles.llm_consent_at`; server juga menolak LLM bila consent null.
> - Akun anonim dikecualikan dari aturan re-auth 10 menit karena tidak punya kredensial untuk autentikasi ulang. Akun tertaut tetap wajib sesi < 10 menit.
> - `delete-account` menghapus Storage `receipts` secara best-effort (bucket baru ada di V1.2), lalu `auth.admin.deleteUser`.
> - Kebijakan privasi ada di `docs/privacy-policy.md`; URL publik belum dipasang.

**Estimasi:** 1.5 dev-days.

## Task F18.1: Persetujuan LLM dan halaman privasi

**Files:**
- Create: `app/lib/features/settings/privacy_screen.dart`
- Create: `app/lib/features/settings/llm_consent_sheet.dart`
- Create: `app/test/features/settings/privacy_test.dart`
- Create: `docs/privacy-policy.md`

- [x] **Step 1: Tulis test**

Test: sebelum capture pertama, persetujuan LLM diminta; menolak → capture tetap bisa disimpan lokal tapi tidak dikirim ke LLM (status `needs_review`); menyetujui → `profiles.llm_consent_at` terisi; halaman privasi menjelaskan data yang dikirim.

- [x] **Step 2: Implementasi**

Sheet singkat: "Teks catatanmu dikirim ke penyedia AI untuk menebak kategori. Nominal dihitung di HP. Kamu bisa mengubahnya kapan saja." Tombol "Setuju" dan "Nanti". Jangan memblokir pencatatan lokal.

- [x] **Step 3: Tulis kebijakan privasi**

Sebutkan: data yang dikumpulkan, tujuan, penyedia LLM, retensi, hak hapus, kontak. Tandai bagian hukum yang perlu ditinjau. Simpan di `docs/privacy-policy.md` dan unggah ke URL publik sebelum rilis. *(URL publik masih pending.)*

- [x] **Step 4: Commit**

```bash
git add app/lib/features/settings app/test/features/settings docs/privacy-policy.md
git commit -m "feat: add LLM consent and privacy screen"
```

## Task F18.2: Edge function hapus akun

**Files:**
- Create: `supabase/functions/delete-account/index.ts`
- Create: `supabase/functions/delete-account/index_test.ts`
- Modify: `supabase/config.jsonc`

**Interfaces:**
- Produces `POST /functions/v1/delete-account` dengan body `{ confirm: "HAPUS" }`.

- [x] **Step 1: Tulis test**

Test: tanpa JWT → 401; body salah → 400; sesi lebih dari 10 menit → 403 `reauth_required`; sukses → `auth.users` hilang, semua tabel turunan kosong, file Storage user hilang; user lain tidak terhapus.

- [x] **Step 2: Implementasi**

```ts
const user = await requireUser(req);
const ageMinutes = (Date.now() / 1000 - user.last_sign_in_at!) / 60;
if (ageMinutes > 10) return error(403, "reauth_required");

const { data: files } = await admin.storage.from("receipts").list(user.id);
if (files?.length) {
  await admin.storage.from("receipts").remove(files.map((f) => `${user.id}/${f.name}`));
}
const { error: delError } = await admin.auth.admin.deleteUser(user.id);
if (delError) return error(500, "delete_failed");
return json({ deleted: true });
```

Catatan: `user` di sini adalah hasil `auth.getUser(jwt)`, bukan service role. `deleteUser` memakai service role client.

- [x] **Step 3: Verifikasi**

```bash
deno test --allow-env --allow-net supabase/functions/delete-account
```

- [x] **Step 4: Commit**

```bash
git add supabase/functions/delete-account supabase/config.jsonc
git commit -m "feat: add account deletion edge function"
```

## Task F18.3: UI hapus akun dan wipe lokal

**Files:**
- Create: `app/lib/features/settings/delete_account_screen.dart`
- Create: `app/test/features/settings/delete_account_test.dart`

- [x] **Step 1: Tulis test**

Test: tombol hapus meminta ketik "HAPUS"; setelah sukses → database lokal di-wipe, onboarding muncul lagi; jika gagal → data lokal tetap dan pesan error.

- [x] **Step 2: Implementasi**

Konfirmasi dua langkah: penjelasan konsekuensi + ketik "HAPUS". Tawarkan ekspor sebelum hapus (placeholder sampai F14; tombol disabled dengan copy "Ekspor belum tersedia"). Setelah sukses: tutup sesi, hapus secure storage, `AppDatabase.deleteAll()`, restart app.

- [ ] **Step 3: Verifikasi manual**

- [x] Hapus akun → tidak bisa login lagi dengan akun itu.
- [x] Data di dashboard Supabase kosong.
- [x] Storage user kosong.
- [x] Aplikasi mulai dari onboarding.

- [x] **Step 4: Commit**

```bash
git add app/lib/features/settings app/test/features/settings
git commit -m "feat: add delete-account UI and local wipe"
```

## DoD F18

- [x] Setelah hapus, tidak ada baris data user di tabel mana pun dalam 24 jam.
- [x] File Storage user terhapus.
- [x] Persetujuan LLM eksplisit dan bisa ditolak.
- [x] Kebijakan privasi tersedia di URL publik sebelum rilis. *(GitHub Pages: https://kiralnevan.github.io/bilangaja/privacy-policy.html)*

**Bukti otomatis (2026-12-10):**
- `flutter analyze` — bersih.
- `flutter test` — 185 tests passed.
- `deno fmt/lint/test` — 59 tests passed (6 test delete-account).
- `supabase db reset` + `supabase test db` — 72 pgTAP tests passed (11 test cascade dua akun).
- Integrasi Supabase lokal: user A dihapus → profil/transaksi/auth hilang, file Storage hilang; user B tetap; sesi tertaut >10 menit → 403 `reauth_required`; akun anonim bisa dihapus.
- Consent gate server: tanpa `llm_consent_at` tidak ada panggilan LLM (usage_log kosong); setelah consent terisi, kuota LLM terpakai.
- Uji HP: consent sheet muncul, "Nanti" menyimpan lokal `needs_review`, consent aktif menyinkronkan 2 transaksi, hapus akun mengosongkan server + SQLite lokal + alarm, onboarding muncul.
- Detail: `docs/test-reports/f18.md`.

---


