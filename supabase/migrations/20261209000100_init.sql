-- MVP schema for Catat.
-- Semua perubahan skema lewat migrasi; jangan mengubah dashboard produksi.

create extension if not exists pgcrypto;

create table profiles (
  id uuid primary key references auth.users on delete cascade,
  plan text not null default 'free' check (plan in ('free','premium')),
  timezone text not null default 'Asia/Jakarta',
  tone text not null default 'santai' check (tone in ('serius','santai','galak')),
  payday_day smallint check (payday_day between 1 and 28),
  llm_consent_at timestamptz,
  created_at timestamptz not null default now()
);

create table wallets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references profiles(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 40),
  opening_balance bigint not null default 0,
  is_default boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create unique index one_default_wallet_per_user
  on wallets(user_id)
  where is_default and deleted_at is null;

create table categories (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references profiles(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 40),
  kind text not null check (kind in ('expense','income')),
  sort_order int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create unique index categories_user_name_unique
  on categories (user_id, lower(name), kind)
  where user_id is not null and deleted_at is null;

create unique index categories_default_name_unique
  on categories (lower(name), kind)
  where user_id is null and deleted_at is null;

create table transactions (
  id uuid primary key default gen_random_uuid(),
  client_id uuid not null,
  item_index smallint not null default 0,
  user_id uuid not null references profiles(id) on delete cascade,
  wallet_id uuid references wallets(id) on delete set null,
  category_id uuid references categories(id) on delete set null,
  kind text not null check (kind in ('expense','income')),
  amount bigint not null check (amount > 0 and amount < 100000000000),
  note text check (char_length(note) <= 120),
  raw_text text check (char_length(raw_text) <= 500),
  occurred_at timestamptz not null,
  status text not null default 'confirmed' check (status in ('confirmed','needs_review')),
  source text not null default 'text' check (source in ('text','voice','receipt','recurring','manual')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique (user_id, client_id, item_index)
);

create index transactions_user_date_idx
  on transactions (user_id, occurred_at desc)
  where deleted_at is null;

create index transactions_user_updated_idx
  on transactions (user_id, updated_at);

create table merchant_rules (
  user_id uuid not null references profiles(id) on delete cascade,
  pattern text not null check (char_length(pattern) between 2 and 40),
  category_id uuid not null references categories(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, pattern)
);

create table usage_log (
  user_id uuid not null references profiles(id) on delete cascade,
  day date not null,
  llm_calls int not null default 0,
  primary key (user_id, day)
);

create table llm_requests (
  id bigint generated always as identity primary key,
  user_id uuid not null references profiles(id) on delete cascade,
  fn text not null,
  prompt_version text not null,
  model text not null,
  input_tokens int,
  output_tokens int,
  latency_ms int,
  ok boolean not null,
  created_at timestamptz not null default now()
);

create or replace function set_updated_at() returns trigger
language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end $$;

create trigger trg_tx_updated
before update on transactions
for each row execute function set_updated_at();

create trigger trg_wallet_updated
before update on wallets
for each row execute function set_updated_at();

create trigger trg_category_updated
before update on categories
for each row execute function set_updated_at();

-- Kategori global adalah template. seed_user_defaults menyalinnya ke user baru.
insert into categories (user_id, name, kind, sort_order) values
  (null, 'Makanan', 'expense', 10),
  (null, 'Transportasi', 'expense', 20),
  (null, 'Belanja', 'expense', 30),
  (null, 'Tagihan', 'expense', 40),
  (null, 'Hiburan', 'expense', 50),
  (null, 'Nongkrong', 'expense', 60),
  (null, 'Kesehatan', 'expense', 70),
  (null, 'Pendidikan', 'expense', 80),
  (null, 'Kirim ke orang tua', 'expense', 90),
  (null, 'Tabungan', 'expense', 100),
  (null, 'Lain-lain', 'expense', 110),
  (null, 'Gaji', 'income', 10),
  (null, 'Uang saku', 'income', 20),
  (null, 'Freelance', 'income', 30),
  (null, 'Lain-lain', 'income', 40)
on conflict do nothing;
