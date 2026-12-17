# Evaluasi Kategori & Dompet — Fase 0–1

**Tanggal:** 2026-12-17
**Scope:** F3/F8 peningkatan LLM kategori & dompet
**Status:** Fase 0–1 selesai; Fase 2–4 belum.

## Dataset

`shared/eval/category_wallet_cases.json` — **123 kasus**:

- 89 expense, 34 income.
- Kategori: Makanan 30, Lain-lain 27, Transportasi 14, Belanja 9,
  Tagihan 9, Gaji 8, Hiburan 7, Nongkrong 6, Pendidikan 6, Kesehatan 5,
  Freelance 1, Uang saku 1.
- Dompet: Rekening bank 53, E-wallet 40, Tunai 28, tanpa sinyal 2.
- Termasuk kasus sulit yang sengaja membutuhkan LLM: piscok, seblak,
  cilok, es kelapa, gorengan, bakwan, netflix, spotify, laundry,
  potong rambut, sumbangan, uang saku, profit usaha, dll.

## Perubahan Fase 1

- Kategori sekarang dicocokkan pada teks yang sudah dibuang sinyal
  dompetnya (`stripWalletMentions`) di klien (`capture_controller.dart`)
  dan server (`parse-transaction/index.ts`).
- Alias dompet diperluas di Dart + TS: `linkaja`, `link aja`, `bsi`,
  `jago`, `bank jago`, `seabank`, `sea bank`, `jenius`, `bca digital`,
  `permata`, `cimb`, `danamon`.
- Nama dompet dicocokkan dari yang terpanjang; alias diurutkan dari yang
  terpanjang, sehingga `Bank BCA` menang atas `Bank`/`BCA`.
- Test baru: alias tambahan, longest-match, dompet tidak mengubah kategori
  (`es teh manis hangat 5000 gopay` → Makanan + E-wallet).

## Baseline deterministik

Perintah:

```bash
deno run --allow-read scripts/eval-category-wallet.ts
```

Hasil:

| Metrik | Hasil |
|---|---|
| Total kasus | 123 |
| Kategori resolve deterministik | 107 (87,0%) |
| Akurasi kategori pada yang resolve | 100,0% (107/107) |
| Kind benar pada yang resolve | 100,0% |
| Dompet resolve | 121 |
| Akurasi dompet (kasus ber-dompet) | 100,0% (121/121) |
| Kategori salah oleh matcher | 0 |
| Perlu LLM | 16 (13,0%) |

## Fase 2 — Prompt `parse-v3`

Perubahan:

- `PARSE_PROMPT_VERSION = "parse-v3"` (`_shared/prompt.ts`).
- Aturan eksplisit: dompet adalah metode bayar, bukan kategori; alias dompet
  diabaikan saat memilih kategori; makanan/minuman sehari-hari → Makanan;
  sinyal pemasukan → income; tanpa sinyal dompet `wallet_id=null` (server
  memilih default); note tanpa nominal/dompet; jangan mengarang UUID.
- Enam contoh few-shot berbasis nama kategori/dompet (tanpa UUID palsu):
  es teh + gopay, bakso + BCA, jual saham, gaji + BCA, tempe + gopay,
  dan kasus ambigu.
- Payload user diringkas lewat `buildParseLlmPayload`: hanya `now`, `text`,
  kategori `{id,name,kind}`, dompet `{id,name}`; `sessionId` dan field
  internal lain tidak dikirim ke model.
- Test baru: `prompt_test.ts` dan test payload di `llm_test.ts`.

### Evaluasi LLM live (produksi)

Script: `scripts/eval-category-wallet-live.ts` (manual, bukan CI; user uji
anonim dibuat dan dihapus; rotasi user otomatis saat kuota LLM free 429).
Dataset 123 kasus, `llm_unavailable=0`, gagal HTTP 0.

| Metrik | `parse-v2` (sebelum) | `parse-v3` (sesudah) |
|---|---|---|
| Akurasi kategori | 123/123 (100%) | 123/123 (100%) |
| Akurasi dompet | 123/123 (100%) | 123/123 (100%) |
| Akurasi kind | 123/123 (100%) | 123/123 (100%) |
| Latensi p50 | 328 ms | 261 ms |
| Latensi p95 | 4.780 ms | 4.226 ms |
| Latensi max | 6.984 ms | 7.546 ms |

Catatan: akurasi sudah mencapai ceiling pada dataset ini, sehingga nilai
utama `parse-v3` adalah aturan eksplisit + payload lebih kecil; p50/p95
tidak memburuk (p95 turun ~11,6%). Dompet tanpa sinyal dianggap dompet
default pada evaluasi live.

## Test

- Flutter: **215 tests passed** (analyze bersih).
- Deno: **72 tests passed** (fmt/lint bersih).
- Test baru: alias/longest-wallet, dompet tidak mengubah kategori,
  `prompt_test.ts`, payload ringkas di `llm_test.ts`.

## Sisa

- Fase 3: efisiensi retry/timeout + metrik `category_source`/`wallet_source`.
- Fase 4 opsional: belajar rule dompet dari koreksi.
- Dataset perlu ditambah kasus nyata dari beta agar akurasi tidak overfit.
