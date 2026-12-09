-- RLS untuk semua tabel public. Tabel tanpa policy tidak bisa diakses API publik.

alter table profiles enable row level security;
alter table wallets enable row level security;
alter table categories enable row level security;
alter table transactions enable row level security;
alter table merchant_rules enable row level security;
alter table usage_log enable row level security;
alter table llm_requests enable row level security;

create policy "read own profile"
  on profiles for select to authenticated
  using (id = (select auth.uid()));

create policy "update own profile"
  on profiles for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

create policy "own wallet"
  on wallets for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy "read categories"
  on categories for select to authenticated
  using (user_id is null or user_id = (select auth.uid()));

create policy "write own categories"
  on categories for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy "own transaction"
  on transactions for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy "own merchant rule"
  on merchant_rules for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

-- Profil dibuat oleh trigger, bukan klien. Hanya kolom preferensi yang boleh diubah.
revoke insert, delete, update on profiles from anon, authenticated;
grant update (timezone, tone, payday_day, llm_consent_at) on profiles to authenticated;

-- Metadata internal hanya ditulis service role.
revoke all on usage_log, llm_requests from anon, authenticated;
