-- Hardening dari Supabase Database Advisors (2026-12-11):
-- 1. set_updated_at tidak boleh memakai search_path mutable.
-- 2. Pisahkan policy categories agar SELECT tidak mengeksekusi dua policy
--    permissive sekaligus.

create or replace function public.set_updated_at()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end $$;

drop policy if exists "write own categories" on public.categories;

create policy "insert own categories"
  on public.categories for insert to authenticated
  with check (user_id = (select auth.uid()));

create policy "update own categories"
  on public.categories for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy "delete own categories"
  on public.categories for delete to authenticated
  using (user_id = (select auth.uid()));
