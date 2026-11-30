-- ============================================================
-- 009 — Integración C807 (Xpress): envíos, guías y eventos
-- Aditiva y reversible. No borra ni renombra nada existente.
-- ============================================================

-- ---------- 1. método de entrega + cobro contra entrega ----------
alter table ts_orders add column if not exists delivery_method text;
alter table ts_orders add column if not exists cod_amount numeric(10,2);

update ts_orders
   set delivery_method = case when fulfillment = 'retiro' then 'retiro' else 'propio' end
 where delivery_method is null;

alter table ts_orders alter column delivery_method set default 'propio';

do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'ts_orders_delivery_method_chk'
  ) then
    alter table ts_orders
      add constraint ts_orders_delivery_method_chk
      check (delivery_method in ('retiro','propio','c807'));
  end if;
end $$;

-- ---------- 2. catálogos C807 (caché local) ----------
create table if not exists ts_c807_departments (
  id int primary key,
  nombre text not null,
  codigo text,
  synced_at timestamptz not null default now()
);

create table if not exists ts_c807_municipalities (
  id int primary key,
  department_id int not null references ts_c807_departments(id) on delete cascade,
  nombre text not null,
  synced_at timestamptz not null default now()
);
create index if not exists ts_c807_muni_dept_idx on ts_c807_municipalities(department_id);

create table if not exists ts_c807_agencies (
  id int primary key,
  nombre text,
  direccion text,
  latitud numeric(10,6),
  longitud numeric(10,6),
  hora_apertura time,
  hora_cierre time,
  synced_at timestamptz not null default now()
);

-- ---------- 3. envíos (una fila por guía) ----------
create table if not exists ts_shipments (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references ts_orders(id) on delete cascade,
  carrier text not null default 'c807' check (carrier in ('propio','c807')),
  guia text,
  solicitud text,
  tracking_url text,
  status_code text,
  status_label text,
  reason_code text,
  eta_min timestamptz,
  eta_max timestamptz,
  servicio text not null default 'SER',
  tipo_entrega text not null default 'NRML',
  peso numeric(8,2),
  unidad_medida text default 'LB',
  cod_amount numeric(10,2),
  dept_id int,
  muni_id int,
  destinatario text,
  direccion text,
  telefono text,
  label_path text,
  pod jsonb,
  raw jsonb,
  created_by uuid,
  created_at timestamptz not null default now(),
  last_event_at timestamptz,
  delivered_at timestamptz
);

create unique index if not exists ts_shipments_guia_uidx on ts_shipments(guia) where guia is not null;
create index if not exists ts_shipments_order_idx on ts_shipments(order_id);
create index if not exists ts_shipments_status_idx on ts_shipments(status_code);

-- ---------- 4. historial de estados (idempotente) ----------
create table if not exists ts_shipment_events (
  id bigserial primary key,
  shipment_id uuid not null references ts_shipments(id) on delete cascade,
  codigo text,
  estatus text,
  fecha timestamptz,
  observaciones text,
  lat numeric(10,6),
  lon numeric(10,6),
  pod jsonb,
  source text not null default 'webhook' check (source in ('webhook','sync','poll','manual')),
  created_at timestamptz not null default now()
);

create unique index if not exists ts_shipment_events_uidx
  on ts_shipment_events(shipment_id, coalesce(codigo,''), coalesce(fecha, 'epoch'::timestamptz));
create index if not exists ts_shipment_events_ship_idx on ts_shipment_events(shipment_id);

-- ---------- 5. RLS ----------
alter table ts_shipments        enable row level security;
alter table ts_shipment_events  enable row level security;
alter table ts_c807_departments enable row level security;
alter table ts_c807_municipalities enable row level security;
alter table ts_c807_agencies    enable row level security;

drop policy if exists ts_shipments_read on ts_shipments;
create policy ts_shipments_read on ts_shipments for select using (
  ts_is_staff() or exists (select 1 from ts_orders o where o.id = order_id and o.user_id = auth.uid())
);
drop policy if exists ts_shipments_write on ts_shipments;
create policy ts_shipments_write on ts_shipments for all using (ts_is_staff()) with check (ts_is_staff());

drop policy if exists ts_ship_events_read on ts_shipment_events;
create policy ts_ship_events_read on ts_shipment_events for select using (
  ts_is_staff() or exists (
    select 1 from ts_shipments s join ts_orders o on o.id = s.order_id
     where s.id = shipment_id and o.user_id = auth.uid()
  )
);

drop policy if exists ts_c807_dept_read on ts_c807_departments;
create policy ts_c807_dept_read on ts_c807_departments for select using (true);
drop policy if exists ts_c807_muni_read on ts_c807_municipalities;
create policy ts_c807_muni_read on ts_c807_municipalities for select using (true);
drop policy if exists ts_c807_agencia_read on ts_c807_agencies;
create policy ts_c807_agencia_read on ts_c807_agencies for select using (true);

