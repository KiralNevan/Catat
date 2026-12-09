# F17. Langganan premium

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) atau superpowers:executing-plans untuk mengeksekusi plan ini task-by-task. Langkah memakai checkbox (- [ ]).

**Fase:** V1.1
**Plan fase:** [2026-12-09-pencatat-keuangan-llm-v1.1.md](../../2026-12-09-pencatat-keuangan-llm-v1.1.md)
**TODO:** [docs/todos/v1.1.md](../../../../todos/v1.1.md)
**PRD:** [PRD-pencatat-keuangan-llm.md](../../../../../PRD-pencatat-keuangan-llm.md)

**Status:** ⬜ Belum mulai

---

> **Urutan kerja:** FE dulu (task yang menyentuh `app/`, pakai mock/fake), lalu BE (migrasi/Edge Function di `supabase/`), lalu Validasi + DoD. Jangan mulai BE sebelum FE bisa dipakai dengan data mock.
> **Gate:** jangan lanjut ke fitur berikutnya sebelum semua checkbox di TODO fitur dan checklist verifikasi selesai.

**Depends on:** F0, Task V11.0.

**Estimasi:** 4 dev-days (termasuk setup Play Console dan sandbox).

## Task F17.1: Integrasi RevenueCat dan paywall

**Files:**
- Create: `app/lib/features/premium/premium_service.dart`
- Create: `app/lib/features/premium/paywall_screen.dart`
- Create: `app/lib/features/premium/premium_controller.dart`
- Create: `app/test/features/premium/premium_test.dart`
- Modify: `app/lib/main.dart`

**Interfaces:**
- Produces:
```dart
abstract class PremiumService {
  Future<PremiumStatus> status();
  Future<List<Package>> offerings();
  Future<PremiumStatus> purchase(Package package);
  Future<PremiumStatus> restore();
  Stream<PremiumStatus> watch();
}
class PremiumStatus { final bool active; final DateTime? until; }
```

- [ ] **Step 1: Tulis test dengan fake service**

Test: status free menampilkan paywall; purchase sukses → status aktif; restore sukses → aktif; purchase gagal → pesan jelas; harga diambil dari offerings, bukan hardcoded.

- [ ] **Step 2: Implementasi**

```bash
cd app && flutter pub add purchases_flutter
```

Inisialisasi `Purchases.configure` dengan API key RevenueCat dari `--dart-define` (publik, bukan rahasia). Identifikasi user dengan `Purchases.logIn(user.id)` setelah auth. Entitlement ID: `premium`. Jangan memakai `profiles.plan` lokal sebagai sumber kebenaran; setelah purchase, panggil `restore`/refresh profil dari server.

- [ ] **Step 3: Paywall**

Dua paket: bulanan dan tahunan (jika tersedia). Tampilkan manfaat: kuota lebih besar, tanya data, scan struk, ekspor, insight. Tombol "Pulihkan pembelian". Tautan syarat & kebijakan privasi. Harga dari Google Play, bukan angka hardcoded.

- [ ] **Step 4: Verifikasi**

```bash
cd app && flutter test test/features/premium
```

- [ ] **Step 5: Commit**

```bash
git add app/lib/features/premium app/lib/main.dart app/test/features/premium
git commit -m "feat: add RevenueCat premium service and paywall"
```

## Task F17.2: Webhook dan status premium server

**Files:**
- Create: `supabase/functions/billing-webhook/index.ts`
- Create: `supabase/functions/billing-webhook/index_test.ts`
- Create: `supabase/functions/_shared/premium.ts`
- Modify: `supabase/config.jsonc`

**Interfaces:**
- Produces `POST /functions/v1/billing-webhook`; `isPremium(userId): Promise<boolean>`.

- [ ] **Step 1: Tulis test**

