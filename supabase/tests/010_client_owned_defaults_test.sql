begin;

create extension if not exists pgtap;

select plan(4);

insert into auth.users (id) values ('00000000-0000-0000-0000-00000000000a');

select id as wallet_a1 from wallets
where user_id = '00000000-0000-0000-0000-00000000000a'
order by name limit 1
\gset

select id as wallet_a2 from wallets
where user_id = '00000000-0000-0000-0000-00000000000a'
order by name offset 1 limit 1
\gset

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';

insert into wallets (name) values ('Dompet default test')
returning user_id as wallet_owner
\gset

select is(
  :'wallet_owner'::uuid,
  '00000000-0000-0000-0000-00000000000a'::uuid,
  'wallet tanpa user_id memakai auth.uid()'
);

insert into categories (name, kind) values ('Kategori default test', 'expense')
returning user_id as category_owner
\gset

select is(
  :'category_owner'::uuid,
  '00000000-0000-0000-0000-00000000000a'::uuid,
  'kategori tanpa user_id memakai auth.uid()'
);

insert into merchant_rules (pattern, category_id)
select 'toko default test', id
from categories
where user_id = '00000000-0000-0000-0000-00000000000a'
  and name = 'Makanan'
returning user_id as rule_owner
\gset

select is(
  :'rule_owner'::uuid,
  '00000000-0000-0000-0000-00000000000a'::uuid,
  'merchant rule tanpa user_id memakai auth.uid()'
);

insert into wallet_transfers
  (id, from_wallet_id, to_wallet_id, amount, occurred_at)
values
  (gen_random_uuid(), :'wallet_a1', :'wallet_a2', 1000, now())
returning user_id as transfer_owner
\gset

select is(
  :'transfer_owner'::uuid,
  '00000000-0000-0000-0000-00000000000a'::uuid,
  'transfer tanpa user_id memakai auth.uid()'
);

select * from finish();

rollback;
