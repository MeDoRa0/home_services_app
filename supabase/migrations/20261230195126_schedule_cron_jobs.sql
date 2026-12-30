-- PGlite has no pg_cron, so the tests skip this file by the `_cron_` in its name and call
-- private.run_scheduled_tasks() themselves.
create extension if not exists pg_cron with schema pg_catalog;
grant usage on schema cron to postgres;
grant all privileges on all tables in schema cron to postgres;

select cron.schedule(
  'run-scheduled-tasks', '* * * * *', 'select private.run_scheduled_tasks()'
);

-- pg_cron keeps a row for every run and never deletes one.
select cron.schedule(
  'delete-old-cron-runs', '0 0 * * *',
  $$delete from cron.job_run_details where end_time < now() - interval '7 days'$$
);
