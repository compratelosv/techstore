-- 2026-12-02 · Regla de punto por franja: el primero del día arma la jornada
--
-- El día tiene dos franjas (mañana 9:00–12:00, tarde 14:00–17:00) y cada franja
-- se atiende en UN solo punto. El primer pedido del día decide:
--   · su punto atiende su propia franja
--   · la otra franja queda obligada al OTRO punto
--
-- Ejemplo: si el primero pide miércoles 9:00 en Metrocentro, la tarde del
-- miércoles solo ofrece Plaza Merliot. Si el primero pide sábado 16:00 en
-- Plaza Merliot, la mañana del sábado solo ofrece Metrocentro.
--
-- Antes, el candado solo protegía su propia franja: se podía reservar la mañana
-- en un punto y la tarde en el mismo punto. Esto lo cierra.

create or replace function public.ts_journey_locks()
returns table(slot_date date, bloque text, point_id uuid)
language sql stable security definer set search_path to 'public','pg_temp'
as $$
  with primero as (
    select distinct on (s.slot_date)
           s.slot_date,
           ts_slot_block(s.start_time) as bloque,
           o.pickup_point_id as punto
    from ts_orders o
    join ts_delivery_slots s on s.id = o.slot_id
    where o.status not in ('cancelado','reembolsado')
      and o.pickup_point_id is not null
      and s.slot_date >= (now() at time zone 'America/El_Salvador')::date
    order by s.slot_date, o.created_at
  )
  select f.slot_date, f.bloque, f.punto
  from primero f
  union all
  select f.slot_date,
         case when f.bloque = 'manana' then 'tarde' else 'manana' end,
         (select p.id from ts_pickup_points p
           where p.active and p.id <> f.punto
           order by p.name
           limit 1)
  from primero f
  where exists (select 1 from ts_pickup_points p2 where p2.active and p2.id <> f.punto);
$$;

create or replace function public.ts_assert_slot_free(p_slot uuid, p_exclude_order uuid default null)
returns ts_delivery_slots
language plpgsql stable security definer set search_path to 'public','pg_temp'
as $$
declare
  v_slot ts_delivery_slots;
  v_punto uuid;
  v_bloque text;
  v_esperado uuid;
  v_name text;
begin
  select * into v_slot from ts_delivery_slots where id = p_slot;
  if not found then raise exception 'Esa franja de entrega no existe'; end if;

  -- el primero que agenda ese día fija la orientación de la jornada;
  -- p_exclude_order evita que un cliente se bloquee a sí mismo al mover su cita
  select o.pickup_point_id, ts_slot_block(s.start_time)
    into v_punto, v_bloque
  from ts_orders o
  join ts_delivery_slots s on s.id = o.slot_id
  where s.slot_date = v_slot.slot_date
    and o.status not in ('cancelado','reembolsado')
    and o.pickup_point_id is not null
    and (p_exclude_order is null or o.id <> p_exclude_order)
  order by o.created_at
  limit 1;

  if v_punto is not null then
    if ts_slot_block(v_slot.start_time) = v_bloque then
      v_esperado := v_punto;
    else
      select p.id into v_esperado from ts_pickup_points p
       where p.active and p.id <> v_punto order by p.name limit 1;
    end if;

    if v_esperado is not null and v_esperado <> v_slot.point_id then
      select name into v_name from ts_pickup_points where id = v_esperado;
      raise exception 'Ese día ya está armado: el primer pedido fijó el punto de cada franja. Para %. Elegí ese punto u otro día.', v_name
        using errcode = '23514';
    end if;
  end if;

  return v_slot;
end $$;
