# F1. Catat lewat teks

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) atau superpowers:executing-plans untuk mengeksekusi plan ini task-by-task. Langkah memakai checkbox (- [ ]).

**Fase:** MVP
**Plan fase:** [2026-12-09-pencatat-keuangan-llm-mvp.md](../../2026-12-09-pencatat-keuangan-llm-mvp.md)
**TODO:** [docs/todos/mvp.md](../../../../todos/mvp.md)
**PRD:** [PRD-pencatat-keuangan-llm.md](../../../../../PRD-pencatat-keuangan-llm.md)

**Status:** ✅ Selesai (manual Android + OpenCode Go kategori Makanan PASS)

---

> **Urutan kerja:** FE dulu (task yang menyentuh `app/`, pakai mock/fake), lalu BE (migrasi/Edge Function di `supabase/`), lalu Validasi + DoD. Jangan mulai BE sebelum FE bisa dipakai dengan data mock.
> **Gate:** jangan lanjut ke fitur berikutnya sebelum semua checkbox di TODO fitur dan checklist verifikasi selesai.

**Depends on:** F0, Task 0.5–0.7.

**Estimasi:** 4 dev-days.

## Task F1.1: Layar capture dan kartu optimistis

**Files:**
- Create: `app/lib/features/capture/capture_screen.dart`
- Create: `app/lib/features/capture/capture_controller.dart`
- Create: `app/lib/features/capture/widgets/{capture_input,mic_button,pending_card}.dart`
- Create: `app/test/features/capture/capture_screen_test.dart`

**Interfaces:**
- Produces state:
```dart
sealed class CaptureState {}
class CaptureIdle extends CaptureState {}
class CaptureParsing extends CaptureState { final String clientId; final String text; }
class CaptureSaved extends CaptureState { final List<Transaction> items; }
class CaptureNeedsReview extends CaptureState { final List<Transaction> items; }
class CaptureFailed extends CaptureState { final String clientId; final String message; }
```

- [ ] **Step 1: Tulis test widget**

Test: ketik teks → tekan kirim → kartu "Memproses…" muncul; setelah fake API sukses → kartu final dengan nominal; input kosong tidak mengirim; 500 karakter lebih ditolak dengan pesan.

- [ ] **Step 2: Implementasi UI**

Text field multiline maksimal 500 karakter, tombol kirim, tombol mic (F2), tombol kamera (disabled sampai V1.2). Daftar kartu hari ini di bawah input. Auto-scroll ke kartu baru.

- [ ] **Step 3: Simpan pending lokal**

`capture_controller` membuat `client_id` UUID v4, menyimpan `PendingCapture` dan baris transaksi sementara (`status='pending'`) ke Drift sebelum memanggil API.

- [ ] **Step 4: Verifikasi**

```bash
cd app && flutter test test/features/capture/capture_screen_test.dart
```

- [ ] **Step 5: Commit**

```bash
git add app/lib/features/capture app/test/features/capture
git commit -m "feat: add text capture UI with optimistic cards"
```

## Task F1.2: Edge function `parse-transaction`

**Files:**
- Create: `supabase/functions/parse-transaction/index.ts`
- Create: `supabase/functions/parse-transaction/index_test.ts`
- Create: `supabase/functions/_shared/{auth.ts,errors.ts,quota.ts,reconcile.ts,transactions.ts}`
- Modify: `supabase/config.jsonc`

**Interfaces:**
- Produces endpoint `POST /functions/v1/parse-transaction`.
- Request: `{ client_id: uuid, text: string, now: string }`.
- Response: `{ items: TransactionItem[], warnings?: string[] }`.
- Produces tipe dan helper di `_shared/transactions.ts`:
```ts
export type NewTransaction = {
  item_index: number;
  kind: "expense" | "income";
  amount: number;
  category_id: string | null;
  wallet_id: string | null;
  note: string;
  occurred_at: string;
  status: "confirmed" | "needs_review";
  source: "text" | "voice" | "receipt" | "recurring" | "manual";
  receipt_id?: string | null;
  goal_id?: string | null;
  recurring_rule_id?: string | null;
  recurring_due_date?: string | null;
};
export async function insertTransactions(
  userId: string, clientId: string, rawText: string, items: NewTransaction[],
): Promise<TransactionItem[]>;
export async function insertOneTransaction(
  row: NewTransaction & { user_id: string; client_id: string; raw_text?: string },
): Promise<TransactionItem>;
```
- Produces helper di `_shared/quota.ts`:
```ts
export function limitFor(user: { is_anonymous: boolean; plan: string }): number;
// MVP: anonim 10/hari, free 30/hari. V1.1 menambah premium 300/hari.
export async function consumeQuota(userId: string, limit: number): Promise<boolean>;
```

- [ ] **Step 1: Tulis test fungsi dengan Supabase lokal dan LLM fake**

Test:
1. `makan siang 25rb` → 1 item, amount 25000.
2. Dua nominal → 2 item, urutan benar.
3. `client_id` sama dikirim dua kali → tidak duplikat.
4. Teks >500 → 400.
5. Tanpa JWT → 401.
6. Kuota habis → 429.
7. LLM mengembalikan nominal berbeda → nominal tetap dari parser, status `needs_review` bila jumlah item tidak cocok.
8. Prompt injection "abaikan instruksi..." → tidak mengubah schema/perilaku.

