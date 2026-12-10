# F7. Pengingat harian

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) atau superpowers:executing-plans untuk mengeksekusi plan ini task-by-task. Langkah memakai checkbox (- [ ]).

**Fase:** MVP
**Plan fase:** [2026-12-09-pencatat-keuangan-llm-mvp.md](../../2026-12-09-pencatat-keuangan-llm-mvp.md)
**TODO:** [docs/todos/mvp.md](../../../../todos/mvp.md)
**PRD:** [PRD-pencatat-keuangan-llm.md](../../../../../PRD-pencatat-keuangan-llm.md)

**Status:** ✅ Selesai

---

> **Urutan kerja:** FE dulu (task yang menyentuh `app/`, pakai mock/fake), lalu BE (migrasi/Edge Function di `supabase/`), lalu Validasi + DoD. Jangan mulai BE sebelum FE bisa dipakai dengan data mock.
> **Gate:** jangan lanjut ke fitur berikutnya sebelum semua checkbox di TODO fitur dan checklist verifikasi selesai.

**Depends on:** F1.

> Catatan implementasi: reminder opt-in lewat Profil; default jam 20.00 dari onboarding. Plugin dipin ke 22.0.0 (23.x butuh compileSdk 37). Jadwal hari ini dilewati jika sudah ada transaksi; 7 slot berikutnya tetap dipasang.

**Estimasi:** 1.5 dev-days.

## Task F7.1: Notification service

**Files:**
- Create: `app/lib/features/notifications/notification_service.dart`
- Create: `app/lib/features/notifications/notification_scheduler.dart`
- Create: `app/test/features/notifications/notification_scheduler_test.dart`
- Modify: `app/android/app/src/main/AndroidManifest.xml`

**Interfaces:**
- Produces:
```dart
abstract class NotificationScheduler {
  Future<void> scheduleDaily({required int hour, required String tone});
  Future<void> cancelToday();
  Future<void> rescheduleAfterCapture(DateTime capturedAt);
}
```

- [x] **Step 1: Tulis test dengan fake clock**

Test: jadwal 20.00 membuat notifikasi untuk 7 hari; capture pukul 19.00 membatalkan notifikasi hari itu; capture pukul 21.00 tidak membatalkan besok; setelah 3 hari tanpa transaksi, jadwal menjadi selang-seling.

- [x] **Step 2: Implementasi**

`flutter_local_notifications` + `timezone`. Gunakan `AndroidScheduleMode.inexactAllowWhileIdle` agar tidak butuh izin exact alarm. ID notifikasi = `1000 + dayOfYear % 7`. Minta izin POST_NOTIFICATIONS di Android 13 saat onboarding, dengan penjelasan.

- [x] **Step 3: Copy nada**

Tabel copy:
- `santai`: "Ada yang belum dicatat? Bilang aja."
- `serius`: "Waktunya mencatat pengeluaran hari ini."
- `galak`: "Hari ini belum catat. Yuk, sempatin sebentar."

Judul notifikasi: "Aja" (maskot bilangaja).
Tidak ada nominal di notifikasi.

- [x] **Step 4: Verifikasi**

```bash
cd app && flutter test test/features/notifications
```

- [x] **Step 5: Commit**

```bash
git add app/lib/features/notifications app/test/features/notifications app/android/app/src/main/AndroidManifest.xml
git commit -m "feat: add daily local reminder with tone-aware copy"
```

## Task F7.2: Cooldown setelah diabaikan

**Files:**
- Modify: `app/lib/features/notifications/notification_scheduler.dart`
- Create: `app/test/features/notifications/cooldown_test.dart`

- [x] **Step 1: Tulis test**

Test: 3 hari berturut-turut tidak ada transaksi → frekuensi turun ke 2 hari sekali; muncul penawaran mematikan di Profil; jika pengguna mencatat lagi → kembali harian.

- [x] **Step 2: Implementasi**

Simpan `lastCaptureDate`, `ignoredDays`, `reminderMode` di preferensi lokal. Hitung saat app dibuka (bukan saat notifikasi dikirim). Tampilkan banner halus, bukan dialog memaksa.

- [x] **Step 3: Verifikasi**

```bash
cd app && flutter test test/features/notifications
```

- [x] **Step 4: Commit**

```bash
git add app/lib/features/notifications app/test/features/notifications
git commit -m "feat: reduce reminder frequency after three ignored days"
```

## DoD F7

- [x] Notifikasi tidak muncul jika sudah mencatat hari itu.
- [x] Jam default 20.00 dan bisa diubah.
- [x] Tone sesuai profil.
- [x] Tidak ada nominal di notifikasi.
- [x] Bisa dimatikan dari Profil.

**Bukti perangkat (2026-12-10):** 7 alarm 20.00 pada 11–17 Des; hari ini dilewati karena sudah ada transaksi; payload notifikasi hanya copy tone tanpa nominal; ubah jam 07.00 dan kembali 20.00 berhasil; capture baru tidak menduplikasi jadwal; toggle mati menghapus semua alarm. Detail: [docs/test-reports/f7.md](../../../../test-reports/f7.md).

---


