-- 2026-12-01 · Bandeja de mensajes del cliente (base para WhatsApp)
--
-- Mientras no haya chip de WhatsApp Business, los avisos viven aquí y el
-- cliente los ve en Mi cuenta. Cuando exista WhatsApp, channel pasa a
-- 'whatsapp' y la misma tabla sigue sirviendo.

create table if not exists public.ts_messages (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.ts_profiles(id) on delete cascade,
  order_id uuid references public.ts_orders(id) on delete cascade,
  kind text not null,
  title text not null,
  body text not null,
  action text,
  action_due_at timestamptz,
  action_result text,
  action_at timestamptz,
  channel text not null default 'web',
  dedupe_key text unique,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists ts_messages_user_idx on public.ts_messages (user_id, created_at desc);
create index if not exists ts_messages_order_idx on public.ts_messages (order_id);

alter table public.ts_messages enable row level security;

drop policy if exists ts_messages_read on public.ts_messages;
create policy ts_messages_read on public.ts_messages
  for select using (user_id = auth.uid() or ts_is_staff());

drop policy if exists ts_messages_mark on public.ts_messages;
create policy ts_messages_mark on public.ts_messages
  for update using (user_id = auth.uid()) with check (user_id = auth.uid());

-- ---------------------------------------------------------------------------
-- Responder un aviso. Todo se valida en el servidor:
--   · el mensaje debe ser del que responde
--   · no puede estar respondido ni vencido
--   · el pedido debe seguir vivo
-- ---------------------------------------------------------------------------
create or replace function public.ts_message_respond(p_message_id uuid, p_action text)
returns jsonb
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
declare
  v_uid uuid := auth.uid();
  v_msg ts_messages;
  v_estado ts_order_status;
  v_accion text := lower(trim(coalesce(p_action,'')));
  v_res jsonb;
begin
  if v_uid is null then raise exception 'Inicia sesión primero' using errcode = '28000'; end if;

  select * into v_msg from ts_messages where id = p_message_id and user_id = v_uid for update;
  if not found then
    raise exception 'Ese mensaje no es de tu cuenta' using errcode = '42501';
  end if;

  if v_msg.action is null then raise exception 'Ese mensaje no necesita respuesta'; end if;
  if v_msg.action_result is not null then raise exception 'Ya respondiste este mensaje'; end if;
  if v_msg.action_due_at is not null and v_msg.action_due_at < now() then
    raise exception 'El plazo para responder ya venció';
  end if;
  if v_accion not in ('llego','reagenda','cancela') then
    raise exception 'Respuesta no válida';
  end if;

  -- el estado es un enum: hay que declararlo como tal o el insert del evento falla
  select o.status into v_estado from ts_orders o where o.id = v_msg.order_id for update;
  if v_estado is null then raise exception 'Ese pedido ya no existe'; end if;
  if v_estado in ('entregado','cancelado','reembolsado') then
    update ts_messages set action_result = 'cerrado', action_at = now(),
           read_at = coalesce(read_at, now())
    where id = p_message_id;
    raise exception 'Ese pedido ya está cerrado';
  end if;
  if v_estado = 'en_ruta' and v_accion <> 'llego' then
    raise exception 'El pedido ya va en camino. Escribinos por WhatsApp para resolverlo.';
  end if;

  if v_accion = 'llego' then
    update ts_orders set pickup_confirmed_at = now(), updated_at = now()
    where id = v_msg.order_id;
    insert into ts_order_events (order_id, from_status, to_status, note, user_id)
    values (v_msg.order_id, v_estado, v_estado, 'El cliente confirmó que llegará', v_uid);

  elsif v_accion = 'cancela' then
    v_res := ts_my_cancel_order(v_msg.order_id, 'canceló desde el aviso del día de entrega');

  elsif v_accion = 'reagenda' then
    insert into ts_order_events (order_id, from_status, to_status, note, user_id)
    values (v_msg.order_id, v_estado, v_estado, 'El cliente pidió cambiar la fecha desde el aviso', v_uid);
  end if;

  update ts_messages
  set action_result = v_accion, action_at = now(), read_at = coalesce(read_at, now())
  where id = p_message_id;

  return jsonb_build_object('ok', true, 'respuesta', v_accion, 'cancelacion', v_res);
end $$;

create or replace function public.ts_my_messages()
returns jsonb
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
declare v_uid uuid := auth.uid();
begin
  if v_uid is null then raise exception 'Inicia sesión primero' using errcode = '28000'; end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', m.id, 'kind', m.kind, 'title', m.title, 'body', m.body,
      'order_id', m.order_id, 'order_code', o.code,
      'action', m.action, 'action_due_at', m.action_due_at,
      'action_result', m.action_result, 'action_at', m.action_at,
      'leido', m.read_at is not null, 'created_at', m.created_at,
      'vencida', (m.action is not null and m.action_result is null
                  and m.action_due_at is not null and m.action_due_at < now())
    ) order by m.created_at desc)
    from ts_messages m
    left join ts_orders o on o.id = m.order_id
    where m.user_id = v_uid
  ), '[]'::jsonb);
