# F12. Insight mingguan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) atau superpowers:executing-plans untuk mengeksekusi plan ini task-by-task. Langkah memakai checkbox (- [ ]).

**Fase:** V1.2
**Plan fase:** [2026-12-09-pencatat-keuangan-llm-v1.2.md](../../2026-12-09-pencatat-keuangan-llm-v1.2.md)
**TODO:** [docs/todos/v1.2.md](../../../../todos/v1.2.md)
**PRD:** [PRD-pencatat-keuangan-llm.md](../../../../../PRD-pencatat-keuangan-llm.md)

**Status:** ⬜ Belum mulai

---

> **Urutan kerja:** FE dulu (task yang menyentuh `app/`, pakai mock/fake), lalu BE (migrasi/Edge Function di `supabase/`), lalu Validasi + DoD. Jangan mulai BE sebelum FE bisa dipakai dengan data mock.
> **Gate:** jangan lanjut ke fitur berikutnya sebelum semua checkbox di TODO fitur dan checklist verifikasi selesai.

**Depends on:** F5, Task V12.0, F17.

**Estimasi:** 2.5 dev-days.

## Task F12.1: Edge function `weekly-insight`

**Files:**
- Create: `supabase/functions/weekly-insight/index.ts`
- Create: `supabase/functions/weekly-insight/index_test.ts`
- Create: `shared/llm_fixtures/insight_ok.json`
- Modify: `supabase/config.jsonc`

**Interfaces:**
- Request: `{ week_start?: "YYYY-MM-DD" }` (default Senin minggu ini).
- Response: `{ insight: { week_start, points: string[], numbers: {...} } | null }`.

- [ ] **Step 1: Tulis test**

Test: tidak ada transaksi → `insight: null`; ada data → 2–3 poin; semua angka di poin ada di input agregat; minggu yang sama tidak memanggil LLM dua kali (cache); free user → 403 `premium_required`; premium mendapat 1 insight per minggu.

- [ ] **Step 2: Implementasi**

```ts
if (!(await isPremium(user.id))) return error(403, "premium_required");

const weekStart = normalizeMonday(body.week_start ?? todayWib());
const cached = await admin.from("insights").select("*")
  .eq("user_id", user.id).eq("week_start", weekStart).maybeSingle();
if (cached.data) return json({ insight: cached.data.payload });

const { data: inputs } = await userClient.rpc("weekly_insight_inputs", { p_week_start: weekStart });
if (!inputs || inputs.current_total === 0) return json({ insight: null });

const llm = InsightLlmSchema.parse(await callInsightLlm(inputs));
const points = sanitizePoints(llm.points, inputs);
const payload = { week_start: weekStart, points, numbers: inputs };
await admin.from("insights").upsert(
  { user_id: user.id, week_start: weekStart, payload },
  { onConflict: "user_id,week_start" },
);
return json({ insight: payload });
```

- [ ] **Step 3: Prompt insight**

```text
Kamu merangkum pengeluaran mingguan pengguna dalam 2–3 kalimat pendek, bahasa Indonesia santai.
- Gunakan HANYA angka yang ada di input JSON.
- Jangan menambah, mengurangi, atau mengarang angka.
- Sebut kategori dengan perubahan terbesar.
- Jangan menghakimi atau memberi nasihat investasi.
- Keluarkan JSON: { "points": ["...", "..."] }.
```

- [ ] **Step 4: Sanitasi angka**

Ekstrak semua angka dari `points`; setiap angka harus ada di `inputs` (atau turunannya yang sudah dihitung server). Jika tidak, tolak output dan pakai template server:
"Pengeluaranmu minggu ini RpX. Kategori terbesar: Y. Naik/turun Z% dari minggu lalu."

- [ ] **Step 5: Verifikasi**

```bash
deno test --allow-env --allow-net supabase/functions/weekly-insight
```

- [ ] **Step 6: Commit**

```bash
git add supabase/functions/weekly-insight supabase/config.jsonc shared/llm_fixtures
git commit -m "feat: add weekly insight edge function with numeric validation"
```

## Task F12.2: Kartu insight di Ringkasan

**Files:**
- Create: `app/lib/features/insights/insight_card.dart`
- Create: `app/lib/features/insights/insight_controller.dart`
- Modify: `app/lib/features/summary/summary_screen.dart`
- Create: `app/test/features/insights/insight_test.dart`

- [ ] **Step 1: Tulis test**

Test: insight muncul di Ringkasan; loading state; error tidak menghapus ringkasan; free user melihat CTA premium (bukan insight); premium melihat kartu; pull-to-refresh memuat ulang.

- [ ] **Step 2: Implementasi**

Kartu dengan 2–3 poin, ikon kecil, dan tautan "Lihat detail" ke Ringkasan. Muat saat tab Ringkasan dibuka dan online; cache lokal per `week_start`. Jangan memblokir render ringkasan.

- [ ] **Step 3: Verifikasi**

```bash
cd app && flutter test test/features/insights
```

- [ ] **Step 4: Commit**

```bash
git add app/lib/features/insights app/lib/features/summary app/test/features/insights
git commit -m "feat: show weekly insight card in summary"
```

## DoD F12

- [ ] Semua angka bisa ditelusuri ke data.
- [ ] Tidak ada angka karangan LLM.
- [ ] Cache mingguan bekerja.
- [ ] Free vs premium jelas.
- [ ] Tidak ada nasihat investasi.

---


