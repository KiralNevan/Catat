-- Fase 4: aturan dompet yang dipelajari dari koreksi user.
-- Pattern -> wallet, per user, dengan RLS dan validasi kepemilikan dompet.

create table public.wallet_rules (
  user_id uuid not null default auth.uid()
    references public.profiles(id) on delete cascade,
  pattern text not null,
  wallet_id uuid not null references public.wallets(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, pattern),
  constraint wallet_rules_pattern_format
    check (
      pattern = btrim(pattern)
      and pattern ~ '^[A-Za-z0-9-]+( [A-Za-z0-9-]+)*$'
      and char_length(pattern) between 2 and 40
    )
);

alter table public.wallet_rules enable row level security;

create policy "own wallet rule"
  on public.wallet_rules for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create or replace function public.validate_wallet_rule_refs()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if not exists (
    select 1 from wallets
    where id = new.wallet_id
      and user_id = new.user_id
      and deleted_at is null
  ) then
    raise exception 'invalid_wallet';
  end if;

  return new;
end $$;

create trigger trg_validate_wallet_rule_refs
before insert or update on public.wallet_rules
for each row execute function public.validate_wallet_rule_refs();

revoke execute on function public.validate_wallet_rule_refs()
  from public, anon, authenticated;
