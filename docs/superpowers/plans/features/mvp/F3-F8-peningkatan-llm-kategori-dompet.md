# Plan Peningkatan LLM — Kategori & Dompet

**Status:** ✅ Fase 0–4 selesai (2026-12-18)
**Scope:** F3 (kategori otomatis) + F8 (dompet & pemasukan)
**Tujuan:** menaikkan akurasi kategori/dompet, mengurangi panggilan LLM yang
tidak perlu, dan menjaga latensi tetap rendah tanpa melanggar aturan
closed-list, RLS, dan privasi.

## Baseline saat ini

- Prompt `parse-v2` (`supabase/functions/_shared/prompt.ts`) hanya berisi
  schema dan aturan umum. Belum ada contoh kategori/dompet, belum ada aturan
  bahwa dompet adalah metode bayar (bukan kategori).
- Deterministic matcher jalan lebih dulu:
  - `matchCategoryDetailed` (rules user + kamus bawaan),
  - `matchWallet` (nama dompet + alias tetap).
  - Jika semua nominal punya kategori pasti, LLM dilewati.
- LLM dipanggil hanya jika `!allMatched && llmAllowed`; satu request berisi
  `text`, `now`, daftar kategori, daftar dompet. Temperature 0, timeout 8 dtk,
  retry 1x (`llm.ts`).
- Kamus dompet masih terbatas: `gopay`, `go pay`, `ovo`, `dana`, `shopeepay`,
  `tunai`, `cash`, `rekening`, `bank`, `bca`, `bri`, `bni`, `mandiri`.
- Belum ada dataset evaluasi kategori/dompet dan belum ada metrik akurasi;
  `llm_requests` hanya mencatat latensi/ok.
- Latensi LLM lokal yang pernah terukur ~2,1 dtk untuk jalur LLM.

## Metrik keberhasilan

| Metrik | Baseline | Target |
|---|---|---|
| Akurasi kategori top-1 | belum diukur | ≥ 90% (target PRD) |
| Akurasi dompet | belum diukur | ≥ 95% |
| Akurasi kind (income/expense) | belum diukur | ≥ 95% |
| LLM call rate pada eval set | belum diukur | turun ≥ 30% |
| p95 latensi `parse-transaction` | ~2,1 dtk (LLM) | tidak naik; turun bila memungkinkan |
| Fallback `llm_unavailable` | belum diukur | < 5% |

Semua metrik diukur pada dataset evaluasi yang sama sebelum/sesudah perubahan.

## Fase 0 — Dataset evaluasi & baseline

- [x] Buat `shared/eval/category_wallet_cases.json` berisi ≥ 100 kasus:
  - makanan/minuman (es teh, kopi, bakso, tempe, susu, jajan),
  - transportasi (ojol, bensin, parkir, kereta),
  - belanja/tagihan/hiburan/kesehatan/pendidikan,
  - pemasukan (gaji, freelance, jual saham, dividen, refund, cashback),
  - dompet (BCA, BRI, BNI, Mandiri, BSI, Jago, SeaBank, Jenius, GoPay,
    OVO, DANA, ShopeePay, LinkAja, Tunai, nama dompet custom),
  - multi-item, teks ambigu, typo/singkatan, dan prompt injection,
  - kasus negatif: kata dompet tidak boleh mengubah kategori
    (contoh: `es teh manis hangat 5000 gopay` → Makanan + E-wallet).
- [x] Setiap kasus berisi expected: `kind`, `category_name`, `wallet_name`
  (boleh null).
- [x] Buat script evaluasi `scripts/eval-category-wallet.ts`:
  - menjalankan matcher lokal + (opsional) edge function,
  - mencetak akurasi per kategori/dompet/kind, LLM call rate, p50/p95 latensi,
  - **tidak** dipanggil di CI yang memakai LLM asli; CI hanya memakai fixture
    deterministik.
- [x] Catat baseline di `docs/test-reports/llm-category-wallet.md`.

**Acceptance:** baseline angka akurasi, call rate, dan latensi tercatat.

## Fase 1 — Perbaikan matcher deterministik (cepat & gratis)

