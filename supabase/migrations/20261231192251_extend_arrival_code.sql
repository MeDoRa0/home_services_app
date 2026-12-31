-- Ten minutes, so the code rarely changes while the customer shows it.
update public.settings set value = 600 where key = 'arrival_code_ttl_seconds';
