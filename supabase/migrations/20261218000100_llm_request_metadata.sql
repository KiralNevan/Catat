-- Metadata non-PII untuk memantau asal keputusan kategori/dompet dan
-- kode kegagalan LLM. Tidak ada teks, nominal, email, atau nama merchant.
alter table llm_requests
  add column category_source text
    check (category_source in ('rule', 'llm', 'fallback')),
  add column wallet_source text
    check (wallet_source in ('rule', 'llm', 'fallback')),
  add column error_code text;

comment on column llm_requests.category_source is
  'Asal kategori pada request: rule, llm, atau fallback.';
comment on column llm_requests.wallet_source is
  'Asal dompet pada request: rule, llm, atau fallback/default.';
comment on column llm_requests.error_code is
  'Kode error non-PII, mis. llm_timeout atau llm_http_503.';