end $$;

create or replace function public.ts_message_mark_read(p_message_id uuid)
returns void
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
begin
  update ts_messages set read_at = coalesce(read_at, now())
  where id = p_message_id and user_id = auth.uid();
end $$;

-- ---------------------------------------------------------------------------
-- Emisión de los avisos del día de entrega (7:00 mañana / 12:00 tarde)
-- No emite para citas que ya empezaron: un aviso tarde no sirve de nada.
-- ---------------------------------------------------------------------------
create or replace function public.ts_send_day_confirmations(p_date date default null)
returns jsonb
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
declare
  v_local timestamp := now() at time zone 'America/El_Salvador';
  v_dia date := coalesce(p_date, v_local::date);
  v_hoy date := v_local::date;
  v_minutos int := 30;
  v_codigos text[] := '{}';
  v_r record;
begin
  if auth.uid() is not null and not ts_is_staff() then
    raise exception 'Solo el personal puede disparar los avisos' using errcode = '42501';
  end if;
  if v_dia < v_hoy then raise exception 'Ese día ya pasó'; end if;

  for v_r in
    select o.id, o.code, o.user_id, s.start_time, s.slot_date, p.name as punto
    from ts_orders o
    join ts_delivery_slots s on s.id = o.slot_id
    join ts_pickup_points p on p.id = o.pickup_point_id
    where s.slot_date = v_dia
      and o.status not in ('cancelado','reembolsado','entregado','pendiente_pago')
      and o.user_id is not null
      and (v_dia > v_hoy or s.start_time > v_local::time)
  loop
    insert into ts_messages (user_id, order_id, kind, title, body, action, action_due_at,
                             channel, dedupe_key)
    values (
      v_r.user_id, v_r.id, 'confirmar_entrega',
      '¿Venís hoy por tu pedido?',
      'Tu pedido ' || v_r.code || ' te espera hoy a las ' || to_char(v_r.start_time,'HH24:MI') ||
        ' en ' || v_r.punto || '. Confirmá que vas a llegar. Si no respondés en ' || v_minutos ||
        ' minutos, el transportista te va a llamar.',
      'confirmar_entrega',
      now() + (v_minutos || ' minutes')::interval,
      'web',
      'conf-' || v_r.id || '-' || v_dia
    )
    on conflict (dedupe_key) do nothing;

    if found then v_codigos := array_append(v_codigos, v_r.code); end if;
  end loop;

  return jsonb_build_object('dia', v_dia,
                            'avisos_creados', coalesce(array_length(v_codigos,1),0),
                            'pedidos', to_jsonb(v_codigos));
end $$;

-- Marca sin_respuesta cuando pasa el plazo. NO cancela: el transportista
-- todavía puede llamar, y esa decisión es del panel.
create or replace function public.ts_expire_confirmations()
returns jsonb
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
declare v_n int := 0;
begin
  if auth.uid() is not null and not ts_is_staff() then
    raise exception 'Solo el personal' using errcode = '42501';
  end if;

  update ts_messages
  set action_result = 'sin_respuesta', action_at = now()
  where action = 'confirmar_entrega'
    and action_result is null
    and action_due_at is not null
    and action_due_at < now();
  get diagnostics v_n = row_count;

  return jsonb_build_object('vencidas_sin_respuesta', v_n);
end $$;

create or replace function public.ts_notify(
  p_user_id uuid, p_order_id uuid, p_kind text, p_title text, p_body text,
  p_action text default null, p_dedupe text default null
) returns uuid
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
declare v_id uuid;
begin
  insert into ts_messages (user_id, order_id, kind, title, body, action, dedupe_key)
  values (p_user_id, p_order_id, p_kind, p_title, p_body, p_action, p_dedupe)
  on conflict (dedupe_key) do nothing
  returning id into v_id;
  return v_id;
end $$;

grant execute on function public.ts_my_messages() to authenticated;
grant execute on function public.ts_message_respond(uuid, text) to authenticated;
grant execute on function public.ts_message_mark_read(uuid) to authenticated;
grant execute on function public.ts_send_day_confirmations(date) to authenticated;
grant execute on function public.ts_expire_confirmations() to authenticated;
