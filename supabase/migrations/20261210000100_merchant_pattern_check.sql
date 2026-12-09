-- F3: format pola merchant divalidasi juga di database.
alter table merchant_rules
  add constraint merchant_rules_pattern_format
  check (
    pattern = btrim(pattern)
    and pattern ~ '^[A-Za-z0-9-]+( [A-Za-z0-9-]+)*$'
    and char_length(pattern) between 2 and 40
  );
