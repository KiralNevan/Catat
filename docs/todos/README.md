# TODO Eksekusi — Aturan dan Urutan

Folder ini adalah tracker eksekusi. Satu fitur dikerjakan sampai gate-nya selesai, baru lanjut fitur berikutnya.

## File

| File | Isi |
|---|---|
| `mvp.md` | Fondasi + F0–F8, F15, F18 + rilis MVP |
| `v1.1.md` | F9, F10, F17, F19 + rilis V1.1 |
| `v1.2.md` | F11–F14, F16 + iOS + rilis V1.2 |
| `../superpowers/plans/features/README.md` | Index plan per fitur (F1 satu file, F2 satu file, dst.) |

## Legenda Status

| Status | Arti |
|---|---|
| `⬜ Belum mulai` | Belum ada pekerjaan |
| `🟨 FE` | Sedang/ sudah di tahap frontend |
| `🟦 BE` | Frontend selesai, sedang di backend |
| `🟪 Validasi` | FE + BE selesai, sedang divalidasi |
| `✅ Selesai` | Gate fitur lulus semua |
| `⛔ Blocked` | Menunggu keputusan/akses |

## Aturan

1. Kerjakan **satu fitur** sampai `✅ Selesai`. Jangan membuka fitur berikutnya di tengah jalan.
2. Urutan per fitur: **FE → BE → Validasi**.
3. FE boleh memakai data mock/fake API. Jangan menunggu backend.
4. BE harus mengikuti plan: migrasi, RLS, Zod, test.
5. Validasi wajib membuktikan FE + BE bekerja bersama, termasuk offline, dua akun, dan prompt injection bila relevan.
6. Centang checkbox hanya jika pekerjaan benar-benar selesai dan bukti sudah dijalankan.
7. Ubah baris `Status:` saat berpindah tahap.
8. Jika ada blocker, tulis `⛔ Blocked` + alasannya di fitur itu.
9. Jangan mengubah urutan fitur tanpa memperbarui `AGENTS.md` dan file ini.
10. Detail teknis ada di **satu file per fitur** di `docs/superpowers/plans/features/{mvp,v1.1,v1.2}/`. TODO ini adalah tracker, bukan pengganti plan.
11. Phase plan (`...-mvp.md`, `...-v1.1.md`, `...-v1.2.md`) hanya memuat fondasi, migrasi, index fitur, dan rilis.

## Format Bukti

Saat menyelesaikan validasi, tambahkan catatan singkat di bawah gate fitur:

```md
**Bukti validasi (YYYY-MM-DD):**
- `flutter test` — 128 passed
- `supabase test db` — 24 passed
- Manual Pixel 7 Android 14 — capture offline → online OK
- Tidak ada temuan kritis di RLS dua akun
```

Jangan menulis "sudah dites" tanpa perintah/hasil.

## Urutan Fitur

### MVP

```
Fondasi → F0 → F1 → F2 → F4 → F3 → F5 → F8 → F15 → F6 → F7 → F18 → Rilis MVP
```

Catatan: F4 sebelum F3 karena F3 membutuhkan sheet koreksi transaksi. F15 sebelum F6 karena widget harus menghormati app lock.

### V1.1

```
F9 → F10 → F17 → F19 → Rilis V1.1
```

### V1.2

```
F11 → F12 → F13 → F14 → F16 → iOS → Rilis V1.2
```

## Mulai Dari Mana

1. Baca `AGENTS.md`.
2. Baca master plan + plan MVP.
3. Buka `docs/todos/mvp.md`.
4. Kerjakan **Fondasi** sampai gate-nya selesai.
5. Lanjut F0, F1, dan seterusnya sesuai urutan.
