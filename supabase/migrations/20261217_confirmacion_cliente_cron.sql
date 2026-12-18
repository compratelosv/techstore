-- 2026-12-17 · Cron de confirmación de jornada (mañana y tarde)
--
-- Mañana: 07:00 hora El Salvador (UTC-6) -> 13:00 UTC.
-- Tarde:  12:00 hora El Salvador (UTC-6) -> 18:00 UTC.

do $$
begin
  if exists (select 1 from cron.job where jobname = 'wa-confirmar-manana') then
    perform cron.unschedule('wa-confirmar-manana');
  end if;
  if exists (select 1 from cron.job where jobname = 'wa-confirmar-tarde') then
    perform cron.unschedule('wa-confirmar-tarde');
  end if;
end $$;

select cron.schedule('wa-confirmar-manana', '0 13 * * *',
  $$ select public.ts_wa_confirmaciones('manana') $$);

select cron.schedule('wa-confirmar-tarde', '0 18 * * *',
  $$ select public.ts_wa_confirmaciones('tarde') $$);
