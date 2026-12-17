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

**Catatan:** akurasi LLM live (16 kasus yang belum resolve + seluruh
dataset) belum diukur di run ini; script evaluasi live manual/nightly
menyusul di Fase 2–3 agar tidak memanggil LLM asli di CI.

## Test

- Flutter: **215 tests passed** (analyze bersih).
- Deno: **70 tests passed** (fmt/lint bersih).
- Test baru: `wallet_matcher_test.dart`, `wallet_matcher_test.ts`,
  `capture_controller_test.dart` (dompet tidak mengubah kategori).

## Sisa

- Fase 2: prompt `parse-v3` + few-shot.
- Fase 3: efisiensi retry/timeout + metrik `category_source`/`wallet_source`.
- Fase 4 opsional: belajar rule dompet dari koreksi.
- Evaluasi LLM live manual/nightly.