-- ---------- 6. registrar guía (llamada por la Edge Function) ----------
create or replace function ts_ship_register(
  p_order_id uuid,
  p_guia text,
  p_solicitud text default null,
  p_tracking_url text default null,
  p_eta_min timestamptz default null,
  p_eta_max timestamptz default null,
  p_servicio text default 'SER',
  p_tipo_entrega text default 'NRML',
  p_peso numeric default null,
  p_unidad text default 'LB',
  p_cod numeric default 0,
  p_dept_id int default null,
  p_muni_id int default null,
  p_destinatario text default null,
  p_direccion text default null,
  p_telefono text default null,
  p_label_path text default null,
  p_raw jsonb default '{}'::jsonb
) returns ts_shipments
language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_order ts_orders;
  v_ship ts_shipments;
  v_uid uuid := auth.uid();
begin
  if current_setting('role', true) is distinct from 'service_role' and not ts_is_staff() then
    raise exception 'No autorizado para registrar guías' using errcode = '42501';
  end if;

  select * into v_order from ts_orders where id = p_order_id for update;
  if not found then
    raise exception 'Pedido no encontrado';
  end if;
  if v_order.fulfillment <> 'envio' then
    raise exception 'Un pedido de retiro en tienda no lleva guía';
  end if;
  if v_order.status in ('cancelado','reembolsado') then
    raise exception 'El pedido está % y no se puede enviar', v_order.status;
  end if;

  insert into ts_shipments (
    order_id, carrier, guia, solicitud, tracking_url, status_code, status_label,
    eta_min, eta_max, servicio, tipo_entrega, peso, unidad_medida, cod_amount,
    dept_id, muni_id, destinatario, direccion, telefono, label_path, raw,
    created_by, last_event_at
  ) values (
    p_order_id, 'c807', p_guia, p_solicitud, p_tracking_url, '10', 'Ingresado al sistema',
    p_eta_min, p_eta_max, p_servicio, p_tipo_entrega, p_peso, p_unidad, greatest(coalesce(p_cod,0),0),
    p_dept_id, p_muni_id, p_destinatario, p_direccion, p_telefono, p_label_path, coalesce(p_raw,'{}'::jsonb),
    v_uid, now()
  )
  on conflict (guia) where guia is not null do update
    set solicitud = excluded.solicitud,
        tracking_url = excluded.tracking_url,
        eta_min = excluded.eta_min,
        eta_max = excluded.eta_max,
        label_path = coalesce(excluded.label_path, ts_shipments.label_path),
        raw = excluded.raw
  returning * into v_ship;

  update ts_orders
     set delivery_method = 'c807',
         cod_amount = case when coalesce(p_cod,0) > 0 then p_cod else cod_amount end,
         status = case when status in ('pagado','en_preparacion') then 'listo' else status end,
         ready_at = coalesce(ready_at, now())
   where id = p_order_id;

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (p_order_id, v_order.status, case when v_order.status in ('pagado','en_preparacion') then 'listo' else v_order.status end,
          'Guía C807 ' || p_guia || ' generada', v_uid);

  return v_ship;
end $$;

revoke all on function ts_ship_register(uuid,text,text,text,timestamptz,timestamptz,text,text,numeric,text,numeric,int,int,text,text,text,text,jsonb) from public, anon, authenticated;
grant execute on function ts_ship_register(uuid,text,text,text,timestamptz,timestamptz,text,text,numeric,text,numeric,int,int,text,text,text,text,jsonb) to service_role;

-- ---------- 7. aplicar evento de estado (webhook / sync) ----------
create or replace function ts_ship_apply_event(
  p_guia text,
  p_codigo text,
  p_estatus text default null,
  p_fecha timestamptz default null,
  p_observaciones text default null,
  p_lat numeric default null,
  p_lon numeric default null,
  p_pod jsonb default null,
  p_source text default 'webhook'
) returns text
language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_ship ts_shipments;
  v_order ts_orders;
  v_nuevo text;
  v_filas int;
