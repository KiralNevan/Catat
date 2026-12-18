begin;

create extension if not exists pgtap;

select plan(18);

select has_table('public', 'profiles', 'profiles ada');
select has_table('public', 'wallets', 'wallets ada');
select has_table('public', 'categories', 'categories ada');
select has_table('public', 'transactions', 'transactions ada');
select has_table('public', 'merchant_rules', 'merchant_rules ada');
select has_table('public', 'wallet_rules', 'wallet_rules ada');
select has_table('public', 'usage_log', 'usage_log ada');
select has_table('public', 'llm_requests', 'llm_requests ada');
select has_column('public', 'transactions', 'created_at', 'transactions.created_at ada');
select has_column('public', 'transactions', 'client_id', 'transactions.client_id ada');
select has_column('public', 'llm_requests', 'category_source', 'llm_requests.category_source ada');
select has_column('public', 'llm_requests', 'wallet_source', 'llm_requests.wallet_source ada');
select has_column('public', 'llm_requests', 'error_code', 'llm_requests.error_code ada');
select has_index('public', 'transactions', 'transactions_user_updated_idx', 'index sync ada');
select col_is_pk('public', 'transactions', 'id', 'transactions.id primary key');
select is(
  (select count(*) from categories where user_id is null),
  15::bigint,
  '15 kategori global ada'
);
select is(
  (select count(distinct kind) from categories where user_id is null),
  2::bigint,
  'kategori global punya expense dan income'
);
select has_trigger('public', 'transactions', 'trg_validate_tx_refs', 'trigger validasi transaksi ada');

select * from finish();

rollback;
