-- At 1:00 UTC, which is 3:00 or 4:00 in Cairo. It fails until scripts/seed.mjs creates the accounts.
select cron.schedule('reset-demo-data', '0 1 * * *', 'select public.reset_demo_data()');