Test: signature salah → 401; event ID duplikat → 200 tanpa perubahan; `INITIAL_PURCHASE`/`RENEWAL` → `plan='premium'`, `premium_until` terisi; `CANCELLATION` → tetap premium sampai `premium_until`; `EXPIRATION` → `plan='free'`; user tidak dikenal → 200 diabaikan.

- [ ] **Step 2: Implementasi webhook**

```ts
const raw = await req.text();
const signature = req.headers.get("authorization") ?? "";
if (!verifyRevenueCatSignature(raw, signature, Deno.env.get("REVENUECAT_WEBHOOK_SECRET")!)) {
  return error(401, "invalid_signature");
}

const event = RevenueCatEventSchema.parse(JSON.parse(raw));
const { data: seen } = await admin.from("billing_events").select("id").eq("id", event.id).maybeSingle();
if (seen) return json({ ok: true });

const userId = event.app_user_id;
const until = event.expiration_at_ms ? new Date(event.expiration_at_ms) : null;
const plan = event.type === "EXPIRATION" ? "free" : "premium";

await admin.from("profiles").update({ plan, premium_until: until }).eq("id", userId);
await admin.from("billing_events").insert({ id: event.id, user_id: userId, type: event.type, payload: event });
return json({ ok: true });
```

Catatan: verifikasi signature RevenueCat memakai header `Authorization` berisi shared secret; cek dokumentasi terbaru saat implementasi. Jangan memakai `--no-verify-jwt` tanpa verifikasi sendiri.

- [ ] **Step 3: Helper premium**

```ts
export async function isPremium(userId: string): Promise<boolean> {
  const { data } = await admin.from("profiles")
    .select("plan,premium_until").eq("id", userId).single();
  if (data?.plan !== "premium") return false;
  return !data.premium_until || new Date(data.premium_until) > new Date();
}
```

- [ ] **Step 4: Verifikasi**

```bash
deno test --allow-env --allow-net supabase/functions/billing-webhook
```

Uji sandbox Google Play + RevenueCat: beli, batal, kedaluwarsa (gunakan sandbox time).

- [ ] **Step 5: Commit**

```bash
git add supabase/functions/billing-webhook supabase/functions/_shared/premium.ts supabase/config.jsonc
git commit -m "feat: add idempotent RevenueCat webhook and premium checks"
```

## Task F17.3: Gating fitur premium

**Files:**
- Modify: `supabase/functions/parse-transaction/index.ts`
- Create: `app/lib/features/premium/premium_gate.dart`
- Create: `app/test/features/premium/premium_gate_test.dart`

- [ ] **Step 1: Tentukan aturan**

| Fitur | Free | Premium |
|---|---|---|
| Kuota LLM/hari | 30 | 300 |
| Tanya data (F11) | - | ✓ |
| Scan struk (F13) | - | ✓ |
| Insight mingguan (F12) | - | ✓ (1/minggu, cache) |
| Ekspor (F14) | - | ✓ |
| Widget total | ✓ | ✓ |

- [ ] **Step 2: Implementasi**

`limitFor` di edge function membaca `isPremium`; jangan percaya klien. UI menyembunyikan/menonaktifkan fitur premium dan menampilkan paywall. Untuk ekspor lokal, gating hanya UI (tidak ada rahasia server); terima risiko ini karena data milik pengguna sendiri.

- [ ] **Step 3: Tulis test**

Test: free kena limit 30; premium 300; free tidak bisa memanggil `ask-data` (403 `premium_required`); setelah webhook renew, akses terbuka.

- [ ] **Step 4: Commit**

```bash
git add supabase/functions app/lib/features/premium app/test/features/premium
git commit -m "feat: gate premium features server-side"
```

## DoD F17

- [ ] Pembelian sandbox berhasil dan status aktif di server.
- [ ] Restore purchases berfungsi.
- [ ] Webhook idempoten dan signature diverifikasi.
- [ ] Klien tidak bisa menaikkan `plan` sendiri.
- [ ] Harga diambil dari Play Console.
- [ ] Kebijakan pembayaran digital Play dipatuhi.

---


