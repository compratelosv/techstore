-- 20261210 — Quién de bodega entrega al transportista (ts_handovers) + ficha con ese dato
--
-- El transportista escanea los bultos (fase 'carga'); la bodega, desde la ficha,
-- registra quién entrega (bodega_by = usuario del personal que confirma).

create table if not exists public.ts_handovers (
  id uuid primary key default gen_random_uuid(),
  courier_id uuid not null references public.ts_profiles(id) on delete cascade,
  handover_date date not null default (now() at time zone 'America/El_Salvador')::date,
  bodega_by uuid references public.ts_profiles(id),
  created_at timestamptz not null default now(),
  notes text,
  unique (courier_id, handover_date)
);
alter table public.ts_handovers enable row level security;
drop policy if exists ts_handovers_staff on public.ts_handovers;
create policy ts_handovers_staff on public.ts_handovers for all using (ts_is_staff()) with check (ts_is_staff());
drop policy if exists ts_handovers_courier_read on public.ts_handovers;
create policy ts_handovers_courier_read on public.ts_handovers for select using (courier_id = auth.uid());

create or replace function public.ts_handover_register(
  p_courier uuid,
  p_date date default (now() at time zone 'America/El_Salvador')::date
) returns jsonb language plpgsql security definer set search_path to 'public','pg_temp'
as $$
declare v_row ts_handovers;
begin
  if not ts_is_staff() then raise exception 'Solo el personal registra la entrega' using errcode='42501'; end if;
  if p_courier is null then raise exception 'Falta el transportista'; end if;
  insert into ts_handovers (courier_id, handover_date, bodega_by)
  values (p_courier, p_date, auth.uid())
  on conflict (courier_id, handover_date) do update set bodega_by = excluded.bodega_by
  returning * into v_row;
  return jsonb_build_object(
    'id', v_row.id, 'courier_id', v_row.courier_id, 'date', v_row.handover_date,
    'bodega_name', (select full_name from ts_profiles where id = v_row.bodega_by));
end $$;
grant execute on function public.ts_handover_register(uuid, date) to authenticated;

create or replace function public.ts_handover_sheet(
  p_date date default (now() at time zone 'America/El_Salvador')::date,
  p_courier uuid default null
) returns jsonb language plpgsql stable security definer set search_path to 'public','pg_temp'
as $$
declare v_rows jsonb;
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal ve la ficha' using errcode='42501';
  end if;
  with sc as (
    select s.order_id, s.package_id,
           min(s.created_at) at time zone 'America/El_Salvador' as at
      from ts_delivery_scans s
     where s.phase = 'carga'
       and (s.created_at at time zone 'America/El_Salvador')::date = p_date
     group by s.order_id, s.package_id
  )
  select coalesce(jsonb_agg(ord order by cod), '[]'::jsonb) into v_rows
    from (
      select o.code as cod, o.courier_id,
        jsonb_build_object(
          'courier_id', o.courier_id,
          'courier_name', (select full_name from ts_profiles where id = o.courier_id),
          'bodega_name', (select p.full_name from ts_handovers h join ts_profiles p on p.id = h.bodega_by
                           where h.courier_id = o.courier_id and h.handover_date = p_date),
          'order_code', o.code,
          'customer', o.customer_name,
          'total_bultos', (select count(*) from ts_packages where order_id = o.id),
          'scanned_bultos', (select count(*) from sc where sc.order_id = o.id),
          'bultos', (select jsonb_agg(jsonb_build_object(
                       'seq', pk.seq, 'qr_code', pk.qr_code,
                       'scanned_at', to_char(sc.at, 'HH24:MI')) order by pk.seq)
                       from sc join ts_packages pk on pk.id = sc.package_id
                      where sc.order_id = o.id)
        ) as ord
      from ts_orders o
      where (p_courier is null or o.courier_id = p_courier)
        and exists (select 1 from sc where sc.order_id = o.id)
    ) t;
  return jsonb_build_object(
    'date', to_char(p_date, 'YYYY-MM-DD'), 'orders', v_rows,
    'bodegas', (select coalesce(jsonb_agg(jsonb_build_object(
                  'courier_id', h.courier_id,
                  'courier_name', (select full_name from ts_profiles where id = h.courier_id),
                  'bodega_name', (select full_name from ts_profiles where id = h.bodega_by))), '[]'::jsonb)
                from ts_handovers h
               where h.handover_date = p_date and (p_courier is null or h.courier_id = p_courier)));
end $$;
