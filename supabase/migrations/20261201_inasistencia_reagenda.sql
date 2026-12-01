-- 2026-12-01 · Inasistencia: aviso de reagenda obligatoria (24 horas)
--
-- Cuando el cliente no llega a su cita, el panel marca la inasistencia
-- (ts_mark_no_show). Desde ese momento:
--   · recibe un aviso en la bandeja con plazo de 24 horas
--   · solo puede elegir un día nuevo, no confirmar llegada
--   · ese cambio NO consume su cambio voluntario (uno por pedido)
--   · solo puede elegir entre los dos días de entrega siguientes

-- ---------------------------------------------------------------------------
-- 1. Marcar inasistencia: además del WhatsApp simulado, deja el aviso en la bandeja
-- ---------------------------------------------------------------------------
create or replace function public.ts_mark_no_show(p_order_id uuid)
returns ts_orders
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
declare
  v_order ts_orders;
  v_antes ts_order_status;
  v_body text;
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal marca inasistencias' using errcode = '42501';
  end if;

  select * into v_order from ts_orders where id = p_order_id for update;
  if not found then raise exception 'Pedido no encontrado'; end if;
  if v_order.status not in ('pagado','en_preparacion','listo','en_ruta') then
    raise exception 'Ese pedido no está pendiente de entrega';
  end if;
  v_antes := v_order.status;

  update ts_orders set status = 'no_show', no_show_count = no_show_count + 1, updated_at = now()
   where id = p_order_id returning * into v_order;

  -- el evento guarda el estado ANTERIOR, no el nuevo
  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (p_order_id, v_antes, 'no_show', 'Cliente no se presentó', auth.uid());

  v_body := 'Lamentamos que no pudieras llegar, ' || coalesce(v_order.customer_name,'') ||
            '. Puedes reagendar tu paquete aquí: ' || v_order.code;
  insert into ts_outbound_messages (user_id, order_id, channel, template, phone, body, status)
  values (v_order.user_id, v_order.id, 'whatsapp', 'no_show_reagendar',
          v_order.customer_phone, v_body, 'simulado');

  if v_order.user_id is not null then
    insert into ts_messages (user_id, order_id, kind, title, body, action, action_due_at,
                             channel, dedupe_key)
    values (
      v_order.user_id, v_order.id, 'reagenda_obligatoria',
      'No llegaste a tu cita',
      'Tu pedido ' || v_order.code || ' quedó sin entregar. Elegí un nuevo día de entrega: tenés 24 horas. ' ||
      'Podés tomar cualquier miércoles o sábado que tenga cupo libre, en la hora y el punto que quieras. ' ||
      'Si no elegís, el pedido se cancela y se devuelve el dinero.',
      'reagenda_obligatoria',
      now() + interval '24 hours',
      'web',
      'noshow-' || v_order.id || '-' || coalesce(v_order.no_show_count, 0)
    )
    on conflict (dedupe_key) do nothing;
  end if;

  return v_order;
end $$;

-- ---------------------------------------------------------------------------
-- 2. Reagendar: la de inasistencia no consume el cambio voluntario y respeta las 24 h
-- ---------------------------------------------------------------------------
create or replace function public.ts_my_reschedule_order(
  p_order_id uuid, p_slot_id uuid, p_reason text
) returns jsonb
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
declare
  v_uid uuid := auth.uid();
  v_order ts_orders;
  v_slot ts_delivery_slots;
  v_motivo text := nullif(trim(coalesce(p_reason,'')),'');
  v_antes text;
  v_limite timestamptz;
begin
  if v_uid is null then raise exception 'Inicia sesión primero' using errcode = '28000'; end if;

  select * into v_order from ts_orders where id = p_order_id and user_id = v_uid for update;
  if not found then
    raise exception 'Ese pedido no es de tu cuenta' using errcode = '42501';
  end if;
  if v_order.status in ('entregado','cancelado','reembolsado') then
    raise exception 'Ese pedido ya está cerrado';
  end if;
  if v_order.status = 'en_ruta' then
    raise exception 'El pedido ya va en camino. Escribinos por WhatsApp para resolverlo.';
  end if;

  if v_order.status <> 'no_show' then
    if coalesce(v_order.voluntary_reschedules,0) >= 1 then
      raise exception 'Ya usaste tu cambio de fecha para este pedido. Si tenés un problema, escribinos por WhatsApp.';
    end if;
  else
    select m.action_due_at into v_limite
    from ts_messages m
    where m.order_id = p_order_id and m.action = 'reagenda_obligatoria'
    order by m.created_at desc limit 1;
    if v_limite is not null and v_limite < now() then
      raise exception 'Se venció el plazo de 24 horas para reagendar. Escribinos por WhatsApp.';
    end if;
  end if;

  if v_motivo is null or length(v_motivo) < 4 then
    raise exception 'Contanos por qué necesitás cambiar la fecha';
  end if;
  if length(v_motivo) > 300 then
    raise exception 'El motivo es demasiado largo';
  end if;

  select * into v_slot from ts_delivery_slots where id = p_slot_id;
  if not found then raise exception 'Esa franja no existe'; end if;

  v_antes := case when v_order.slot_id is null then 'sin cita'
                  else (select to_char(s.start_time,'HH24:MI') || ' del ' || to_char(s.slot_date,'DD/MM')
                        from ts_delivery_slots s where s.id = v_order.slot_id) end;

  perform ts_book_slot(p_order_id, p_slot_id, null, null);

  update ts_orders
  set voluntary_reschedules = case when v_order.status = 'no_show'
                                   then coalesce(voluntary_reschedules,0)
                                   else coalesce(voluntary_reschedules,0) + 1 end,
      reschedule_reason = v_motivo,
      updated_at = now()
  where id = p_order_id;

  if v_order.status = 'no_show' then
    update ts_messages
    set action_result = 'reagenda', action_at = now(), read_at = coalesce(read_at, now())
    where order_id = p_order_id and action = 'reagenda_obligatoria' and action_result is null;
  end if;

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (p_order_id, v_order.status, v_order.status,
          'Reagendado por el cliente: ' || v_antes || ' → ' ||
          to_char(v_slot.start_time,'HH24:MI') || ' del ' || to_char(v_slot.slot_date,'DD/MM') ||
          ' · Motivo: ' || v_motivo, v_uid);

  return jsonb_build_object(
    'ok', true, 'code', v_order.code,
    'nueva_fecha', v_slot.slot_date,
    'nueva_hora', to_char(v_slot.start_time,'HH24:MI'),
    'punto', (select name from ts_pickup_points where id = v_slot.point_id),
    'reagendas_usadas', (select voluntary_reschedules from ts_orders where id = p_order_id)
  );
end $$;

-- ---------------------------------------------------------------------------
-- 3. Respuestas de la bandeja: el aviso de inasistencia solo acepta 'reagenda'
--    y la confirmación de llegada guarda por dónde vino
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

  if v_msg.action = 'reagenda_obligatoria' then
    if v_accion <> 'reagenda' then
      raise exception 'Este aviso solo sirve para elegir un nuevo día de entrega';
    end if;
  elsif v_accion not in ('llego','reagenda','cancela') then
    raise exception 'Respuesta no válida';
  end if;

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
    if v_msg.action = 'reagenda_obligatoria' then
      raise exception 'Este aviso es para elegir un nuevo día, no para confirmar llegada';
    end if;
    update ts_orders set pickup_confirmed_at = now(), pickup_confirm_channel = 'cliente', updated_at = now()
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
