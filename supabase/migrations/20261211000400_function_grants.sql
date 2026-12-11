-- Trigger/helper functions tidak boleh bisa dipanggil langsung lewat RPC.
revoke execute on function public.seed_user_defaults(uuid)
  from public, anon, authenticated;
revoke execute on function public.handle_new_user()
  from public, anon, authenticated;
revoke execute on function public.validate_transaction_refs()
  from public, anon, authenticated;
revoke execute on function public.validate_merchant_rule_refs()
  from public, anon, authenticated;
revoke execute on function public.validate_wallet_transfer_refs()
  from public, anon, authenticated;
revoke execute on function public.set_updated_at()
  from public, anon, authenticated;
