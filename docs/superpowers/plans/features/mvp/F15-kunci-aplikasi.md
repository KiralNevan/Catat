# F15. Kunci aplikasi: PIN dan biometrik

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) atau superpowers:executing-plans untuk mengeksekusi plan ini task-by-task. Langkah memakai checkbox (- [ ]).

**Fase:** MVP
**Plan fase:** [2026-12-09-pencatat-keuangan-llm-mvp.md](../../2026-12-09-pencatat-keuangan-llm-mvp.md)
**TODO:** [docs/todos/mvp.md](../../../../todos/mvp.md)
**PRD:** [PRD-pencatat-keuangan-llm.md](../../../../../PRD-pencatat-keuangan-llm.md)

**Status:** ✅ Selesai (otomatis + uji HP PASS; biometrik fisik/perangkat kedua menyusul)

---

> **Urutan kerja:** FE dulu (task yang menyentuh `app/`, pakai mock/fake), lalu BE (migrasi/Edge Function di `supabase/`), lalu Validasi + DoD. Jangan mulai BE sebelum FE bisa dipakai dengan data mock.
> **Gate:** jangan lanjut ke fitur berikutnya sebelum semua checkbox di TODO fitur dan checklist verifikasi selesai.

**Depends on:** F0.`n`n> Catatan implementasi: hash PBKDF2 120k berjalan di main isolate dan bisa memblokir UI sekitar 1 detik saat setup/unlock; batas percobaan 5x dengan jeda 30 detik. Biometrik memakai `local_auth` + `FlutterFragmentActivity`.

**Estimasi:** 1.5 dev-days.

## Task F15.1: PIN hash dan secure storage

**Files:**
- Create: `app/lib/core/security/pin_hasher.dart`
- Create: `app/lib/core/security/app_lock.dart`
- Create: `app/test/core/security/pin_hasher_test.dart`

**Interfaces:**
- Produces:
```dart
class PinHasher {
  static Future<String> hash(String pin, {required Uint8List salt});
  static Future<bool> verify(String pin, String stored);
}
abstract class AppLock {
  Future<bool> isEnabled();
  Future<void> enableWithPin(String pin);
  Future<bool> unlockWithPin(String pin);
  Future<bool> unlockWithBiometrics();
  Future<void> disable();
}
```

- [x] **Step 1: Tulis test**

Test: PIN 6 digit di-hash dengan salt acak; hash berbeda untuk PIN sama + salt berbeda; verify benar/salah; PIN < 6 digit ditolak; tidak ada PIN plaintext di storage.

- [x] **Step 2: Implementasi**

PBKDF2-HMAC-SHA256, 120.000 iterasi, salt 16 byte, simpan `salt:hash` di `flutter_secure_storage`. Jangan memakai SHA256 polos. PIN hanya lokal, tidak dikirim ke server.

- [x] **Step 3: Commit**

```bash
git add app/lib/core/security app/test/core/security
git commit -m "feat: add PIN hashing and secure app lock"
```

## Task F15.2: Lifecycle lock

**Files:**
- Modify: `app/lib/app.dart`
- Create: `app/lib/features/security/lock_screen.dart`
- Create: `app/test/features/security/lifecycle_lock_test.dart`

- [x] **Step 1: Tulis test**

Test: app pause >30 detik → resume menampilkan lock; pause <30 detik → tidak; biometrik gagal 3x → fallback PIN; PIN benar → masuk; PIN salah 5x → jeda 30 detik.

- [x] **Step 2: Implementasi**

`WidgetsBindingObserver` menyimpan `pausedAt`. Lock screen tidak menampilkan data di app switcher; gunakan `FLAG_SECURE` saat lock. Timeout bisa diatur di Profil (0/30/60 detik).

- [x] **Step 3: Verifikasi**

```bash
cd app && flutter test test/features/security
```

- [x] **Step 4: Commit**

```bash
git add app/lib/app.dart app/lib/features/security app/test/features/security
git commit -m "feat: lock app after background timeout"
```

## Task F15.3: FLAG_SECURE dan screenshot

**Files:**
- Create: `app/android/app/src/main/kotlin/.../SecureScreen.kt`
- Create: `app/lib/core/security/secure_screen.dart`
- Modify: `app/lib/features/security/lock_screen.dart`
- Create: `app/test/core/security/secure_screen_test.dart`

- [x] **Step 1: Implementasi platform channel**

`SecureScreen.setEnabled(bool)` memanggil `FLAG_SECURE` di window Android. Aktif secara default di layar lock, detail transaksi, dan struk; bisa dimatikan pengguna untuk screenshot rekap.

- [x] **Step 2: Tulis test**

Test: method channel dipanggil dengan benar; saat widget dispose, flag dimatikan; pengaturan off tidak memanggil flag.

- [x] **Step 3: Verifikasi manual**

- [ ] Screenshot di layar detail diblokir.
- [ ] App switcher menampilkan layar kosong.
- [ ] Setting off mengizinkan screenshot.

- [x] **Step 4: Commit**

```bash
git add app/android app/lib/core/security app/lib/features/security app/test/core/security
git commit -m "feat: add FLAG_SECURE for sensitive screens"
```

## DoD F15

- [x] PIN dan biometrik bisa diaktifkan saat onboarding/Profil.
- [x] Lock setelah 30 detik background (default).
- [x] PIN tidak pernah disimpan plaintext.
- [x] Layar sensitif terlindungi screenshot.

---


