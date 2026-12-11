# F6. Widget dan shortcut

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) atau superpowers:executing-plans untuk mengeksekusi plan ini task-by-task. Langkah memakai checkbox (- [ ]).

**Fase:** MVP
**Plan fase:** [2026-12-09-pencatat-keuangan-llm-mvp.md](../../2026-12-09-pencatat-keuangan-llm-mvp.md)
**TODO:** [docs/todos/mvp.md](../../../../todos/mvp.md)
**PRD:** [PRD-pencatat-keuangan-llm.md](../../../../../PRD-pencatat-keuangan-llm.md)

**Status:** ✅ Selesai (otomatis + build + uji widget/deep link di HP PASS)

---

> **Urutan kerja:** FE dulu (task yang menyentuh `app/`, pakai mock/fake), lalu BE (migrasi/Edge Function di `supabase/`), lalu Validasi + DoD. Jangan mulai BE sebelum FE bisa dipakai dengan data mock.
> **Gate:** jangan lanjut ke fitur berikutnya sebelum semua checkbox di TODO fitur dan checklist verifikasi selesai.

**Depends on:** F1, F15 (kunci aplikasi).

> Catatan implementasi: `WidgetService` ada di `core/widgets` agar capture/delete bisa memanggilnya. Widget total disimpan dengan key `widget_total`, dan app lock selalu memaksa total kosong. Sejak rebranding, scheme deep link adalah `bilangaja://` dan widget memakai label bilangaja.

**Estimasi:** 2.5 dev-days.

## Task F6.1: Deep link dan shortcut

**Files:**
- Create: `app/lib/features/widget_bridge/deep_link_handler.dart`
- Modify: `app/lib/core/router/app_router.dart`
- Modify: `app/android/app/src/main/AndroidManifest.xml`
- Create: `app/test/features/widget_bridge/deep_link_test.dart`

- [x] **Step 1: Tulis test**

Test: URI `bilangaja://capture?mode=voice` membuka layar Catat dan langsung memulai mic; `bilangaja://capture` membuka keyboard; URI tidak dikenal diabaikan.

- [x] **Step 2: Implementasi**

Daftarkan scheme `bilangaja` di AndroidManifest. `app_links` menangani cold start dan warm start. Router melakukan redirect setelah auth/onboarding selesai.

- [x] **Step 3: Commit**

```bash
git add app/lib/features/widget_bridge app/lib/core/router app/android/app/src/main/AndroidManifest.xml app/test/features/widget_bridge
git commit -m "feat: add capture deep links"
```

## Task F6.2: Widget Android

**Files:**
- Create: `app/android/app/src/main/res/layout/catat_widget.xml`
- Create: `app/android/app/src/main/res/xml/catat_widget_info.xml`
- Create: `app/android/app/src/main/kotlin/.../CatatWidgetProvider.kt`
- Create: `app/lib/features/widget_bridge/widget_service.dart`
- Modify: `app/lib/main.dart`
- Create: `app/test/features/widget_bridge/widget_service_test.dart`

- [x] **Step 1: Implementasi widget**

Widget berisi teks "bilangaja" dan tombol mic. Tap teks membuka deep link capture; tap mic membuka `mode=voice`. Widget tidak menampilkan nominal default. Update widget saat total hari ini berubah hanya jika setting privasi mengizinkan.

- [x] **Step 2: Sinkronkan data widget**

`WidgetService.updateTodayTotal(int? total)` dipanggil setelah capture/delete; jika `total == null`, widget hanya menampilkan "bilangaja". Simpan preferensi `widget_show_total` di secure storage.

- [x] **Step 3: Tulis test service**

Test: total null → tidak ada data sensitif; total 25000 + setting off → tidak ditampilkan; setting on → format Rp25.000.

- [ ] **Step 4: Verifikasi manual**

Checklist di perangkat Android 12+ dan Android 14:
- [ ] Tap teks membuka capture dalam < 1 detik.
- [ ] Tap mic langsung mendengarkan.
- [ ] Widget tidak menampilkan nominal saat app lock aktif.
- [ ] Widget bertahan setelah reboot.

- [ ] **Step 5: Commit**

```bash
git add app/android app/lib/features/widget_bridge app/lib/main.dart app/test/features/widget_bridge
git commit -m "feat: add Android home screen widget and shortcuts"
```

## DoD F6

- [ ] Dari home screen ke mic aktif maksimal 2 tap.
- [ ] Widget tidak membocorkan nominal default.
- [ ] App lock memblokir data widget.
- [ ] Uji di 2 ukuran layar.

---


