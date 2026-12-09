begin;

create extension if not exists pgtap;

select plan(9);

insert into auth.users (id) values
  ('00000000-0000-0000-0000-00000000000a'),
  ('00000000-0000-0000-0000-00000000000b');

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';

select is(
  (select count(*) from profiles),
  1::bigint,
  'user A hanya melihat profilnya sendiri'
);

select is(
  (select count(*) from profiles where id = '00000000-0000-0000-0000-00000000000b'),
  0::bigint,
  'user A tidak melihat profil user B'
);

select is(
  (select count(*) from categories where user_id = '00000000-0000-0000-0000-00000000000a'),
  15::bigint,
  'seed kategori disalin ke user A'
);

select is(
  (select count(*) from wallets where user_id = '00000000-0000-0000-0000-00000000000a'),
  3::bigint,
  'tiga dompet awal dibuat'
);

select lives_ok(
  $$ insert into transactions (client_id, user_id, kind, amount, occurred_at)
     values (gen_random_uuid(), '00000000-0000-0000-0000-00000000000a', 'expense', 25000, now()) $$,
  'user A bisa insert transaksi sendiri'
);

select throws_ok(
  $$ insert into transactions (client_id, user_id, kind, amount, occurred_at)
     values (gen_random_uuid(), '00000000-0000-0000-0000-00000000000b', 'expense', 1000, now()) $$,
  '42501',
  null,
  'user A tidak bisa insert atas nama user B'
);

select throws_ok(
  $$ update profiles set plan = 'premium' where id = '00000000-0000-0000-0000-00000000000a' $$,
  '42501',
  null,
  'user A tidak bisa mengubah plan'
);

select lives_ok(
  $$ update profiles set timezone = 'Asia/Makassar' where id = '00000000-0000-0000-0000-00000000000a' $$,
  'user A bisa mengubah preferensi sendiri'
);

select throws_ok(
  $$ select * from usage_log $$,
  '42501',
  null,
  'user A tidak bisa membaca usage_log'
);

reset role;

select * from finish();

rollback;