- [x] Kategori dicocokkan pada teks **tanpa sinyal dompet**:
  - hitung dompet dari teks asli,
  - buat `categoryText = stripWalletMentions(text, wallets)`,
  - jalankan `matchCategoryDetailed` pada `categoryText`.
  - Test: `gopay` tidak memengaruhi kategori; `bca` tidak memengaruhi kategori.
- [x] Normalisasi alias dompet:
  - `go-pay`/`go pay`, `shopee pay`/`shopeepay`, `bca digital`, `bank bca`,
    `bsi`, `jago`, `seabank`, `jenius`, `linkaja`, `ovo`, `dana`, `gopay`,
    `tunai`, `cash`, `rekening`, `bank`.
- [x] Pencocokan nama dompet custom memakai token terpanjang (longest match)
  agar `Bank BCA` tidak kalah oleh `bank`.
- [x] Audit kamus kategori untuk tabrakan kata:
  - kata dompet tidak boleh ada di kamus kategori,
  - kata makanan/minuman/income yang sering salah ditambahkan + test regresi.
- [x] Urutan keputusan:
  1. merchant rule user,
  2. kamus bawaan setelah wallet-stripped text,
  3. LLM hanya jika masih belum yakin.
- [x] Test parser/matcher Dart + Deno untuk setiap kasus baru.

**Acceptance:** semua test deterministik lulus; tidak ada kategori yang
dipaksa oleh kata dompet.

## Fase 2 — Prompt v3 + contoh (few-shot terbatas)

- [x] Naikkan `PARSE_PROMPT_VERSION` ke `parse-v3`.
- [x] Aturan eksplisit di system prompt:
  - dompet adalah metode bayar, **bukan** kategori;
  - abaikan token dompet saat memilih kategori;
  - makanan/minuman → kategori Makanan (atau kategori user yang cocok);
  - `jual`, `gaji`, `dividen`, `refund`, `cashback`, `omzet` → income;
  - jangan mengarang ID; hanya dari daftar; ragu → null + confidence rendah;
  - note tanpa nominal dan tanpa nama dompet.
- [x] Tambahkan 4–6 contoh ringkas di prompt:
  - `es teh manis hangat 5000 gopay` → Makanan + E-wallet,
  - `bakso malang 15000 bca` → Makanan + Rekening bank,
  - `jual saham untuk 10 juta` → income Lain-lain,
  - `gaji 5jt` → income Gaji + dompet default/null sesuai daftar,
  - `tempe 1000 gopay` → Makanan + E-wallet,
  - satu contoh ambigu yang mengembalikan category_id null.
- [x] Ringkas daftar kategori/dompet di user payload (nama + id + kind;
  alias dompet bila ada) agar token tidak membengkak.
- [x] Pertahankan output schema ketat; validasi Zod tetap menolak ID di luar
  daftar.

**Acceptance:** evaluasi Fase 0 menunjukkan kenaikan akurasi kategori/dompet
dan tidak ada penurunan signifikan pada kasus prompt injection.

## Fase 3 — Efisiensi & latensi

- [x] Kurangi panggilan LLM dengan memperluas deterministic matcher
  (Fase 1) dan aturan “yakin → skip LLM”. *(kata umum Indonesia ditambah di
  Dart + TS; 121/123 resolve, 2 perlu LLM = turun 87,5% dari 16)*
- [x] Batasi retry: retry hanya untuk timeout/5xx; jangan retry 4xx.
  *(4xx, schema invalid, dan respons invalid tidak di-retry; ada test)*
- [x] Evaluasi timeout 8 dtk → 6 dtk; ukur fallback rate sebelum menurunkan.
  *(default 6 dtk, bisa di-override `LLM_TIMEOUT_MS`; live eval 0 fallback,
  15 holdout LLM 0 fallback, p95 5.121 ms < 6 dtk)*
- [x] Ukur dampak ukuran prompt (token input) terhadap latensi; targetkan
  prompt < 1.500 token. *(prompt dipadatkan ke `parse-v4`: 1.440–1.462 token
  untuk 15 kategori + 3 dompet, turun dari 1.758)*
