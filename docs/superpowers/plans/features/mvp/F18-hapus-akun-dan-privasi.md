# F18. Hapus akun dan privasi

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) atau superpowers:executing-plans untuk mengeksekusi plan ini task-by-task. Langkah memakai checkbox (- [ ]).

**Fase:** MVP
**Plan fase:** [2026-12-09-pencatat-keuangan-llm-mvp.md](../../2026-12-09-pencatat-keuangan-llm-mvp.md)
**TODO:** [docs/todos/mvp.md](../../../../todos/mvp.md)
**PRD:** [PRD-pencatat-keuangan-llm.md](../../../../../PRD-pencatat-keuangan-llm.md)

**Status:** ⬜ Belum mulai

---

> **Urutan kerja:** FE dulu (task yang menyentuh `app/`, pakai mock/fake), lalu BE (migrasi/Edge Function di `supabase/`), lalu Validasi + DoD. Jangan mulai BE sebelum FE bisa dipakai dengan data mock.
> **Gate:** jangan lanjut ke fitur berikutnya sebelum semua checkbox di TODO fitur dan checklist verifikasi selesai.

**Depends on:** F0, F1.

**Estimasi:** 1.5 dev-days.

## Task F18.1: Persetujuan LLM dan halaman privasi

**Files:**
- Create: `app/lib/features/settings/privacy_screen.dart`
- Create: `app/lib/features/settings/llm_consent_sheet.dart`
- Create: `app/test/features/settings/privacy_test.dart`
- Create: `docs/privacy-policy.md`

- [ ] **Step 1: Tulis test**

Test: sebelum capture pertama, persetujuan LLM diminta; menolak → capture tetap bisa disimpan lokal tapi tidak dikirim ke LLM (status `needs_review`); menyetujui → `profiles.llm_consent_at` terisi; halaman privasi menjelaskan data yang dikirim.

- [ ] **Step 2: Implementasi**

Sheet singkat: "Teks catatanmu dikirim ke penyedia AI untuk menebak kategori. Nominal dihitung di HP. Kamu bisa mengubahnya kapan saja." Tombol "Setuju" dan "Nanti". Jangan memblokir pencatatan lokal.

- [ ] **Step 3: Tulis kebijakan privasi**

Sebutkan: data yang dikumpulkan, tujuan, penyedia LLM, retensi, hak hapus, kontak. Tandai bagian hukum yang perlu ditinjau. Simpan di `docs/privacy-policy.md` dan unggah ke URL publik sebelum rilis.

- [ ] **Step 4: Commit**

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

- [ ] **Step 1: Tulis test**

Test: tanpa JWT → 401; body salah → 400; sesi lebih dari 10 menit → 403 `reauth_required`; sukses → `auth.users` hilang, semua tabel turunan kosong, file Storage user hilang; user lain tidak terhapus.

- [ ] **Step 2: Implementasi**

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

- [ ] **Step 3: Verifikasi**

```bash
deno test --allow-env --allow-net supabase/functions/delete-account
```

- [ ] **Step 4: Commit**

```bash
git add supabase/functions/delete-account supabase/config.jsonc
git commit -m "feat: add account deletion edge function"
```

## Task F18.3: UI hapus akun dan wipe lokal

**Files:**
- Create: `app/lib/features/settings/delete_account_screen.dart`
- Create: `app/test/features/settings/delete_account_test.dart`

- [ ] **Step 1: Tulis test**

Test: tombol hapus meminta ketik "HAPUS"; setelah sukses → database lokal di-wipe, onboarding muncul lagi; jika gagal → data lokal tetap dan pesan error.

- [ ] **Step 2: Implementasi**

Konfirmasi dua langkah: penjelasan konsekuensi + ketik "HAPUS". Tawarkan ekspor sebelum hapus (placeholder sampai F14; tombol disabled dengan copy "Ekspor belum tersedia"). Setelah sukses: tutup sesi, hapus secure storage, `AppDatabase.deleteAll()`, restart app.

- [ ] **Step 3: Verifikasi manual**

- [ ] Hapus akun → tidak bisa login lagi dengan akun itu.
- [ ] Data di dashboard Supabase kosong.
- [ ] Storage user kosong.
- [ ] Aplikasi mulai dari onboarding.

- [ ] **Step 4: Commit**

```bash
git add app/lib/features/settings app/test/features/settings
git commit -m "feat: add delete-account UI and local wipe"
```

## DoD F18

- [ ] Setelah hapus, tidak ada baris data user di tabel mana pun dalam 24 jam.
- [ ] File Storage user terhapus.
- [ ] Persetujuan LLM eksplisit dan bisa ditolak.
- [ ] Kebijakan privasi tersedia di URL publik sebelum rilis.

---


