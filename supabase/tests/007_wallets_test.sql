begin;

create extension if not exists pgtap;

select plan(10);

insert into auth.users (id) values
  ('00000000-0000-0000-0000-00000000000a'),
  ('00000000-0000-0000-0000-00000000000b');

select id as wallet_a
from wallets
where user_id = '00000000-0000-0000-0000-00000000000a'
  and name = 'Tunai'
\gset

select id as wallet_b
from wallets
where user_id = '00000000-0000-0000-0000-00000000000b'
  and name = 'Tunai'
\gset

select id as category_b
from categories
where user_id = '00000000-0000-0000-0000-00000000000b'
  and name = 'Makanan'
\gset

select id as category_global
from categories
where user_id is null
  and name = 'Makanan'
\gset

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';

select is(
  (
    select count(*)
    from wallets
    where user_id = '00000000-0000-0000-0000-00000000000a'
  ),
  3::bigint,
  'user A punya tiga dompet awal'
);

select is(
  (
    select count(*)
    from wallets
    where user_id = '00000000-0000-0000-0000-00000000000a'
      and is_default
  ),
  1::bigint,
  'hanya satu dompet default'
);

select lives_ok(
  $$ insert into wallets (user_id, name)
     values ('00000000-0000-0000-0000-00000000000a', 'Dompet baru') $$,
  'user A bisa menambah dompet'
);

select lives_ok(
  $$ update wallets
     set name = 'Tunai utama'
     where user_id = '00000000-0000-0000-0000-00000000000a'
       and name = 'Tunai' $$,
  'user A bisa mengganti nama dompet'
);

select lives_ok(
  $$ update wallets
     set deleted_at = now(), is_default = false
     where user_id = '00000000-0000-0000-0000-00000000000a'
       and name = 'Dompet baru' $$,
  'user A bisa menghapus dompet'
);

set local request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';

select is(
  (
    select count(*)
    from wallets
    where user_id = '00000000-0000-0000-0000-00000000000a'
  ),
  0::bigint,
  'user B tidak melihat dompet user A'
);

select is_empty(
  $$ update wallets
     set name = 'Dibajak'
     where user_id = '00000000-0000-0000-0000-00000000000a'
     returning id $$,
  'user B tidak bisa mengubah dompet user A'
);

set local request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';

select throws_ok(
  format(
    $$ insert into transactions (client_id, user_id, wallet_id, kind, amount, occurred_at)
       values (gen_random_uuid(), %L, %L, 'expense', 1000, now()) $$,
    '00000000-0000-0000-0000-00000000000a',
    :'wallet_b'
  ),
  'P0001',
  'invalid_wallet',
  'transaksi dengan dompet user B ditolak'
);

select throws_ok(
  format(
    $$ insert into transactions (client_id, user_id, category_id, kind, amount, occurred_at)
       values (gen_random_uuid(), %L, %L, 'expense', 1000, now()) $$,
    '00000000-0000-0000-0000-00000000000a',
    :'category_b'
  ),
  'P0001',
  'invalid_category',
  'transaksi dengan kategori user B ditolak'
);

select lives_ok(
  format(
    $$ insert into transactions (client_id, user_id, category_id, kind, amount, occurred_at)
       values (gen_random_uuid(), %L, %L, 'expense', 1000, now()) $$,
    '00000000-0000-0000-0000-00000000000a',
    :'category_global'
  ),
  'kategori global boleh dipakai'
);

select * from finish();

rollback;
