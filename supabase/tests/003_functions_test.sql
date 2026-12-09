begin;

create extension if not exists pgtap;

select plan(9);

insert into auth.users (id) values
  ('00000000-0000-0000-0000-00000000000a'),
  ('00000000-0000-0000-0000-00000000000b');

select is(
  (select count(*) from categories where user_id = '00000000-0000-0000-0000-00000000000a'),
  15::bigint,
  'seed kategori user A lengkap'
);

select is(
  (select count(*) from wallets where user_id = '00000000-0000-0000-0000-00000000000a'),
  3::bigint,
  'seed dompet user A lengkap'
);

select is(
  (select count(*) from wallets where user_id = '00000000-0000-0000-0000-00000000000a' and is_default),
  1::bigint,
  'hanya satu dompet default'
);

set local role service_role;

select ok(consume_quota('00000000-0000-0000-0000-00000000000a', 2), 'kuota panggilan 1 lulus');
select ok(consume_quota('00000000-0000-0000-0000-00000000000a', 2), 'kuota panggilan 2 lulus');
select is(consume_quota('00000000-0000-0000-0000-00000000000a', 2), false, 'kuota panggilan 3 ditolak');

reset role;

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';

select throws_ok(
  $$ select consume_quota('00000000-0000-0000-0000-00000000000a', 10) $$,
  '42501',
  null,
  'authenticated tidak bisa memanggil consume_quota langsung'
);

reset role;

set local role service_role;

select throws_ok(
  $$ insert into transactions (client_id, user_id, kind, amount, occurred_at, wallet_id)
     values (
       gen_random_uuid(),
       '00000000-0000-0000-0000-00000000000a',
       'expense',
       1000,
       now(),
       (select id from wallets where user_id = '00000000-0000-0000-0000-00000000000b' limit 1)
     ) $$,
  'P0001',
  'invalid_wallet',
  'wallet milik user lain ditolak trigger'
);

select throws_ok(
  $$ insert into transactions (client_id, user_id, kind, amount, occurred_at, category_id)
     values (
       gen_random_uuid(),
       '00000000-0000-0000-0000-00000000000a',
       'income',
       1000,
       now(),
       (select id from categories
        where user_id = '00000000-0000-0000-0000-00000000000a' and kind = 'expense' limit 1)
     ) $$,
  'P0001',
  'invalid_category',
  'kategori dengan kind berbeda ditolak trigger'
);

select * from finish();

rollback;
