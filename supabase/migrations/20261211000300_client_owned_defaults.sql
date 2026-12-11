-- Klien tidak boleh mengirim user_id. Nilai diambil dari JWT lewat default
-- auth.uid(); RLS tetap memaksa kepemilikan pada setiap baris.

alter table public.categories
  alter column user_id set default auth.uid();

alter table public.wallets
  alter column user_id set default auth.uid();

alter table public.merchant_rules
  alter column user_id set default auth.uid();

alter table public.wallet_transfers
  alter column user_id set default auth.uid();