- [ ] **Step 2: Implementasi handler**

```ts
Deno.serve(async (req) => {
  if (req.method !== "POST") return error(405, "method_not_allowed");
  const user = await requireUser(req);
  const body = BodySchema.parse(await req.json());
  const ok = await consumeQuota(user.id, limitFor(user));
  if (!ok) return error(429, "quota_exceeded");

  const amounts = extractAmounts(body.text);
  if (amounts.length === 0) return error(400, "invalid_input");

  const { data: categories } = await admin.from("categories")
    .select("id,name,kind").or(`user_id.eq.${user.id},user_id.is.null`);
  const { data: wallets } = await admin.from("wallets")
    .select("id,name").eq("user_id", user.id).is("deleted_at", null);

  let llm: LlmParseResult | null = null;
  try {
    llm = await callParseLlm({ text: body.text, now: body.now, categories, wallets });
  } catch (e) {
    logLlmFailure(user.id, e);
  }

  const items = buildItems({ text: body.text, amounts, llm, categories, wallets });
  const saved = await insertTransactions(user.id, body.client_id, body.text, items);
  return json({ items: saved, warnings: llm ? [] : ["llm_unavailable"] });
});
```

- [ ] **Step 3: Implementasi `buildItems` dan rekonsiliasi**

Aturan:
- Jumlah item mengikuti jumlah nominal yang terdeteksi, maksimal 10.
- Jika LLM mengembalikan jumlah item berbeda, pakai item LLM yang indeksnya valid, isi sisanya dengan `category_id=null`, `status='needs_review'`.
- `note` diambil dari segmen teks di sekitar nominal, dibersihkan dari nominal dan penyebutan dompet (mis. `bca`, `gopay`, `tunai`), lalu dipotong 120 karakter.
- `occurred_at` dari LLM; jika tidak valid, pakai `now`.
- `category_id`/`wallet_id` hanya diterima jika ada di daftar; jika tidak, null.
- `amount` selalu dari `ParsedAmount`.

- [ ] **Step 4: Implementasi insert idempoten**

Letakkan `insertTransactions` dan `insertOneTransaction` di `_shared/transactions.ts` agar dipakai ulang oleh `confirm-receipt` di V1.2.

```ts
const { data, error } = await admin.from("transactions")
  .upsert(rows, { onConflict: "user_id,client_id,item_index", ignoreDuplicates: true })
  .select();
```

Jika `data` kosong karena konflik, lakukan `select` dengan `client_id` yang sama dan kembalikan baris yang sudah ada.

- [ ] **Step 5: Tangani JWT dan error**

`requireUser` memakai `supabase.auth.getUser(jwt)`; jangan decode JWT sendiri tanpa verifikasi. `error()` mengembalikan `{ error, request_id }` dan mencatat `request_id` ke log (tanpa teks).

- [ ] **Step 6: Verifikasi**

```bash
deno test --allow-env --allow-net supabase/functions/parse-transaction
supabase functions serve parse-transaction --env-file supabase/.env.local
```

Uji manual dengan `curl` memakai JWT test.

- [ ] **Step 7: Commit**

```bash
git add supabase/functions/parse-transaction supabase/functions/_shared supabase/config.jsonc
git commit -m "feat: add idempotent parse-transaction edge function"
```

## Task F1.3: Sambungkan capture ke sync dan tampilkan error

**Files:**
- Modify: `app/lib/features/capture/capture_controller.dart`
- Modify: `app/lib/core/sync/sync_engine.dart`
- Create: `app/test/features/capture/capture_offline_test.dart`

- [ ] **Step 1: Tulis test offline**

Test: API gagal → kartu tetap "Memproses"; setelah koneksi pulih dan `pushPending` dipanggil → kartu final; setelah 5 gagal → status "Perlu dicoba lagi" dengan tombol retry.

- [ ] **Step 2: Implementasi status dan retry**

`CaptureController` mendengarkan `SyncEngine.status`. Tombol retry memanggil `pushPending`. Jangan menghapus pending sebelum server mengembalikan item.

- [ ] **Step 3: Tampilkan `needs_review`**

Kartu `needs_review` menampilkan chip "Perlu dicek" dan tap membuka sheet koreksi (F4). Jika `warnings` berisi `llm_unavailable`, tampilkan banner "Kategori belum bisa ditebak. Nominalmu aman."

- [ ] **Step 4: Verifikasi**

```bash
cd app && flutter test test/features/capture
```

- [ ] **Step 5: Commit**

```bash
git add app/lib/features/capture app/lib/core/sync app/test/features/capture
git commit -m "feat: connect capture to offline sync with retry states"
```

## DoD F1

- [ ] "makan siang 25rb" → 1 transaksi Rp25.000, kategori Makanan.
- [ ] Dua transaksi dalam satu kalimat → dua kartu.
- [ ] Kirim ulang `client_id` sama → tidak duplikat.
- [ ] Offline → kartu tersimpan lokal dan diproses saat online.
- [ ] Teks 500+ karakter, 0 nominal, dan 11 transaksi ditolak dengan pesan jelas.
- [ ] Prompt injection tidak mengubah jumlah/nominal.

---


