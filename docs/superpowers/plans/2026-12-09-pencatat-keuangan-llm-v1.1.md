# V1.1 Phase Plan — Migrasi + Index Fitur + Rilis

> **For agentic workers:** REQUIRED SUB-SKILL: Use `superpowers:subagent-driven-development` (recommended) atau `superpowers:executing-plans`. Langkah memakai checkbox (`- [ ]`).

**Goal:** Menambah anggaran, transaksi berulang, langganan premium, dan gamifikasi ringan; lalu merilis ke produksi.

**Architecture:** Fitur anggaran/berulang/streak dihitung lokal di SQLite dan disinkronkan ke Supabase. Status premium dikendalikan server lewat RevenueCat webhook; klien hanya membaca `profiles.plan` dan `profiles.premium_until`.

**Tech Stack:** Flutter, Drift, Supabase, RevenueCat (`purchases_flutter`), Google Play Billing, `share_plus`.

**Spec:** [`../../../PRD-pencatat-keuangan-llm.md`](../../../PRD-pencatat-keuangan-llm.md)

**Master plan:** [`2026-12-09-pencatat-keuangan-llm-master.md`](2026-12-09-pencatat-keuangan-llm-master.md)

**Prasyarat:** MVP rilis closed testing dan tidak ada blocker.

**Scope:** Migrasi V1.1 + index plan per fitur + rilis. Detail F9, F10, F17, F19 ada di [`features/v1.1/`](features/v1.1/) (satu file per fitur).

**Global constraints (ringkas):** rupiah integer; DB UTC, tampilan Asia/Jakarta; offline-first; status premium hanya dari server; RLS di semua tabel baru; webhook wajib verifikasi signature dan idempoten; tidak ada data pembayaran di log.

**Estimasi:** 10–12 dev-days (4–5 minggu solo paruh waktu).

---

## Task V11.0: Migrasi database V1.1

**Files:**
- Create: `supabase/migrations/20270101000100_v11_budgets_recurring_billing.sql`
- Create: `supabase/tests/010_budgets_test.sql`
- Create: `supabase/tests/011_recurring_test.sql`
- Create: `supabase/tests/012_billing_test.sql`

**Interfaces:**
- Produces tabel `budgets`, `recurring_rules`, `billing_events`; kolom `transactions.recurring_rule_id`, `transactions.recurring_due_date`, `profiles.premium_until`.

- [ ] **Step 1: Tulis migrasi**

```sql
create table budgets (
  user_id uuid not null references profiles(id) on delete cascade,
  category_id uuid not null references categories(id) on delete cascade,
  month date not null,
  limit_amount bigint not null check (limit_amount > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, category_id, month)
);

create table recurring_rules (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references profiles(id) on delete cascade,
  category_id uuid references categories(id) on delete set null,
  wallet_id uuid references wallets(id) on delete set null,
  kind text not null check (kind in ('expense','income')),
  amount bigint not null check (amount > 0),
  note text check (char_length(note) <= 120),
  freq text not null check (freq in ('weekly','monthly')),
  start_date date not null,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table transactions
  add column recurring_rule_id uuid references recurring_rules(id) on delete set null,
  add column recurring_due_date date;

create unique index transactions_recurring_unique
  on transactions (recurring_rule_id, recurring_due_date)
  where recurring_rule_id is not null;
-- Sengaja tidak memfilter deleted_at: transaksi berulang yang dihapus pengguna
-- tetap menempati slot due date agar generator tidak membuatnya lagi.

alter table profiles add column premium_until timestamptz;

create table billing_events (
  id text primary key,                    -- event id dari RevenueCat
  user_id uuid references profiles(id) on delete set null,
  type text not null,
  payload jsonb not null,
  processed_at timestamptz not null default now()
);

create trigger trg_budget_updated before update on budgets
for each row execute function set_updated_at();
create trigger trg_recurring_updated before update on recurring_rules
for each row execute function set_updated_at();
```

- [ ] **Step 2: RLS**

