begin;

create extension if not exists pgtap;

select plan(5);

insert into auth.users (id) values
  ('00000000-0000-0000-0000-00000000000a'),
  ('00000000-0000-0000-0000-00000000000b');

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';

select is(
  (
    select count(*)
    from categories
    where user_id = '00000000-0000-0000-0000-00000000000a'
  ),
  15::bigint,
  'user A punya 15 kategori bawaan'
);

select lives_ok(
  $$ update categories
     set name = 'Makan'
     where user_id = '00000000-0000-0000-0000-00000000000a'
       and name = 'Makanan' $$,
  'user A bisa mengubah nama kategori sendiri'
);

set local request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';

select is_empty(
  $$ update categories
     set name = 'Dibajak'
     where user_id = '00000000-0000-0000-0000-00000000000a'
       and name = 'Makan'
     returning id $$,
  'user B tidak bisa mengubah kategori user A'
);

set local request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';

select lives_ok(
  $$ update categories
     set deleted_at = now()
     where user_id = '00000000-0000-0000-0000-00000000000a'
       and name = 'Makan' $$,
  'user A bisa menghapus kategori sendiri'
);

select is(
  (
    select count(*)
    from categories
    where user_id = '00000000-0000-0000-0000-00000000000a'
      and deleted_at is null
  ),
  14::bigint,
  'kategori yang dihapus tidak aktif'
);

select * from finish();

rollback;