- [x] Opsional (hanya jika aman): cache hasil per user + hash
  `normalizedText + kategori + dompet`, TTL pendek, **tanpa** berbagi data
  antar user dan tanpa menyimpan teks di log. Hapus cache saat kategori/dompet
  berubah. *(keputusan: TIDAK dipakai — call rate sudah 1,6% di eval dan cache
  menambah risiko privasi/kompleksitas tanpa manfaat terukur)*
- [x] Tambah metadata non-PII ke `llm_requests` bila diperlukan:
  `category_source`/`wallet_source` (rule/llm/fallback/null), `prompt_version`.
  Jangan mencatat teks, nominal, email, atau nama merchant. *(migrasi
  `20261218000100_llm_request_metadata.sql` menambah `category_source`,
  `wallet_source`, `error_code`; `prompt_version` sudah ada; gagal mencatat
  latency + error code)*
- [x] Pastikan kegagalan LLM tetap fallback `needs_review` dan nominal dari
  parser. *(test `buildItems fallback saat LLM null` + live eval)*

**Acceptance:** p95 latensi tidak naik; LLM call rate turun; fallback rate
tercatat. *(live eval 123 kasus: p95 592 ms, 0 fallback; LLM-only probe 15
kasus: p95 5.121 ms, 0 fallback — detail di
`docs/test-reports/llm-category-wallet.md`)*

## Fase 4 — Belajar dari koreksi dompet (opsional, setelah Fase 1–3)

- [x] Saat user mengubah dompet di sheet edit, tawarkan aturan
  “Selalu untuk kata ini?” seperti kategori. *(dialog
  `wallet_learning.dart`; event `wallet_changed` + `wallet_rule_saved`)*
- [x] Simpan pattern → wallet di tabel lokal + server (atau perluas
  `merchant_rules` dengan kolom/tipe), dengan RLS dan test dua akun.
  *(tabel `wallet_rules` server + Drift lokal schema v5; RLS own, trigger
  `validate_wallet_rule_refs`, pgTAP `012_wallet_rules_test.sql`; migrasi
  `20261219000100_wallet_rules.sql` sudah di-push ke produksi)*
- [x] Matcher memakai rule dompet sebelum alias bawaan. *(Dart + TS
  `matchWallet(..., rules)`; `stripWalletMentions` juga membuang pattern
  rule supaya note/kategori tetap bersih)*
- [x] Test: koreksi `blue` → Rekening bank dipakai pada capture berikutnya.
  *(widget test koreksi dompet + capture test lokal + smoke produksi:
  `makan blue 20000` → Rekening bank, note `makan`; user B tidak terkena)*

**Catatan:** ini menambah schema/sync. Schema lokal naik ke versi 5; build
beta/rilis berikutnya wajib memakai build bersih dan migration `wallet_rules`
sudah diterapkan di produksi.

## Test & keamanan wajib

- [x] `shared/parser_cases.json` tetap lulus di Dart dan Deno.
- [x] Test prompt injection (PRD 13.4) tetap: nominal tidak berubah, ID di luar
  daftar ditolak, teks tidak dieksekusi sebagai instruksi.
- [x] Tidak ada teks/nominal/email di log atau `llm_requests`.
- [x] RLS tidak berubah; tidak ada endpoint baru bila cukup PostgREST.
- [x] CI tidak memanggil LLM asli; evaluasi LLM dijalankan manual/nightly
  dengan secret lokal.

## Urutan commit yang disarankan

1. `test(eval): add category and wallet evaluation dataset`
2. `fix(parser): match category on wallet-stripped text and expand aliases`
3. `feat(llm): add parse-v3 category and wallet guidance`
4. `perf(llm): reduce retries and measure prompt latency`
5. `docs: record category and wallet LLM evaluation` (bila ada perubahan)
6. Opsional: `feat(wallets): learn wallet rules from corrections`

## Definisi selesai

- [x] Semua fase yang dipilih tercentang dan test lulus. *(Fase 0–4 selesai)*
- [x] Evaluasi menunjukkan target akurasi dan call rate tercapai.
- [x] Tidak ada regresi pada F1/F3/F8/F4.
- [x] Hasil dicatat di `docs/test-reports/llm-category-wallet.md`.
