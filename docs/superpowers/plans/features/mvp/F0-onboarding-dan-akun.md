# F0. Onboarding dan akun

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) atau superpowers:executing-plans untuk mengeksekusi plan ini task-by-task. Langkah memakai checkbox (- [ ]).

**Fase:** MVP
**Plan fase:** [2026-12-09-pencatat-keuangan-llm-mvp.md](../../2026-12-09-pencatat-keuangan-llm-mvp.md)
**TODO:** [docs/todos/mvp.md](../../../../todos/mvp.md)
**PRD:** [PRD-pencatat-keuangan-llm.md](../../../../../PRD-pencatat-keuangan-llm.md)

**Status:** 🟪 Validasi (kode FE+BE selesai; manual gate pending)

---

> **Urutan kerja:** FE dulu (task yang menyentuh `app/`, pakai mock/fake), lalu BE (migrasi/Edge Function di `supabase/`), lalu Validasi + DoD. Jangan mulai BE sebelum FE bisa dipakai dengan data mock.
> **Gate:** jangan lanjut ke fitur berikutnya sebelum semua checkbox di TODO fitur dan checklist verifikasi selesai.

**Depends on:** Task 0.1–0.5, 0.8.

**Estimasi:** 2.5 dev-days.

## Task F0.1: Auth service dan sesi anonim

**Files:**
- Create: `app/lib/core/auth/auth_service.dart`
- Create: `app/lib/core/auth/auth_providers.dart`
- Create: `app/lib/core/security/secure_store.dart`
- Create: `app/test/core/auth/auth_service_test.dart`

**Interfaces:**
- Produces:
```dart
abstract class AuthService {
  Future<Session?> currentSession();
  Future<Session> signInAnonymously();
  Future<void> signInWithGoogle();
  Future<void> sendEmailOtp(String email);
  Future<Session> verifyEmailOtp(String email, String token);
  Future<void> linkAnonymousToGoogle();
  Future<void> linkAnonymousToEmail(String email);
  Future<void> signOut();
}
```

- [ ] **Step 1: Tulis test dengan fake Supabase client**

Test: belum ada sesi → `signInAnonymously` dipanggil; sesi tersimpan di secure storage; `signOut` menghapus token.

- [ ] **Step 2: Implementasi `AuthService`**

Aktifkan **Anonymous Sign-Ins** di Supabase Auth, tambahkan redirect URL OAuth ke allow-list, dan set OTP expiry/rate limit. Supabase Flutter menyimpan sesi otomatis; `secure_store` menyimpan flag onboarding dan preferensi lokal. Jangan menyimpan token manual kecuali SDK tidak melakukannya.

- [ ] **Step 3: Bootstrap profil**

Setelah sesi pertama, panggil `select` ke `profiles`. Jika belum ada (mis. trigger terlambat), retry 3x dengan backoff 300 ms; jika tetap tidak ada, tampilkan error "Coba lagi".

- [ ] **Step 4: Verifikasi**

```bash
cd app && flutter test test/core/auth
```

- [ ] **Step 5: Commit**

```bash
git add app/lib/core/auth app/lib/core/security/secure_store.dart app/test/core/auth
git commit -m "feat: add anonymous auth and session bootstrap"
```

## Task F0.2: Layar onboarding dan capture pertama

**Files:**
- Create: `app/lib/features/onboarding/onboarding_screen.dart`
- Create: `app/lib/features/onboarding/onboarding_controller.dart`
- Create: `app/lib/features/onboarding/widgets/{intro_page,sample_chip,tone_selector,reminder_picker}.dart`
- Create: `app/test/features/onboarding/onboarding_test.dart`

**Interfaces:**
- Produces: `OnboardingController.complete({tone, reminderHour})`; route `/onboarding`.

- [ ] **Step 1: Tulis test alur onboarding**

Test: 3 halaman bisa digeser; tap contoh "makan siang 25rb" mengisi kotak capture; pilih nada "santai"; selesai → flag onboarding tersimpan.

- [ ] **Step 2: Implementasi layar**

Halaman 1: nilai jual "Catat 5 detik, cukup ngomong." Halaman 2: contoh yang bisa ditap. Halaman 3: pilih nada + jam pengingat. Tombol "Mulai catat" langsung ke `/capture`. Tidak ada login di awal.

- [ ] **Step 3: Simpan preferensi**

Update `profiles` (`tone`, `payday_day` bila diisi) lewat Supabase; simpan `onboarding_done` di secure storage. Jika offline, simpan lokal dan kirim saat online.

- [ ] **Step 4: Verifikasi**

```bash
cd app && flutter test test/features/onboarding
```

- [ ] **Step 5: Commit**

```bash
git add app/lib/features/onboarding app/test/features/onboarding
git commit -m "feat: add onboarding and first-capture flow"
```

## Task F0.3: Upgrade akun anonim

**Files:**
- Create: `app/lib/features/onboarding/upgrade_account_sheet.dart`
- Create: `app/lib/features/onboarding/upgrade_controller.dart`
- Create: `app/test/features/onboarding/upgrade_test.dart`

- [ ] **Step 1: Tulis test**

Test: setelah transaksi ke-3, sheet muncul sekali; "Nanti" menutup tanpa memblokir; login Google berhasil → `user_id` tetap sama dan transaksi lokal tetap ada.

- [ ] **Step 2: Implementasi**

Gunakan `linkIdentity` untuk Google dan `updateUser` + verifikasi OTP untuk email. Jika SDK versi saat implementasi tidak mendukung linking, fallback: simpan `anon_id`, login ke akun baru, lalu panggil edge function `merge-anonymous-data` (tambahkan fungsi ini bila perlu). Tulis keputusan di komentar.

- [ ] **Step 3: Verifikasi manual**

Di perangkat: catat 3 transaksi anonim → upgrade Google → cek daftar dan ringkasan tetap sama.

- [ ] **Step 4: Commit**

```bash
git add app/lib/features/onboarding app/test/features/onboarding
git commit -m "feat: add anonymous-to-account upgrade flow"
```

## Task F0.4: Analytics onboarding

- [ ] Tambahkan event `onboarding_started`, `onboarding_completed`, `anonymous_upgraded` tanpa PII.
- [ ] Test property tidak memuat email/teks.
- [ ] Commit: `feat: add onboarding analytics`.

## DoD F0

- [ ] Transaksi pertama bisa dicatat tanpa login.
- [ ] Setelah upgrade, data anonim tetap ada.
- [ ] OTP salah/lebih batas menampilkan pesan jelas.
- [ ] Onboarding selesai < 60 detik pada uji 5 orang.

---


