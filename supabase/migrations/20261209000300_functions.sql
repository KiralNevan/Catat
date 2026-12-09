-- Fungsi bisnis MVP: seed user, kuota, dan validasi kepemilikan referensi.

create or replace function seed_user_defaults(p_user uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not exists (select 1 from categories where user_id = p_user) then
    insert into categories (user_id, name, kind, sort_order)
    select p_user, name, kind, sort_order
    from categories
    where user_id is null and deleted_at is null
    order by sort_order;
  end if;

  if not exists (select 1 from wallets where user_id = p_user) then
    insert into wallets (user_id, name, is_default) values
      (p_user, 'Tunai', true),
      (p_user, 'E-wallet', false),
      (p_user, 'Rekening bank', false);
  end if;
end $$;

revoke all on function seed_user_defaults(uuid) from public, anon, authenticated;

create or replace function handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into profiles (id) values (new.id) on conflict (id) do nothing;
  perform seed_user_defaults(new.id);
  return new;
end $$;

create trigger on_auth_user_created
after insert on auth.users
for each row execute function handle_new_user();

create or replace function validate_transaction_refs()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.wallet_id is not null and not exists (
    select 1 from wallets
    where id = new.wallet_id
      and user_id = new.user_id
      and deleted_at is null
  ) then
    raise exception 'invalid_wallet';
  end if;

  if new.category_id is not null and not exists (
    select 1 from categories
    where id = new.category_id
      and (user_id = new.user_id or user_id is null)
      and kind = new.kind
      and deleted_at is null
  ) then
    raise exception 'invalid_category';
  end if;

  return new;
end $$;

create trigger trg_validate_tx_refs
before insert or update on transactions
for each row execute function validate_transaction_refs();

create or replace function validate_merchant_rule_refs()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if not exists (
    select 1 from categories
    where id = new.category_id
      and (user_id = new.user_id or user_id is null)
      and deleted_at is null
  ) then
    raise exception 'invalid_category';
  end if;

  return new;
end $$;

create trigger trg_validate_rule_refs
before insert or update on merchant_rules
for each row execute function validate_merchant_rule_refs();

create or replace function consume_quota(p_user uuid, p_limit int)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_count int;
begin
  insert into usage_log (user_id, day, llm_calls)
  values (p_user, (now() at time zone 'Asia/Jakarta')::date, 1)
  on conflict (user_id, day)
  do update set llm_calls = usage_log.llm_calls + 1
  returning llm_calls into v_count;

  return v_count <= p_limit;
end $$;

revoke all on function consume_quota(uuid, int) from public, anon, authenticated;
grant execute on function consume_quota(uuid, int) to service_role;
