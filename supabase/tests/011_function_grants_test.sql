begin;

create extension if not exists pgtap;

select plan(3);

set local role anon;

select throws_ok(
  $$ select public.handle_new_user() $$,
  '42501',
  null,
  'anon tidak bisa memanggil handle_new_user'
);

select throws_ok(
  $$ select public.validate_transaction_refs() $$,
  '42501',
  null,
  'anon tidak bisa memanggil validate_transaction_refs'
);

select throws_ok(
  $$ select public.validate_wallet_rule_refs() $$,
  '42501',
  null,
  'anon tidak bisa memanggil validate_wallet_rule_refs'
);

select * from finish();

rollback;