begin
  if current_setting('role', true) is distinct from 'service_role' and not ts_is_staff() then
    raise exception 'No autorizado' using errcode = '42501';
  end if;

  select * into v_ship from ts_shipments where guia = p_guia for update;
  if not found then
    -- Una guía desconocida no se procesa nunca: evita que un token filtrado
    -- marque pedidos arbitrarios como entregados.
    return 'ignorado: guía desconocida';
  end if;

  -- Idempotencia cuando el evento no trae fecha (el webhook sí la trae; la
  -- sincronización también). Sin esto, un reintento sin fecha se duplicaría
  -- porque now() cambia en cada llamada.
  if p_fecha is null and exists (
    select 1 from ts_shipment_events
     where shipment_id = v_ship.id
       and codigo = p_codigo
       and estatus is not distinct from p_estatus
  ) then
    return 'duplicado';
  end if;

  insert into ts_shipment_events (shipment_id, codigo, estatus, fecha, observaciones, lat, lon, pod, source)
  values (v_ship.id, p_codigo, p_estatus, coalesce(p_fecha, now()), p_observaciones, p_lat, p_lon, p_pod, p_source)
  on conflict do nothing;
  get diagnostics v_filas = row_count;
  if v_filas = 0 then
    return 'duplicado';
  end if;

  select * into v_order from ts_orders where id = v_ship.order_id for update;

  -- El estado de la guía no retrocede: si ya se entregó, un evento posterior
  -- (una incidencia, un reintento) se registra en el historial pero no borra
  -- la entrega.
  if v_ship.status_code is distinct from '15' or p_codigo = '15' then
    update ts_shipments
       set status_code = coalesce(p_codigo, status_code),
           status_label = coalesce(p_estatus, status_label),
           reason_code = case when p_codigo = '16' then split_part(coalesce(p_observaciones,''), ' ', 1) else reason_code end,
           pod = coalesce(p_pod, pod),
           last_event_at = coalesce(p_fecha, now()),
           delivered_at = case when p_codigo = '15' then coalesce(p_fecha, now()) else delivered_at end
     where id = v_ship.id;
  else
    update ts_shipments set last_event_at = coalesce(p_fecha, now()) where id = v_ship.id;
  end if;

  v_nuevo := case p_codigo
    when '10' then 'listo'
    when '11' then 'en_ruta'
    when '14' then 'en_ruta'
    when '15' then 'entregado'
    when '16' then null      -- incidencia: no cambia el estado del pedido
    else null
  end;

  if p_codigo = '15' then
    -- Cobro contra entrega: el dinero se recibe en la puerta, ahí se confirma.
    -- Cualquier fallo se anota y NO se propaga: si devolviéramos error, C807
    -- reintentaría el mismo evento indefinidamente.
    if coalesce(v_ship.cod_amount, 0) > 0 then
      begin
        if v_order.status = 'pendiente_pago' then
          perform ts_confirm_payment(v_order.id, 'contra_entrega', p_guia);
        else
          insert into ts_payments (order_id, provider, status, amount, reference, raw)
          values (v_order.id, 'contra_entrega', 'aprobado', v_ship.cod_amount, p_guia,
                  jsonb_build_object('guia', p_guia, 'cobrado_en_entrega', true));
          update ts_orders set paid_at = coalesce(paid_at, now()) where id = v_order.id;
        end if;
      exception when others then
        insert into ts_order_events (order_id, from_status, to_status, note)
        values (v_order.id, v_order.status, v_order.status,
                'Cobro contra entrega con problema: ' || sqlerrm);
      end;
      select * into v_order from ts_orders where id = v_ship.order_id;
    end if;
    update ts_orders set status = 'entregado', delivered_at = coalesce(p_fecha, now())
      where id = v_order.id;
  elsif v_nuevo is not null and v_order.status not in ('entregado','cancelado','reembolsado','no_show') then
    update ts_orders set status = v_nuevo::ts_order_status where id = v_order.id;
  end if;

  if p_codigo = '16' then
    insert into ts_order_events (order_id, from_status, to_status, note)
    values (v_order.id, v_order.status, v_order.status,
            'Incidencia C807: ' || coalesce(p_estatus,'') || coalesce(' (' || p_observaciones || ')',''));
  else
    insert into ts_order_events (order_id, from_status, to_status, note)
    values (v_order.id, v_order.status, coalesce(v_nuevo::ts_order_status, v_order.status),
            'C807: ' || coalesce(p_estatus, p_codigo));
  end if;

  return 'ok';
end $$;

revoke all on function ts_ship_apply_event(text,text,text,timestamptz,text,numeric,numeric,jsonb,text) from public, anon, authenticated;
grant execute on function ts_ship_apply_event(text,text,text,timestamptz,text,numeric,numeric,jsonb,text) to service_role;

-- ---------- 8. consulta para el panel ----------
create or replace function ts_ship_for_order(p_order_id uuid)
returns jsonb language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', s.id, 'guia', s.guia, 'solicitud', s.solicitud, 'tracking_url', s.tracking_url,
    'status_code', s.status_code, 'status_label', s.status_label, 'reason_code', s.reason_code,
    'servicio', s.servicio, 'tipo_entrega', s.tipo_entrega, 'peso', s.peso,
    'cod_amount', s.cod_amount, 'label_path', s.label_path, 'pod', s.pod,
    'eta_min', s.eta_min, 'eta_max', s.eta_max, 'created_at', s.created_at
  ) order by s.created_at desc), '[]'::jsonb)
  from ts_shipments s
  where s.order_id = p_order_id
    and (current_setting('role', true) = 'service_role'
         or ts_is_staff()
         or exists (select 1 from ts_orders o where o.id = s.order_id and o.user_id = auth.uid()))
$$;

grant execute on function ts_ship_for_order(uuid) to authenticated, service_role;
