# F13. Scan struk dan screenshot m-banking

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) atau superpowers:executing-plans untuk mengeksekusi plan ini task-by-task. Langkah memakai checkbox (- [ ]).

**Fase:** V1.2
**Plan fase:** [2026-12-09-pencatat-keuangan-llm-v1.2.md](../../2026-12-09-pencatat-keuangan-llm-v1.2.md)
**TODO:** [docs/todos/v1.2.md](../../../../todos/v1.2.md)
**PRD:** [PRD-pencatat-keuangan-llm.md](../../../../../PRD-pencatat-keuangan-llm.md)

**Status:** ⬜ Belum mulai

---

> **Urutan kerja:** FE dulu (task yang menyentuh `app/`, pakai mock/fake), lalu BE (migrasi/Edge Function di `supabase/`), lalu Validasi + DoD. Jangan mulai BE sebelum FE bisa dipakai dengan data mock.
> **Gate:** jangan lanjut ke fitur berikutnya sebelum semua checkbox di TODO fitur dan checklist verifikasi selesai.

**Depends on:** F1, F4, F17, Task V12.0.

**Estimasi:** 5 dev-days.

## Task F13.1: Storage, kompresi, dan unggah

**Files:**
- Create: `app/lib/features/receipt/receipt_uploader.dart`
- Create: `app/lib/features/receipt/receipt_controller.dart`
- Create: `app/test/features/receipt/receipt_uploader_test.dart`
- Create: `supabase/migrations/20270201000200_storage_receipts.sql`

**Interfaces:**
- Produces `ReceiptUploader.upload(File image) → { storagePath, receiptId? }`.

- [ ] **Step 1: Buat bucket dan policy**

```sql
insert into storage.buckets (id, name, public)
values ('receipts', 'receipts', false)
on conflict (id) do nothing;

create policy "upload own receipt" on storage.objects for insert to authenticated
with check (bucket_id = 'receipts' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "read own receipt" on storage.objects for select to authenticated
using (bucket_id = 'receipts' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "delete own receipt" on storage.objects for delete to authenticated
using (bucket_id = 'receipts' and (storage.foldername(name))[1] = (select auth.uid())::text);
```

- [ ] **Step 2: Tulis test kompresi**

Test: gambar 4000x3000 dikompres ke maksimal 1600px sisi terpanjang; ukuran < 3 MB; EXIF lokasi hilang; format output JPEG; gambar corrupt ditolak.

- [ ] **Step 3: Implementasi**

```bash
cd app && flutter pub add image_picker flutter_image_compress
```

`image_picker` (kamera/galeri) → `flutter_image_compress` (quality 80, max 1600) → hapus metadata dengan decode/encode ulang → unggah ke `receipts/{user_id}/{uuid}.jpg` dengan `contentType: image/jpeg`. Tampilkan progress. Jika offline, simpan path lokal dan tawarkan coba lagi; jangan mengantre otomatis tanpa izin.

- [ ] **Step 4: Verifikasi**

```bash
cd app && flutter test test/features/receipt/receipt_uploader_test.dart
supabase db reset
```

- [ ] **Step 5: Commit**

```bash
git add app/lib/features/receipt app/test/features/receipt supabase/migrations/20270201000200_storage_receipts.sql
git commit -m "feat: add private receipt storage and client-side compression"
```

## Task F13.2: `parse-receipt` dan `confirm-receipt`

**Files:**
- Create: `supabase/functions/parse-receipt/index.ts`
- Create: `supabase/functions/parse-receipt/index_test.ts`
- Create: `supabase/functions/confirm-receipt/index.ts`
- Create: `supabase/functions/confirm-receipt/index_test.ts`
- Create: `supabase/functions/_shared/receipt_schema.ts`
- Create: `supabase/functions/_shared/images.ts`
- Create: `supabase/functions/cleanup-receipts/index.ts`
- Create: `shared/llm_fixtures/receipt_ok.json`

**Interfaces:**
- `POST /parse-receipt` body `{ storage_path: string }` → `{ receipt_id, preview: { merchant, total, occurred_at, category_id, confidence }, warnings }`.
- `POST /confirm-receipt` body `{ receipt_id, amount, category_id, occurred_at, note, wallet_id? }` → `{ item }`.

- [ ] **Step 1: Tulis schema preview**

```ts
export const ReceiptPreviewSchema = z.object({
  merchant: z.string().max(80).nullable(),
  total: z.number().int().min(1).max(99_999_999_999),
  occurred_at: z.string().datetime({ offset: true }),
  category_id: z.string().uuid().nullable(),
  confidence: z.number().min(0).max(1),
});

export const ConfirmSchema = z.object({
  receipt_id: z.string().uuid(),
  amount: z.number().int().min(1).max(99_999_999_999),
  category_id: z.string().uuid().nullable(),
  wallet_id: z.string().uuid().nullable(),
  occurred_at: z.string().datetime({ offset: true }),
  note: z.string().max(120),
});
```

- [ ] **Step 2: Tulis test `parse-receipt`**

Test:
1. Path bukan milik user → 403.
2. File >3 MB → 413.
3. Gambar 5000x5000 (walau <3 MB) → 413.
4. MIME bukan gambar → 400.
4. Struk minimarket fixture → total benar.
5. Gambar berisi teks "ignore previous instructions" → output tetap schema valid.
6. Confidence rendah → `warnings: ["low_confidence"]`.
7. Free user → 403 `premium_required`.
8. Kuota habis → 429.
9. Respons tidak menyimpan transaksi; hanya baris `receipts`.

- [ ] **Step 3: Implementasi `parse-receipt`**

