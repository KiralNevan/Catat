# V1.2 Phase Plan — Migrasi + Index Fitur + iOS + Rilis

> **For agentic workers:** REQUIRED SUB-SKILL: Use `superpowers:subagent-driven-development` (recommended) atau `superpowers:executing-plans`. Langkah memakai checkbox (`- [ ]`).

**Goal:** Menambah fitur AI lanjutan (tanya data, insight, scan struk), ekspor, target tabungan, dan menyiapkan versi iOS.

**Architecture:** `ask-data` mengubah pertanyaan menjadi spesifikasi laporan JSON yang divalidasi, lalu menjalankan fungsi SQL berparameter dengan RLS. `parse-receipt` memakai LLM multimodal hanya untuk preview; penyimpanan menunggu konfirmasi pengguna. Insight memakai agregat SQL, bukan daftar transaksi mentah.

**Tech Stack:** Flutter, Drift, Supabase Edge Functions/Deno, Zod, `image_picker`, `flutter_image_compress`, `csv`, `pdf`, `share_plus`, `pg_cron`/`pg_net`, iOS/TestFlight.

**Spec:** [`../../../PRD-pencatat-keuangan-llm.md`](../../../PRD-pencatat-keuangan-llm.md)

**Master plan:** [`2026-12-09-pencatat-keuangan-llm-master.md`](2026-12-09-pencatat-keuangan-llm-master.md)

**Prasyarat:** V1.1 rilis produksi; tidak ada blocker keamanan.

**Scope:** Migrasi V1.2 + index plan per fitur + kesiapan iOS + rilis. Detail F11–F14, F16 ada di [`features/v1.2/`](features/v1.2/) (satu file per fitur).

**Global constraints (ringkas):** rupiah integer; DB UTC, tampilan Asia/Jakarta; semua angka tampil berasal dari SQL, bukan LLM; LLM tanpa tool dan tanpa SQL bebas; RLS di semua tabel; struk di bucket privat; tidak ada teks/gambar di log.

**Estimasi:** 14–18 dev-days (5–7 minggu solo paruh waktu).

---

## Task V12.0: Migrasi database V1.2

**Files:**
- Create: `supabase/migrations/20270201000100_v12_reports_goals_receipts.sql`
- Create: `supabase/tests/020_goals_test.sql`
- Create: `supabase/tests/021_receipts_test.sql`
- Create: `supabase/tests/022_report_test.sql`

**Interfaces:**
- Produces tabel `goals`, `receipts`, `insights`; kolom `transactions.goal_id`, `transactions.receipt_id`; fungsi `run_report`, `weekly_insight_inputs`.

- [ ] **Step 1: Tulis tabel**

```sql
create table goals (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references profiles(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 60),
  target_amount bigint not null check (target_amount > 0 and target_amount < 100000000000),
  due_date date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

alter table transactions add column goal_id uuid references goals(id) on delete set null;

create table receipts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references profiles(id) on delete cascade,
  storage_path text not null,
  status text not null default 'parsed' check (status in ('parsed','confirmed','deleted')),
  parsed jsonb,
  confidence numeric(3,2),
  created_at timestamptz not null default now(),
  delete_after timestamptz not null default now() + interval '24 hours'
);

alter table transactions add column receipt_id uuid references receipts(id) on delete set null;

create table insights (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references profiles(id) on delete cascade,
  week_start date not null,
  payload jsonb not null,
  created_at timestamptz not null default now(),
  unique (user_id, week_start)
);

create trigger trg_goal_updated before update on goals
for each row execute function set_updated_at();
```

- [ ] **Step 2: RLS**

```sql
alter table goals enable row level security;
alter table receipts enable row level security;
alter table insights enable row level security;

create policy "own goal" on goals for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy "read own receipt" on receipts for select to authenticated
  using (user_id = (select auth.uid()));

create policy "read own insight" on insights for select to authenticated
  using (user_id = (select auth.uid()));

revoke insert, update, delete on receipts from anon, authenticated;
revoke insert, update, delete on insights from anon, authenticated;
```

- [ ] **Step 3: Perluas trigger validasi**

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

  if new.goal_id is not null and not exists (
    select 1 from goals where id = new.goal_id and user_id = new.user_id and deleted_at is null
  ) then raise exception 'invalid_goal'; end if;

  if new.receipt_id is not null and not exists (
    select 1 from receipts where id = new.receipt_id and user_id = new.user_id
  ) then raise exception 'invalid_receipt'; end if;

  return new;
