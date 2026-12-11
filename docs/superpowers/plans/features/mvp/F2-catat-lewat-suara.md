# F2. Catat lewat suara

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) atau superpowers:executing-plans untuk mengeksekusi plan ini task-by-task. Langkah memakai checkbox (- [ ]).

**Fase:** MVP
**Plan fase:** [2026-12-09-pencatat-keuangan-llm-mvp.md](../../2026-12-09-pencatat-keuangan-llm-mvp.md)
**TODO:** [docs/todos/mvp.md](../../../../todos/mvp.md)
**PRD:** [PRD-pencatat-keuangan-llm.md](../../../../../PRD-pencatat-keuangan-llm.md)

**Status:** ✅ Selesai (otomatis + build + uji mic di HP PASS)

---

> **Urutan kerja:** FE dulu (task yang menyentuh `app/`, pakai mock/fake), lalu BE (migrasi/Edge Function di `supabase/`), lalu Validasi + DoD. Jangan mulai BE sebelum FE bisa dipakai dengan data mock.
> **Gate:** jangan lanjut ke fitur berikutnya sebelum semua checkbox di TODO fitur dan checklist verifikasi selesai.

**Depends on:** F1.

**Estimasi:** 1.5 dev-days.

## Task F2.1: Speech service dan permission

**Files:**
- Create: `app/lib/features/capture/speech_service.dart`
- Create: `app/test/features/capture/speech_service_test.dart`
- Modify: `app/android/app/src/main/AndroidManifest.xml`

**Interfaces:**
- Produces:
```dart
abstract class SpeechService {
  Future<bool> initialize();
  Future<void> start({required void Function(String partial) onPartial});
  Future<String> stop();
  Future<void> cancel();
}
```

- [ ] **Step 1: Tulis test dengan fake plugin**

Test: permission ditolak → `start` melempar `SpeechPermissionDenied`; partial result memanggil callback; `stop` mengembalikan teks final.

- [ ] **Step 2: Implementasi**

Pakai `speech_to_text` dengan locale `id_ID`, `listenMode: ListenMode.dictation`, `partialResults: true`, `pauseFor: 3 detik`, `listenFor: 30 detik`. Minta izin mikrofon hanya saat mic pertama kali ditekan, dengan dialog penjelasan singkat.

- [ ] **Step 3: Tangani error**

Tidak ada mikrofon, izin ditolak, layanan tidak tersedia, dan hasil kosong → pesan spesifik dengan aksi ("Buka pengaturan", "Coba lagi"). Jangan crash.

- [ ] **Step 4: Verifikasi**

```bash
cd app && flutter test test/features/capture/speech_service_test.dart
```

- [ ] **Step 5: Commit**

```bash
git add app/lib/features/capture/speech_service.dart app/test/features/capture app/android/app/src/main/AndroidManifest.xml
git commit -m "feat: add speech-to-text service"
```

## Task F2.2: UI mic dan transkrip yang bisa diedit

**Files:**
- Create: `app/lib/features/capture/widgets/voice_sheet.dart`
- Modify: `app/lib/features/capture/capture_screen.dart`
- Modify: `app/lib/features/capture/capture_controller.dart`
- Create: `app/test/features/capture/voice_sheet_test.dart`

- [ ] **Step 1: Tulis test**

Test: tekan mic → sheet terbuka; transkrip partial tampil; lepas → teks masuk ke input, bukan langsung dikirim; pengguna bisa edit lalu kirim.

- [ ] **Step 2: Implementasi**

Tap mic: sheet terbuka dan langsung mendengarkan. Transkrip tampil live dan bisa diedit; tombol **Simpan** langsung menyimpan catatan (tidak perlu menekan Simpan lagi di layar Catat). Tombol batal membuang transkrip. Tampilkan level suara sederhana dan status "Mendengarkan…". Jika app di-background, `cancel`.

- [ ] **Step 3: Verifikasi manual**

Rekam "ojol delapan belas ribu" → transkrip "ojol 18 ribu" atau "ojol delapan belas ribu" → parser menghasilkan 18000. Uji di 2 perangkat berbeda.

- [ ] **Step 4: Commit**

```bash
git add app/lib/features/capture app/test/features/capture/voice_sheet_test.dart
git commit -m "feat: add voice capture sheet with editable transcript"
```

## DoD F2

- [ ] "ojol delapan belas ribu" → 18000.
- [ ] Transkrip selalu tampil sebelum kirim dan bisa diedit.
- [ ] Audio tidak disimpan dan tidak dikirim ke server.
- [ ] Izin mikrofon punya penjelasan dan fallback.

---