```sql
alter table budgets enable row level security;
alter table recurring_rules enable row level security;
alter table billing_events enable row level security;

create policy "own budget" on budgets for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy "own recurring" on recurring_rules for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

revoke all on billing_events from anon, authenticated;
```

- [ ] **Step 3: Perluas trigger validasi referensi**

```sql
create or replace function validate_transaction_refs() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.wallet_id is not null and not exists (
    select 1 from wallets where id = new.wallet_id and user_id = new.user_id and deleted_at is null
  ) then raise exception 'invalid_wallet'; end if;

  if new.category_id is not null and not exists (
    select 1 from categories
    where id = new.category_id and (user_id = new.user_id or user_id is null)
      and kind = new.kind and deleted_at is null
  ) then raise exception 'invalid_category'; end if;

  if new.recurring_rule_id is not null and not exists (
    select 1 from recurring_rules where id = new.recurring_rule_id and user_id = new.user_id
  ) then raise exception 'invalid_recurring_rule'; end if;

  return new;
end $$;
```

- [ ] **Step 4: Tulis pgTAP test**

Test: user A tidak bisa melihat budget user B; recurring rule user B tidak bisa dipakai; unique `(rule_id, due_date)` menolak duplikat; `premium_until` ada.

- [ ] **Step 5: Verifikasi**

```bash
supabase db reset && supabase test db
```

- [ ] **Step 6: Commit**

```bash
git add supabase/migrations supabase/tests
git commit -m "feat: add V1.1 schema for budgets, recurring, and billing"
```


---

## Daftar Plan Fitur V1.1

Detail setiap fitur ada di file terpisah. Kerjakan sesuai urutan di docs/todos/v1.1.md.

| Fitur | Plan | Depends on | TODO |
|---|---|---|---|
| F9. Anggaran per kategori | [Plan](features/v1.1/F9-anggaran-per-kategori.md) | F5, Task V11.0. | [TODO V1.1](../../todos/v1.1.md) |
| F10. Transaksi berulang | [Plan](features/v1.1/F10-transaksi-berulang.md) | F1, F4, Task V11.0. | [TODO V1.1](../../todos/v1.1.md) |
| F17. Langganan premium | [Plan](features/v1.1/F17-langganan-premium.md) | F0, Task V11.0. | [TODO V1.1](../../todos/v1.1.md) |
| F19. Streak, lencana, dan rekap bagikan | [Plan](features/v1.1/F19-streak-lencana-dan-rekap.md) | F4, F5. | [TODO V1.1](../../todos/v1.1.md) |

---

## Rilis V1.1

### Task V11.R1: Produksi

- [ ] Semua migrasi V1.1 diterapkan ke staging; `supabase db push`.
- [ ] Deploy fungsi `billing-webhook` dengan secret.
- [ ] Uji pembelian sandbox end-to-end di staging.
- [ ] Uji RLS dua akun untuk tabel baru.
- [ ] Build AAB produksi; unggah ke Play Console track produksi.
- [ ] Staged rollout 5% → 20% → 50% → 100%; pantau crash, error 5xx, biaya LLM.
- [ ] Siapkan support email dan FAQ.

### DoD V1.1

- [ ] Semua fitur F9, F10, F17, F19 lulus DoD.
- [ ] Tidak ada regresi MVP (checklist F0–F8, F15, F18).
- [ ] Webhook premium teruji dengan event duplikat.
- [ ] Staged rollout selesai tanpa blocker.
- [ ] Runbook diperbarui untuk billing dan recurring.

---

## Risiko V1.1

| Risiko | Mitigasi |
|---|---|
| RevenueCat/Play Billing berubah kebijakan | Baca kebijakan terbaru sebelum rilis; siapkan fallback `in_app_purchase` |
| Webhook telat/duplikat | Idempotensi `billing_events`, grace period, refresh status saat app dibuka |
| Recurring dobel | Unique index + UUID v5 deterministik + test dua perangkat |
| Streak membuat pengguna stres | Grace mingguan, copy ramah, bisa dimatikan |
| Budget alert spam | Sekali per threshold per bulan |


