begin;

create extension if not exists pgtap;

select plan(6);

insert into auth.users (id) values
  ('00000000-0000-0000-0000-00000000000a'),
  ('00000000-0000-0000-0000-00000000000b');

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';

select lives_ok(
  $$ insert into merchant_rules (user_id, pattern, category_id)
     select '00000000-0000-0000-0000-00000000000a', 'indomaret', id
     from categories
     where user_id = '00000000-0000-0000-0000-00000000000a'
       and name = 'Belanja'
     limit 1 $$,
  'user A bisa menyimpan merchant rule'
);

select throws_ok(
  $$ insert into merchant_rules (user_id, pattern, category_id)
     select '00000000-0000-0000-0000-00000000000a', 'indom@ret', id
     from categories
     where user_id = '00000000-0000-0000-0000-00000000000a'
       and name = 'Belanja'
     limit 1 $$,
  '23514',
  null,
  'pattern dengan karakter aneh ditolak'
);

select throws_ok(
  $$ insert into merchant_rules (user_id, pattern, category_id)
     select '00000000-0000-0000-0000-00000000000a', repeat('a', 41), id
     from categories
     where user_id = '00000000-0000-0000-0000-00000000000a'
       and name = 'Belanja'
     limit 1 $$,
  '23514',
  null,
  'pattern lebih dari 40 karakter ditolak'
);

select lives_ok(
  $$ update merchant_rules
     set category_id = (
       select id from categories
       where user_id = '00000000-0000-0000-0000-00000000000a'
         and name = 'Makanan'
       limit 1
     )
     where pattern = 'indomaret' $$,
  'user A bisa mengubah rule sendiri'
);

set local request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';

select is(
  (select count(*) from merchant_rules),
  0::bigint,
  'user B tidak melihat rule user A'
);

select throws_ok(
  $$ insert into merchant_rules (user_id, pattern, category_id)
     select '00000000-0000-0000-0000-00000000000a', 'ruleb', id
     from categories
     where user_id is null
       and name = 'Belanja'
     limit 1 $$,
  '42501',
  null,
  'user B tidak bisa menulis rule atas nama user A'
);

select * from finish();

rollback;