end $$;
```

- [ ] **Step 4: Fungsi laporan aman**

```sql
create or replace function run_report(
  p_group_by text,
  p_kind text,
  p_from timestamptz,
  p_to timestamptz,
  p_category_ids uuid[] default null,
  p_wallet_ids uuid[] default null,
  p_limit int default 10
) returns table(bucket text, total bigint, n bigint)
language sql security invoker stable set search_path = public as $$
  select
    case p_group_by
      when 'category' then coalesce(c.name, 'Tanpa kategori')
      when 'wallet'   then coalesce(w.name, 'Tanpa dompet')
      when 'day'      then to_char(t.occurred_at at time zone 'Asia/Jakarta', 'YYYY-MM-DD')
      when 'month'    then to_char(t.occurred_at at time zone 'Asia/Jakarta', 'YYYY-MM')
      else 'total'
    end as bucket,
    sum(t.amount)::bigint as total,
    count(*)::bigint as n
  from transactions t
  left join categories c on c.id = t.category_id
  left join wallets w on w.id = t.wallet_id
  where t.user_id = (select auth.uid())
    and t.deleted_at is null
    and t.kind = p_kind
    and t.occurred_at >= p_from and t.occurred_at < p_to
    and (p_category_ids is null or t.category_id = any(p_category_ids))
    and (p_wallet_ids is null or t.wallet_id = any(p_wallet_ids))
  group by 1
  order by total desc
  limit least(greatest(p_limit, 1), 50);
$$;

revoke all on function run_report(text,text,timestamptz,timestamptz,uuid[],uuid[],int) from public, anon;
grant execute on function run_report(text,text,timestamptz,timestamptz,uuid[],uuid[],int) to authenticated;
```

Catatan: `p_kind` divalidasi di edge function; di SQL, nilai selain `expense`/`income` tidak akan cocok dan menghasilkan nol. Jangan menyusun SQL dinamis.

- [ ] **Step 5: Fungsi input insight mingguan**

```sql
create or replace function weekly_insight_inputs(p_week_start date)
returns jsonb language sql security invoker stable set search_path = public as $$
  with bounds as (
    select (p_week_start::timestamp at time zone 'Asia/Jakarta') as cur_start,
           ((p_week_start + 7)::timestamp at time zone 'Asia/Jakarta') as cur_end,
           ((p_week_start - 7)::timestamp at time zone 'Asia/Jakarta') as prev_start
  ),
  cur as (
    select category_id, sum(amount)::bigint as total
    from transactions, bounds
    where user_id = (select auth.uid()) and deleted_at is null
      and kind = 'expense' and occurred_at >= cur_start and occurred_at < cur_end
    group by category_id
  ),
  prev as (
    select category_id, sum(amount)::bigint as total
    from transactions, bounds
    where user_id = (select auth.uid()) and deleted_at is null
      and kind = 'expense' and occurred_at >= prev_start and occurred_at < cur_start
    group by category_id
  )
  select jsonb_build_object(
    'week_start', p_week_start,
    'current_total', coalesce((select sum(total) from cur), 0),
    'previous_total', coalesce((select sum(total) from prev), 0),
    'top_current', coalesce((select jsonb_agg(x) from (
      select c.name, cur.total from cur join categories c on c.id = cur.category_id
      order by cur.total desc limit 5
    ) x), '[]'::jsonb),
    'top_changes', coalesce((select jsonb_agg(x) from (
      select c.name, cur.total as current, coalesce(prev.total, 0) as previous,
             cur.total - coalesce(prev.total, 0) as delta
      from cur join categories c on c.id = cur.category_id
      left join prev on prev.category_id = cur.category_id
      where cur.total > 0
      order by abs(cur.total - coalesce(prev.total, 0)) desc limit 3
    ) x), '[]'::jsonb)
  );
