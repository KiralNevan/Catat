-- Pemindahan dana antar dompet. Tidak dihitung sebagai income/expense.

create table public.wallet_transfers (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  from_wallet_id uuid not null references public.wallets(id),
  to_wallet_id uuid not null references public.wallets(id),
  amount bigint not null check (amount > 0 and amount < 100000000000),
  note text check (note is null or char_length(note) <= 120),
  occurred_at timestamptz not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  check (from_wallet_id <> to_wallet_id)
);

create index wallet_transfers_user_date_idx
  on public.wallet_transfers (user_id, occurred_at desc)
  where deleted_at is null;

alter table public.wallet_transfers enable row level security;

create policy "own wallet transfer"
  on public.wallet_transfers for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create trigger trg_wallet_transfer_updated
before update on public.wallet_transfers
for each row execute function public.set_updated_at();

create or replace function public.validate_wallet_transfer_refs()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if not exists (
    select 1 from wallets
    where id = new.from_wallet_id
      and user_id = new.user_id
      and deleted_at is null
  ) then
    raise exception 'invalid_wallet';
  end if;

  if not exists (
    select 1 from wallets
    where id = new.to_wallet_id
      and user_id = new.user_id
      and deleted_at is null
  ) then
    raise exception 'invalid_wallet';
  end if;

  return new;
end $$;

create trigger trg_validate_wallet_transfer_refs
before insert or update on public.wallet_transfers
for each row execute function public.validate_wallet_transfer_refs();
