begin;

create extension if not exists pgtap;

select plan(11);

insert into auth.users (id) values
  ('00000000-0000-0000-0000-00000000000a'),
  ('00000000-0000-0000-0000-00000000000b');

insert into transactions (client_id, user_id, kind, amount, occurred_at)
values
  (gen_random_uuid(), '00000000-0000-0000-0000-00000000000a', 'expense', 25000, now()),
  (gen_random_uuid(), '00000000-0000-0000-0000-00000000000b', 'expense', 18000, now());

insert into merchant_rules (user_id, pattern, category_id)
select
  '00000000-0000-0000-0000-00000000000a',
  'kopi',
  id
from categories
where user_id = '00000000-0000-0000-0000-00000000000a'
  and name = 'Makanan'
limit 1;

insert into usage_log (user_id, day, llm_calls)
values ('00000000-0000-0000-0000-00000000000a', current_date, 1);

insert into llm_requests (user_id, fn, prompt_version, model, ok)
values (
  '00000000-0000-0000-0000-00000000000a',
  'parse-transaction',
  'parse-v2',
  'test-model',
  true
);

-- Simulasi deleteUser di Edge Function: baris auth.users hilang.
delete from auth.users where id = '00000000-0000-0000-0000-00000000000a';

select is(
  (select count(*) from profiles where id = '00000000-0000-0000-0000-00000000000a'),
  0::bigint,
  'profil user A terhapus'
);

select is(
  (select count(*) from wallets where user_id = '00000000-0000-0000-0000-00000000000a'),
  0::bigint,
  'dompet user A terhapus'
);

select is(
  (select count(*) from categories where user_id = '00000000-0000-0000-0000-00000000000a'),
  0::bigint,
  'kategori user A terhapus'
);

select is(
  (select count(*) from transactions where user_id = '00000000-0000-0000-0000-00000000000a'),
  0::bigint,
  'transaksi user A terhapus'
);

select is(
  (select count(*) from merchant_rules where user_id = '00000000-0000-0000-0000-00000000000a'),
  0::bigint,
  'merchant rule user A terhapus'
);

select is(
  (select count(*) from usage_log where user_id = '00000000-0000-0000-0000-00000000000a'),
  0::bigint,
  'usage log user A terhapus'
);

select is(
  (select count(*) from llm_requests where user_id = '00000000-0000-0000-0000-00000000000a'),
  0::bigint,
  'log LLM user A terhapus'
);

select is(
  (select count(*) from profiles where id = '00000000-0000-0000-0000-00000000000b'),
  1::bigint,
  'profil user B tetap ada'
);

select is(
  (select count(*) from wallets where user_id = '00000000-0000-0000-0000-00000000000b'),
  3::bigint,
  'dompet user B tetap ada'
);

select is(
  (select count(*) from categories where user_id = '00000000-0000-0000-0000-00000000000b'),
  15::bigint,
  'kategori user B tetap ada'
);

select is(
  (select count(*) from transactions where user_id = '00000000-0000-0000-0000-00000000000b'),
  1::bigint,
  'transaksi user B tetap ada'
);

select * from finish();

rollback;