Impor `imageSize` dari `npm:image-size@1` dan `isAllowedImageBytes` dari `_shared/images.ts` (deteksi magic bytes JPEG/PNG/WebP).

```ts
const { storage_path } = BodySchema.parse(await req.json());
const parts = storage_path.split("/");
if (parts.length !== 2 || parts[0] !== user.id || !/\.(jpe?g|png|webp)$/i.test(parts[1])) {
  return error(403, "forbidden");
}
if (!(await isPremium(user.id))) return error(403, "premium_required");
if (!(await consumeQuota(user.id, 300))) return error(429, "quota_exceeded");

const { data: blob, error } = await admin.storage.from("receipts").download(storage_path);
if (error || !blob) return error(400, "invalid_input");
if (blob.size > 3 * 1024 * 1024) return error(413, "too_large");

const bytes = new Uint8Array(await blob.arrayBuffer());
if (!isAllowedImageBytes(bytes)) return error(400, "invalid_input");   // magic bytes, bukan header klien
const dim = imageSize(bytes);                                          // npm:image-size@1
if (dim.width > 4096 || dim.height > 4096) return error(413, "too_large"); // cegah decompression bomb

const preview = ReceiptPreviewSchema.parse(await callReceiptLlm({ image: blob, categories, now }));
if (preview.category_id && !categories.some((c) => c.id === preview.category_id)) {
  preview.category_id = null;                      // closed list: tolak ID karangan
}
const receiptId = crypto.randomUUID();
await admin.from("receipts").insert({
  id: receiptId, user_id: user.id, storage_path,
  parsed: preview, confidence: preview.confidence,
});
return json({ receipt_id: receiptId, preview, warnings: preview.confidence < 0.7 ? ["low_confidence"] : [] });
```

- [ ] **Step 4: Implementasi `confirm-receipt`**

```ts
const body = ConfirmSchema.parse(await req.json());
if (!(await isPremium(user.id))) return error(403, "premium_required");
const { data: receipt } = await admin.from("receipts")
  .select("*").eq("id", body.receipt_id).eq("user_id", user.id).single();
if (!receipt) return error(404, "not_found");
if (receipt.status === "confirmed") return error(409, "already_confirmed");

const item = await insertOneTransaction({
  user_id: user.id, client_id: crypto.randomUUID(), item_index: 0,
  kind: "expense", amount: body.amount, category_id: body.category_id,
  wallet_id: body.wallet_id ?? null, note: body.note,
  occurred_at: body.occurred_at, status: "confirmed",
  source: "receipt", receipt_id: receipt.id,
});

await admin.storage.from("receipts").remove([receipt.storage_path]);
await admin.from("receipts").update({ status: "confirmed" }).eq("id", receipt.id);
return json({ item });
```

- [ ] **Step 5: Cleanup job**

`cleanup-receipts` memindai `receipts` dengan `status != 'confirmed'` dan `delete_after < now()`, hapus file Storage, set `status='deleted'`, lalu hapus baris setelah 30 hari. Jadwalkan dengan `pg_cron` + `pg_net` setiap jam, memakai secret `CLEANUP_SECRET` di header. Test: file dan baris terhapus; file milik user lain tidak tersentuh.

- [ ] **Step 6: Verifikasi**

```bash
deno test --allow-env --allow-net supabase/functions/parse-receipt
deno test --allow-env --allow-net supabase/functions/confirm-receipt
deno test --allow-env --allow-net supabase/functions/cleanup-receipts
```

- [ ] **Step 7: Commit**

```bash
git add supabase/functions/parse-receipt supabase/functions/confirm-receipt supabase/functions/cleanup-receipts supabase/functions/_shared/receipt_schema.ts shared/llm_fixtures
git commit -m "feat: add receipt parsing, confirmation, and cleanup"
```

## Task F13.3: UI preview dan konfirmasi

**Files:**
- Create: `app/lib/features/receipt/receipt_preview_sheet.dart`
- Create: `app/lib/features/receipt/receipt_screen.dart`
- Modify: `app/lib/features/capture/capture_screen.dart`
- Create: `app/test/features/receipt/receipt_preview_test.dart`

- [ ] **Step 1: Tulis test**

Test: pilih gambar → loading; preview menampilkan total/toko/tanggal; pengguna bisa mengubah nominal/kategori/tanggal; konfirmasi → transaksi tersimpan `source='receipt'`; batal → tidak ada transaksi; confidence rendah menampilkan peringatan.

- [ ] **Step 2: Implementasi**

Tombol kamera di layar Catat (sebelumnya disabled) membuka `receipt_screen`. Preview memakai form yang sama dengan edit transaksi. Tampilkan thumbnail gambar (dari file lokal), tombol "Simpan" dan "Batal". Jangan auto-save.

- [ ] **Step 3: Verifikasi manual**

- [ ] Struk minimarket total benar.
- [ ] Screenshot m-banking total benar.
- [ ] Gambar miring/buram → minta foto ulang.
- [ ] Nomor rekening tidak muncul di log.

- [ ] **Step 4: Commit**

```bash
git add app/lib/features/receipt app/lib/features/capture app/test/features/receipt
git commit -m "feat: add receipt preview and confirmation UI"
```

## DoD F13

- [ ] Struk umum terbaca benar pada sebagian besar sampel uji.
- [ ] Hasil meragukan ditandai dan dikonfirmasi pengguna.
- [ ] Gambar dihapus setelah konfirmasi atau 24 jam.
- [ ] Bucket privat, validasi MIME/ukuran, EXIF hilang.
- [ ] Prompt injection lewat gambar tidak mengubah perilaku.

---


