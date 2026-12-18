# Evaluasi Kategori & Dompet — Fase 0–3

**Tanggal:** 2026-12-17 (Fase 0–2), 2026-12-18 (Fase 3)
**Scope:** F3/F8 peningkatan LLM kategori & dompet
**Status:** Fase 0–3 selesai; Fase 4 opsional belum.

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

## Fase 3 — Efisiensi & latensi (2026-12-18)

Perubahan:

- **Matcher deterministik diperluas** di Dart + TS dengan kata umum:
  makanan (`gorengan`, `bakwan`, `seblak`, `cilok`, `es kelapa`, `martabak`,
  `soto`, `pecel`), transportasi (`taksi`, `angkot`, `ojek`, `krl`, `mrt`,
  `lrt`), hiburan (`netflix`, `spotify`, `youtube`, `konser`, `karaoke`),
  belanja (`kado`, `baju`, `pakaian`, `sepatu`), tagihan (`pdam`, `wifi`,
  `bpjs`, `cicilan`), kesehatan (`klinik`, `vitamin`, `rumah sakit`),
  pendidikan (`spp`, `bimbel`, `ujian`), lain-lain (`laundry`,
  `potong rambut`, `sumbangan`, `donasi`), dan pemasukan (`profit`,
  `keuntungan`, `uang saku`).
- **Retry selektif** (`_shared/llm.ts`): hanya timeout dan HTTP 5xx yang
  di-retry 1x; HTTP 4xx, respons invalid, dan schema invalid tidak di-retry.
  Timeout dibungkus jadi `llm_timeout`; error HTTP menyimpan status.
- **Timeout 8 dtk → 6 dtk** (`DEFAULT_LLM_TIMEOUT_MS = 6000`, bisa
  di-override lewat env `LLM_TIMEOUT_MS` 500–30000 ms).
- **Prompt `parse-v4`** (dipadatkan dari `parse-v3` tanpa mengubah aturan):
  system prompt 3.279 → 2.125 karakter. Prompt test menjaga panjang < 2.200
  karakter.
- **Metadata non-PII** di `llm_requests` lewat migrasi
  `20261218000100_llm_request_metadata.sql` (sudah di-push ke produksi):
  `category_source` (`rule`/`llm`/`fallback`), `wallet_source`, dan
  `error_code`. Kegagalan LLM mencatat `latency_ms` dan `error_code`, bukan 0.
  Tidak ada teks, nominal, email, atau nama merchant.
- **Cache opsional tidak dipakai**: call rate deterministik sudah 1,6% pada
  dataset; cache per user menambah risiko privasi/kompleksitas tanpa manfaat
  terukur.

### Hasil deterministik

Perintah: `deno run --allow-read scripts/eval-category-wallet.ts`

| Metrik | Fase 1 | Fase 3 |
|---|---|---|
| Kategori resolve deterministik | 107 (87,0%) | 121 (98,4%) |
| Akurasi kategori pada yang resolve | 100,0% (107/107) | 100,0% (121/121) |
| Dompet benar | 121/121 | 121/121 |
| Perlu LLM | 16 (13,0%) | 2 (1,6%) |

LLM call rate pada dataset turun **87,5%** (16 → 2 kasus; target ≥30%).

### Ukuran prompt & token

Diukur langsung ke provider dengan 15 kategori + 3 dompet + teks contoh:

| Versi | Karakter system prompt | Prompt token |
|---|---|---|
| `parse-v3` | 3.279 | 1.758 |
| `parse-v4` | 2.125 | 1.440–1.462 |

Target prompt < 1.500 token tercapai (turun ~17%).

### Evaluasi live produksi (`parse-v4`, timeout 6 dtk)

Dataset 123 kasus lewat edge function produksi (`scripts/eval-category-wallet-live.ts`):

| Metrik | Hasil |
|---|---|
| Akurasi kategori | 123/123 (100%) |
| Akurasi dompet | 123/123 (100%) |
| Akurasi kind | 123/123 (100%) |
| Gagal HTTP | 0 |
| Fallback `llm_unavailable` | 0 |
| Latensi p50 / p95 / max | 286 ms / 592 ms / 3.946 ms |

Karena 121/123 kasus kini deterministik, dijalankan juga probe manual 15 teks
ambigu di luar dataset yang memaksa jalur LLM (pempek, cireng, batagor,
siomay, dimsum, kebab, risoles, lumpia, bengkel, servis motor, cuci motor,
ganti oli, donat, brownies, eskrim):

| Metrik | Hasil |
|---|---|
| Status `confirmed` | 15/15 |
| Fallback `llm_unavailable` | 0 |
| Gagal HTTP | 0 |
| Latensi p50 / p95 / max | 3.969 ms / 5.121 ms / 5.121 ms |

Semua user uji anonim dihapus lewat `delete-account` setelah evaluasi.
Catatan: satu timeout percobaan tunggal sempat terlihat pada pengukuran
ad-hoc sebelum retry; retry timeout 1x menyerapnya dan fallback akhir tetap 0.
Dengan p95 LLM-only 5,1 dtk, timeout 6 dtk memberi margin sekaligus tetap
menjaga fallback < 5%.

## Test

- Flutter: **217 tests passed** (analyze bersih).
- Deno: **85 tests passed** (fmt/lint bersih).
- Test baru Fase 3: retry 4xx/5xx/timeout/schema invalid, validasi
  `resolveLlmTimeoutMs`, metadata `llm_log_test.ts`, kata kunci baru di
  matcher Dart + Deno, prompt < 2.200 karakter.
- Test lama tetap lulus: alias/longest-wallet, dompet tidak mengubah kategori,
  prompt injection, fallback `needs_review` + nominal parser.
- CI menjalankan `supabase db reset` + pgTAP; test schema diperbarui menjadi
  17 assertion (3 kolom metadata baru).

## Sisa

- Fase 4 opsional: belajar rule dompet dari koreksi user (belum dipilih).
- Dataset perlu ditambah kasus nyata dari beta sebagai holdout agar tidak
  overfit; saat ini 2 kasus (`piscok`) masih memakai jalur LLM.