$$;
```

- [ ] **Step 6: Verifikasi**

```bash
supabase db reset && supabase test db
```

- [ ] **Step 7: Commit**

```bash
git add supabase/migrations supabase/tests
git commit -m "feat: add V1.2 schema, report function, and insight inputs"
```


---

## Daftar Plan Fitur V1.2

Detail setiap fitur ada di file terpisah. Kerjakan sesuai urutan di docs/todos/v1.2.md.

| Fitur | Plan | Depends on | TODO |
|---|---|---|---|
| F11. Tanya jawab dengan data sendiri | [Plan](features/v1.2/F11-tanya-jawab-data.md) | F4, F5, Task V12.0, F17 (gating premium). | [TODO V1.2](../../todos/v1.2.md) |
| F12. Insight mingguan | [Plan](features/v1.2/F12-insight-mingguan.md) | F5, Task V12.0, F17. | [TODO V1.2](../../todos/v1.2.md) |
| F13. Scan struk dan screenshot m-banking | [Plan](features/v1.2/F13-scan-struk.md) | F1, F4, F17, Task V12.0. | [TODO V1.2](../../todos/v1.2.md) |
| F14. Ekspor data | [Plan](features/v1.2/F14-ekspor-data.md) | F4, F5. | [TODO V1.2](../../todos/v1.2.md) |
| F16. Target tabungan | [Plan](features/v1.2/F16-target-tabungan.md) | F4, Task V12.0. | [TODO V1.2](../../todos/v1.2.md) |

---

## Kesiapan iOS

Ini bukan port penuh; fokus pada blocker rilis App Store.

### Task IOS.1: Auth dan platform

- [ ] Tambahkan **Sign in with Apple** (wajib jika ada Google Sign-In).
- [ ] Uji email OTP dan deep link.
- [ ] Pastikan anonymous sign-in berfungsi.
- [ ] Tambahkan `NSMicrophoneUsageDescription`, `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription` dengan copy jelas.
- [ ] Uji `local_auth` Face ID/Touch ID; fallback PIN.
- [ ] Ganti `FLAG_SECURE` dengan blur snapshot di app switcher.

### Task IOS.2: Fitur platform

- [ ] Notifikasi lokal iOS (izin, jadwal, tone).
- [ ] Share sheet CSV/PDF dan gambar rekap.
- [ ] Widget iOS ditunda ke versi berikutnya; pastikan UI tidak merujuk widget.
- [ ] Uji safe area, dynamic type, dark mode.

### Task IOS.3: App Store

- [ ] Apple Developer Program aktif.
- [ ] Privacy nutrition labels akurat.
- [ ] Kebijakan privasi URL publik.
- [ ] TestFlight internal + external.
- [ ] App Review notes: jelaskan LLM, data, dan akun anonim.
- [ ] Sign in with Apple di semua layar login.
- [ ] Uji pembelian premium lewat App Store (RevenueCat) atau sembunyikan pembelian di iOS sampai siap.

---

## Rilis V1.2

### Task V12.R1: Hardening dan rilis

- [ ] Semua migrasi V1.2 ke staging; `supabase db push`.
- [ ] Deploy `ask-data`, `weekly-insight`, `parse-receipt`, `confirm-receipt`, `cleanup-receipts`.
- [ ] Aktifkan `pg_cron` cleanup; uji satu siklus.
- [ ] Uji RLS dua akun untuk `goals`, `receipts`, `insights`.
- [ ] Uji prompt injection PRD 13.4 (teks dan gambar).
- [ ] Uji biaya LLM per fitur; pastikan < target.
- [ ] Build AAB produksi; staged rollout.
- [ ] Build iOS; TestFlight; App Review.
- [ ] Perbarui runbook: cleanup storage, biaya LLM, rollback fungsi baru.

### DoD V1.2

- [ ] F11–F14, F16 lulus DoD.
- [ ] Tidak ada regresi MVP/V1.1.
- [ ] Semua angka AI bisa ditelusuri.
- [ ] Semua gambar struk terhapus sesuai kebijakan.
- [ ] iOS TestFlight berjalan; blocker App Review nol.
- [ ] Checklist keamanan PRD 9.6 diperbarui dan tercentang.

---

## Risiko V1.2

| Risiko | Mitigasi |
|---|---|
| LLM mengarang angka di insight | Sanitasi angka + fallback template server |
| Prompt injection lewat gambar struk | Schema validasi, tidak ada tool, konfirmasi manusia |
| Biaya multimodal membengkak | Kuota premium, kompresi gambar, cache, batas 3 MB |
| `run_report` membocorkan data | Security invoker + RLS + closed list + uji dua akun |
| Cleanup Storage gagal | Job retry + alert + hapus saat konfirmasi |
| App Review menolak akun anonim/LLM | Jelaskan alur, sediakan hapus akun, privacy labels akurat |


