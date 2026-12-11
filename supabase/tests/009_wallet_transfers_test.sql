begin;

create extension if not exists pgtap;

select plan(5);

insert into auth.users (id) values
  ('00000000-0000-0000-0000-00000000000a'),
  ('00000000-0000-0000-0000-00000000000b');

select id as wallet_a1 from wallets
where user_id = '00000000-0000-0000-0000-00000000000a'
order by name limit 1
\gset

select id as wallet_a2 from wallets
where user_id = '00000000-0000-0000-0000-00000000000a'
order by name offset 1 limit 1
\gset

select id as wallet_b1 from wallets
where user_id = '00000000-0000-0000-0000-00000000000b'
order by name limit 1
\gset

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';

select lives_ok(
  format(
    $$ insert into wallet_transfers
       (id, user_id, from_wallet_id, to_wallet_id, amount, occurred_at)
       values (gen_random_uuid(), %L, %L, %L, 50000, now()) $$,
    '00000000-0000-0000-0000-00000000000a',
    :'wallet_a1',
    :'wallet_a2'
  ),
  'user A bisa memindahkan dana antar dompetnya'
);

select is(
  (select count(*) from wallet_transfers
   where user_id = '00000000-0000-0000-0000-00000000000a'),
  1::bigint,
  'transfer user A tersimpan'
);

set local request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';

select is(
  (select count(*) from wallet_transfers
   where user_id = '00000000-0000-0000-0000-00000000000a'),
  0::bigint,
  'user B tidak melihat transfer user A'
);

select throws_ok(
  format(
    $$ insert into wallet_transfers
       (id, user_id, from_wallet_id, to_wallet_id, amount, occurred_at)
       values (gen_random_uuid(), %L, %L, %L, 50000, now()) $$,
    '00000000-0000-0000-0000-00000000000b',
    :'wallet_a1',
    :'wallet_b1'
  ),
  'P0001',
  'invalid_wallet',
  'transfer dengan dompet user A ditolak'
);

set local request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';

select lives_ok(
  $$ update wallet_transfers
     set note = 'pindah ke e-wallet'
     where user_id = '00000000-0000-0000-0000-00000000000a' $$,
  'user A bisa mengubah catatan transfer'
);

select * from finish();

rollback;
