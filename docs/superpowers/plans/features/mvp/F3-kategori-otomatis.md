# F3. Kategori otomatis dan belajar dari koreksi

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) atau superpowers:executing-plans untuk mengeksekusi plan ini task-by-task. Langkah memakai checkbox (- [ ]).

**Fase:** MVP
**Plan fase:** [2026-12-09-pencatat-keuangan-llm-mvp.md](../../2026-12-09-pencatat-keuangan-llm-mvp.md)
**TODO:** [docs/todos/mvp.md](../../../../todos/mvp.md)
**PRD:** [PRD-pencatat-keuangan-llm.md](../../../../../PRD-pencatat-keuangan-llm.md)

**Status:** 🟪 Validasi (FE/BE + test otomatis + smoke server PASS; build/HP pending)

---

> **Urutan kerja:** FE dulu (task yang menyentuh `app/`, pakai mock/fake), lalu BE (migrasi/Edge Function di `supabase/`), lalu Validasi + DoD. Jangan mulai BE sebelum FE bisa dipakai dengan data mock.
> **Gate:** jangan lanjut ke fitur berikutnya sebelum semua checkbox di TODO fitur dan checklist verifikasi selesai.

**Depends on:** F1, F4 (sheet koreksi).`n`n> Catatan implementasi: kandidat chip dihasilkan server dari daftar kategori tertutup + kata kunci pada note, bukan dari output LLM. `confidence` tetap dari LLM. Keputusan ini menjaga schema LLM tetap stabil dan mencegah ID karangan model.

**Estimasi:** 2.5 dev-days.

## Task F3.1: Category matcher dan merchant rules

**Files:**
- Create: `app/lib/core/parser/category_matcher.dart`
- Create: `app/test/core/parser/category_matcher_test.dart`
- Create: `supabase/functions/_shared/category_matcher.ts`
- Create: `supabase/functions/_shared/category_matcher_test.ts`

**Interfaces:**
- Produces:
```dart
String? matchCategory(String text, List<MerchantRule> rules, List<Category> categories);
```
```ts
export function matchCategory(text: string, rules: MerchantRule[], categories: Category[]): string | null;
```

- [x] **Step 1: Tulis test**

Kasus: "indomaret" cocok Belanja harian; "Indomaret" case-insensitive; "makan di indomaret" tetap cocok; pattern 1 karakter ditolak; pattern 41 karakter ditolak; pattern dengan karakter aneh ditolak; "apel" tidak cocok dengan "apelmalang" jika aturan mensyaratkan token utuh.

- [x] **Step 2: Implementasi normalisasi**

```dart
String normalize(String input) => input
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();
```

Aturan pencocokan: token sequence terpanjang menang; jika pattern hanya satu token, cocokkan token utuh, bukan substring. Batas 40 karakter; hanya huruf, angka, spasi, tanda hubung. Jangan menyusun SQL dari pattern.

- [x] **Step 3: Implementasi di server**

Server memakai daftar `merchant_rules` user + kamus bawaan. Jika semua nominal punya aturan pasti, lewati LLM. Jika tidak, kirim daftar kategori ke LLM.

- [x] **Step 4: Verifikasi**

```bash
cd app && flutter test test/core/parser/category_matcher_test.dart
deno test --allow-read supabase/functions/_shared/category_matcher_test.ts
```

- [x] **Step 5: Commit**

```bash
git add app/lib/core/parser app/test/core/parser supabase/functions/_shared/category_matcher.ts supabase/functions/_shared/category_matcher_test.ts
git commit -m "feat: add merchant-rule category matcher"
```

## Task F3.2: Koreksi kategori dan opsi "selalu"

**Files:**
- Create: `app/lib/features/transactions/category_picker_sheet.dart`
- Create: `app/lib/features/transactions/category_controller.dart`
- Create: `app/test/features/transactions/category_picker_test.dart`

- [x] **Step 1: Tulis test**

Test: ubah kategori → transaksi terupdate lokal; muncul pertanyaan "Selalu untuk 'Indomaret'?"; pilih ya → `merchant_rules` tersimpan; pilih tidak → tidak tersimpan; aturan baru dipakai pada capture berikutnya.

- [x] **Step 2: Implementasi sheet**

Daftar kategori expense/income sesuai jenis transaksi. Setelah simpan, tampilkan bottom sheet konfirmasi aturan jika teks mengandung merchant yang bisa diekstrak (kata pertama non-angka, 2–40 karakter). Jangan tawarkan untuk teks yang hanya berisi nominal.

- [x] **Step 3: Sinkronisasi aturan**

Insert ke `merchant_rules` lewat Supabase; jika offline, simpan di tabel lokal `pending_rules` dan kirim saat online. Primary key `(user_id, pattern)` membuat idempoten.

- [x] **Step 4: Verifikasi**

```bash
cd app && flutter test test/features/transactions/category_picker_test.dart
```

- [x] **Step 5: Commit**

```bash
git add app/lib/features/transactions app/test/features/transactions
git commit -m "feat: add category correction and always-rule flow"
```

## Task F3.3: Chip kategori saat LLM ragu

**Files:**
- Modify: `app/lib/features/transactions/widgets/transaction_card.dart`
- Modify: `app/lib/features/transactions/transaction_detail_sheet.dart`
- Create: `app/test/features/transactions/confidence_chip_test.dart`

- [x] **Step 1: Tulis test**

Test: item `needs_review` dengan 2 kandidat menampilkan chip; tap chip mengubah kategori dan menghapus status; item `confirmed` tidak menampilkan chip.

- [x] **Step 2: Implementasi**

Server mengirim `category_candidates: [{id,name}]` (maksimal 3) untuk item confidence < 0.7. Simpan di payload transaksi lokal. Chip hanya tampil di kartu `needs_review`.

- [x] **Step 3: Verifikasi**

```bash
cd app && flutter test test/features/transactions
```

- [x] **Step 4: Commit**

```bash
git add app/lib/features/transactions app/test/features/transactions
git commit -m "feat: add category suggestion chips for low-confidence items"
```

## DoD F3

- [x] Setelah satu koreksi "selalu", transaksi berikutnya langsung benar tanpa LLM.
- [x] Pattern tidak valid ditolak dengan pesan jelas.
- [x] Kategori default lengkap dan bisa diedit.
- [x] Koreksi tidak pernah mengubah nominal.

---


