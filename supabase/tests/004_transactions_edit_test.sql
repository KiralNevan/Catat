begin;

create extension if not exists pgtap;

select plan(8);

insert into auth.users (id) values
  ('00000000-0000-0000-0000-00000000000a'),
  ('00000000-0000-0000-0000-00000000000b');

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';

select lives_ok(
  $$ insert into transactions (id, client_id, user_id, kind, amount, occurred_at)
     values (
       '11111111-1111-1111-1111-111111111111',
       gen_random_uuid(),
       '00000000-0000-0000-0000-00000000000a',
       'expense',
       25000,
       now()
     ) $$,
  'user A bisa membuat transaksi'
);

select lives_ok(
  $$ update transactions
     set amount = 30000, note = 'setelah edit'
     where id = '11111111-1111-1111-1111-111111111111' $$,
  'user A bisa mengedit transaksi sendiri'
);

select is(
  (
    select amount
    from transactions
    where id = '11111111-1111-1111-1111-111111111111'
  ),
  30000::bigint,
  'nominal hasil edit tersimpan'
);

select throws_ok(
  $$ update transactions set amount = 0
     where id = '11111111-1111-1111-1111-111111111111' $$,
  '23514',
  null,
  'nominal 0 ditolak database'
);

set local request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';

select is_empty(
  $$ update transactions
     set amount = 999
     where id = '11111111-1111-1111-1111-111111111111'
     returning id $$,
  'user B tidak bisa mengedit transaksi user A'
);

select is_empty(
  $$ delete from transactions
     where id = '11111111-1111-1111-1111-111111111111'
     returning id $$,
  'user B tidak bisa menghapus transaksi user A'
);

set local request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';

select lives_ok(
  $$ update transactions
     set deleted_at = now()
     where id = '11111111-1111-1111-1111-111111111111' $$,
  'user A bisa soft delete transaksi sendiri'
);

select is(
  (
    select count(*)
    from transactions
    where id = '11111111-1111-1111-1111-111111111111'
      and deleted_at is null
  ),
  0::bigint,
  'transaksi terhapus tidak muncul di daftar'
);

select * from finish();

rollback;
