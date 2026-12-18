begin;

create extension if not exists pgtap;

select plan(7);

insert into auth.users (id) values
  ('00000000-0000-0000-0000-00000000000a'),
  ('00000000-0000-0000-0000-00000000000b');

select id as wallet_a_bank from wallets
where user_id = '00000000-0000-0000-0000-00000000000a'
  and name = 'Rekening bank'
limit 1
\gset

select id as wallet_a_cash from wallets
where user_id = '00000000-0000-0000-0000-00000000000a'
  and name = 'Tunai'
limit 1
\gset

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';

select lives_ok(
  format(
    $$ insert into wallet_rules (pattern, wallet_id)
       values ('blue', %L) $$,
    :'wallet_a_bank'
  ),
  'user A bisa menyimpan wallet rule tanpa user_id'
);

select is(
  (select user_id from wallet_rules where pattern = 'blue'),
  '00000000-0000-0000-0000-00000000000a'::uuid,
  'wallet rule memakai auth.uid() sebagai pemilik'
);

select throws_ok(
  format(
    $$ insert into wallet_rules (pattern, wallet_id)
       values ('bad@pattern', %L) $$,
    :'wallet_a_bank'
  ),
  '23514',
  null,
  'pattern wallet rule dengan karakter aneh ditolak'
);

select lives_ok(
  format(
    $$ update wallet_rules set wallet_id = %L where pattern = 'blue' $$,
    :'wallet_a_cash'
  ),
  'user A bisa mengubah wallet rule sendiri'
);

set local request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';

select is(
  (select count(*) from wallet_rules),
  0::bigint,
  'user B tidak melihat wallet rule user A'
);

select throws_ok(
  format(
    $$ insert into wallet_rules (pattern, wallet_id)
       values ('ruleb', %L) $$,
    :'wallet_a_bank'
  ),
  'P0001',
  'invalid_wallet',
  'user B tidak bisa memakai dompet user A untuk wallet rule'
);

select throws_ok(
  format(
    $$ insert into wallet_rules (user_id, pattern, wallet_id)
       values ('00000000-0000-0000-0000-00000000000a', 'ruleb', %L) $$,
    :'wallet_a_cash'
  ),
  '42501',
  null,
  'user B tidak bisa menulis wallet rule atas nama user A'
);

select * from finish();

rollback;
