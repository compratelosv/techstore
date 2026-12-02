-- ============================================================================
-- Chat interno (áreas) y chat con clientes (por pedido), en tiempo real.
-- Fecha: 2026-12-02
-- Requiere: ts_profiles, ts_orders, ts_is_staff(), ts_is_admin()
-- Notas: el cliente NO ve canales de área; el transportista solo el suyo.
--        Los mensajes no se borran: se marca deleted_at (queda el rastro).
-- ============================================================================

create type ts_conv_kind as enum ('area', 'directo', 'pedido');

create table ts_conversations (
  id uuid primary key default gen_random_uuid(),
  kind ts_conv_kind not null,
  title text not null,
  area text,                                    -- gerencia | bodega | transporte | ventas
  order_id uuid references ts_orders(id) on delete cascade,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  last_message_at timestamptz not null default now(),
  archived_at timestamptz
);

create table ts_conversation_members (
  conversation_id uuid not null references ts_conversations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  member_role text not null default 'miembro',
  last_read_at timestamptz not null default '1970-01-01 00:00:00+00',
  joined_at timestamptz not null default now(),
  primary key (conversation_id, user_id)
);

create table ts_chat_messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references ts_conversations(id) on delete cascade,
  author_id uuid references auth.users(id),
  body text,
  kind text not null default 'texto',           -- texto | foto | sistema
  attachment_path text,
  reply_to uuid references ts_chat_messages(id),
  created_at timestamptz not null default now(),
  edited_at timestamptz,
  deleted_at timestamptz,
  constraint ts_chat_con_contenido check (
    deleted_at is not null or coalesce(btrim(body), '') <> '' or attachment_path is not null
  )
);

create index ts_chat_conv_idx on ts_chat_messages (conversation_id, created_at desc);
create unique index ts_conv_area_uidx on ts_conversations (area) where kind = 'area';
create unique index ts_conv_pedido_uidx on ts_conversations (order_id) where kind = 'pedido';

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------
create or replace function ts_is_member(p_conv uuid) returns boolean
language sql stable security definer set search_path = 'public', 'pg_temp' as $$
  select exists (select 1 from ts_conversation_members m
                  where m.conversation_id = p_conv and m.user_id = auth.uid());
$$;

create or replace function ts_chat_area_for_role(p_role text) returns text
language sql immutable as $$
  select case p_role
    when 'admin' then 'gerencia'
    when 'operador' then 'bodega'
    when 'transportista' then 'transporte'
    when 'cajero' then 'ventas'
    when 'vendedor' then 'ventas'
    else null end;
$$;

-- ---------------------------------------------------------------------------
-- RLS
-- ---------------------------------------------------------------------------
alter table ts_conversations enable row level security;
alter table ts_conversation_members enable row level security;
alter table ts_chat_messages enable row level security;

create policy ts_conv_read on ts_conversations for select
  using (ts_is_member(id) or ts_is_admin());
create policy ts_conv_write on ts_conversations for update
  using (ts_is_member(id) and ts_is_staff());
create policy ts_conv_new on ts_conversations for insert
  with check (ts_is_staff());

create policy ts_mem_read on ts_conversation_members for select
  using (ts_is_member(conversation_id) or ts_is_admin());

create policy ts_msg_read on ts_chat_messages for select
  using (ts_is_member(conversation_id));
create policy ts_msg_new on ts_chat_messages for insert
  with check (ts_is_member(conversation_id) and author_id = auth.uid());
create policy ts_msg_edit on ts_chat_messages for update
  using (author_id = auth.uid() and created_at > now() - interval '15 minutes');

-- ---------------------------------------------------------------------------
-- RPCs
-- ---------------------------------------------------------------------------
create or replace function ts_chat_list() returns jsonb
language sql stable security definer set search_path = 'public', 'pg_temp' as $$
  select coalesce(jsonb_agg(x order by x->>'last_message_at' desc), '[]'::jsonb) from (
    select jsonb_build_object(
      'id', c.id, 'kind', c.kind, 'title', c.title, 'area', c.area, 'order_id', c.order_id,
      'last_message_at', c.last_message_at,
      'unread', (select count(*) from ts_chat_messages m
                  where m.conversation_id = c.id and m.deleted_at is null
                    and m.created_at > mem.last_read_at
                    and m.author_id is distinct from auth.uid()),
      'last', (select jsonb_build_object('body', m.body, 'kind', m.kind, 'at', m.created_at,
                                         'author', (select p.full_name from ts_profiles p where p.id = m.author_id))
                 from ts_chat_messages m
                where m.conversation_id = c.id and m.deleted_at is null
                order by m.created_at desc limit 1)
    ) as x
    from ts_conversations c
    join ts_conversation_members mem on mem.conversation_id = c.id and mem.user_id = auth.uid()
    where c.archived_at is null
  ) s;
$$;

-- crea los canales de área que falten y mete al usuario en el que le toca.
-- si es cliente, abre una conversación por cada pedido suyo reciente.
create or replace function ts_chat_bootstrap() returns jsonb
language plpgsql security definer set search_path = 'public', 'pg_temp' as $f$
declare v_role text; v_area text; v_id uuid; r record;
begin
  if auth.uid() is null then raise exception 'Hay que iniciar sesión' using errcode = '42501'; end if;

  insert into ts_conversations (kind, title, area)
  select 'area', initcap(a), a from unnest(array['gerencia','bodega','transporte','ventas']) a
  on conflict do nothing;

  select role into v_role from ts_profiles where id = auth.uid();
  v_area := ts_chat_area_for_role(v_role);

  for v_id in select id from ts_conversations
               where kind = 'area' and (area = v_area or v_role = 'admin')
  loop
    insert into ts_conversation_members (conversation_id, user_id) values (v_id, auth.uid())
    on conflict do nothing;
  end loop;

  if v_role = 'cliente' then
    for r in select id, code, courier_id from ts_orders
              where user_id = auth.uid() and status not in ('cancelado','reembolsado')
              order by code desc limit 5
    loop
      insert into ts_conversations (kind, title, order_id, created_by)
      values ('pedido', 'Pedido ' || r.code, r.id, auth.uid()) on conflict do nothing;
      select id into v_id from ts_conversations where kind = 'pedido' and order_id = r.id;
      insert into ts_conversation_members (conversation_id, user_id) values (v_id, auth.uid())
      on conflict do nothing;
      if r.courier_id is not null then
        insert into ts_conversation_members (conversation_id, user_id) values (v_id, r.courier_id)
        on conflict do nothing;
      end if;
    end loop;
  end if;

  return ts_chat_list();
end $f$;

create or replace function ts_chat_send(p_conv uuid, p_body text default null, p_kind text default 'texto',
                                        p_path text default null, p_reply uuid default null)
returns jsonb language plpgsql security definer set search_path = 'public', 'pg_temp' as $f$
declare v_m ts_chat_messages;
begin
  if auth.uid() is null then raise exception 'Hay que iniciar sesión' using errcode = '42501'; end if;
  if not ts_is_member(p_conv) then raise exception 'No participás de esa conversación' using errcode = '42501'; end if;
  if coalesce(btrim(p_body), '') = '' and p_path is null then raise exception 'El mensaje está vacío'; end if;
  if length(coalesce(p_body, '')) > 4000 then raise exception 'Mensaje demasiado largo (máx 4000)'; end if;

  insert into ts_chat_messages (conversation_id, author_id, body, kind, attachment_path, reply_to)
  values (p_conv, auth.uid(), nullif(btrim(p_body), ''), coalesce(p_kind, 'texto'), p_path, p_reply)
  returning * into v_m;

  update ts_conversations set last_message_at = v_m.created_at where id = p_conv;
  update ts_conversation_members set last_read_at = v_m.created_at
   where conversation_id = p_conv and user_id = auth.uid();

  return jsonb_build_object('id', v_m.id, 'conversation_id', p_conv, 'body', v_m.body,
    'kind', v_m.kind, 'attachment_path', v_m.attachment_path, 'reply_to', v_m.reply_to,
    'created_at', v_m.created_at, 'author_id', v_m.author_id,
    'author', (select full_name from ts_profiles where id = auth.uid()));
end $f$;

create or replace function ts_chat_messages(p_conv uuid, p_before timestamptz default null, p_limit int default 60)
returns jsonb language plpgsql security definer set search_path = 'public', 'pg_temp' as $f$
begin
  if not ts_is_member(p_conv) then raise exception 'No participás de esa conversación' using errcode = '42501'; end if;
  return coalesce((
    select jsonb_agg(t order by t->>'created_at')
    from (
      select jsonb_build_object('id', m.id, 'body', m.body, 'kind', m.kind,
               'attachment_path', m.attachment_path, 'reply_to', m.reply_to,
               'created_at', m.created_at, 'author_id', m.author_id, 'deleted_at', m.deleted_at,
               'author', p.full_name, 'rol', p.role) as t
      from ts_chat_messages m
      left join ts_profiles p on p.id = m.author_id
      where m.conversation_id = p_conv
        and (p_before is null or m.created_at < p_before)
      order by m.created_at desc limit least(coalesce(p_limit, 60), 200)
    ) s
  ), '[]'::jsonb);
end $f$;

create or replace function ts_chat_read(p_conv uuid) returns void
language sql security definer set search_path = 'public', 'pg_temp' as $$
  update ts_conversation_members set last_read_at = now()
   where conversation_id = p_conv and user_id = auth.uid();
$$;

create or replace function ts_chat_open_order(p_order uuid) returns uuid
language plpgsql security definer set search_path = 'public', 'pg_temp' as $f$
declare v_ord ts_orders; v_id uuid;
begin
  select * into v_ord from ts_orders where id = p_order;
  if not found then raise exception 'Pedido no encontrado'; end if;
  if not (ts_is_staff() or v_ord.user_id = auth.uid() or v_ord.courier_id = auth.uid()) then
    raise exception 'No autorizado' using errcode = '42501';
  end if;

  select id into v_id from ts_conversations where kind = 'pedido' and order_id = p_order;
  if v_id is null then
    insert into ts_conversations (kind, title, order_id, created_by)
    values ('pedido', 'Pedido ' || v_ord.code, p_order, auth.uid()) returning id into v_id;
  end if;

  if v_ord.user_id is not null then
    insert into ts_conversation_members (conversation_id, user_id) values (v_id, v_ord.user_id)
    on conflict do nothing;
  end if;
  if v_ord.courier_id is not null then
    insert into ts_conversation_members (conversation_id, user_id) values (v_id, v_ord.courier_id)
    on conflict do nothing;
  end if;
  insert into ts_conversation_members (conversation_id, user_id) values (v_id, auth.uid())
  on conflict do nothing;

  return v_id;
end $f$;

-- ---------------------------------------------------------------------------
-- Permisos y tiempo real
-- ---------------------------------------------------------------------------
grant execute on function ts_chat_list(), ts_chat_bootstrap(), ts_chat_read(uuid) to authenticated;
grant execute on function ts_chat_send(uuid, text, text, text, uuid) to authenticated;
grant execute on function ts_chat_messages(uuid, timestamptz, int) to authenticated;
grant execute on function ts_chat_open_order(uuid) to authenticated;

alter publication supabase_realtime add table ts_chat_messages;
alter publication supabase_realtime add table ts_conversations;
alter publication supabase_realtime add table ts_conversation_members;

-- ============================================================================
-- Parte 2 — adjuntos (fotos) y chats directos entre personas
-- ============================================================================

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('chat', 'chat', false, 8388608,
        array['image/jpeg','image/png','image/webp','image/heic','image/heif'])
on conflict (id) do update
  set public = false, file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- la carpeta es el id de la conversación; solo sus miembros entran
create or replace function ts_chat_folder_conv(p_name text) returns uuid
language sql immutable as $$
  select case when (storage.foldername(p_name))[1] ~ '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}'
              then ((storage.foldername(p_name))[1])::uuid else null end;
$$;

drop policy if exists chat_obj_read on storage.objects;
drop policy if exists chat_obj_write on storage.objects;
drop policy if exists chat_obj_del on storage.objects;

create policy chat_obj_read on storage.objects for select
  using (bucket_id = 'chat' and ts_is_member(ts_chat_folder_conv(name)));
create policy chat_obj_write on storage.objects for insert
  with check (bucket_id = 'chat' and ts_is_member(ts_chat_folder_conv(name)));
create policy chat_obj_del on storage.objects for delete
  using (bucket_id = 'chat' and owner = auth.uid());

-- una sola conversación directa por pareja (clave determinista)
alter table ts_conversations add column if not exists dm_key text;
create unique index if not exists ts_conv_dm_uidx on ts_conversations (dm_key) where kind = 'directo';

create or replace function ts_chat_open_direct(p_user uuid) returns uuid
language plpgsql security definer set search_path = 'public','pg_temp' as $f$
declare v_id uuid; v_me uuid := auth.uid(); v_titulo text; v_key text;
begin
  if v_me is null then raise exception 'Hay que iniciar sesión' using errcode='42501'; end if;
  if p_user = v_me then raise exception 'No podés escribirte a vos mismo'; end if;
  if not ts_is_staff() then raise exception 'Solo el personal abre chats directos' using errcode='42501'; end if;
  if not exists (select 1 from ts_profiles where id = p_user) then raise exception 'Esa persona no existe'; end if;

  v_key := least(v_me::text, p_user::text) || ':' || greatest(v_me::text, p_user::text);

  select id into v_id from ts_conversations where kind = 'directo' and dm_key = v_key;

  if v_id is null then
    select string_agg(full_name, ' · ' order by full_name) into v_titulo
      from ts_profiles where id in (v_me, p_user);
    insert into ts_conversations (kind, title, created_by, dm_key)
    values ('directo', coalesce(v_titulo, 'Directo'), v_me, v_key)
    on conflict do nothing
    returning id into v_id;
    if v_id is null then
      select id into v_id from ts_conversations where kind = 'directo' and dm_key = v_key;
    end if;
  end if;

  insert into ts_conversation_members (conversation_id, user_id)
  values (v_id, v_me), (v_id, p_user) on conflict do nothing;

  return v_id;
end $f$;

create or replace function ts_chat_contactos() returns jsonb
language sql stable security definer set search_path = 'public','pg_temp' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', id, 'nombre', full_name, 'rol', role)
         order by full_name), '[]'::jsonb)
  from ts_profiles
  where id <> auth.uid()
    and role in ('admin','operador','cajero','vendedor','transportista');
$$;

grant execute on function ts_chat_open_direct(uuid) to authenticated;
grant execute on function ts_chat_contactos() to authenticated;

-- ============================================================================
-- Parte 3 — avisos push (que suene aunque el chat esté cerrado)
-- Las claves VAPID y el secreto del disparador viven en ts_secrets:
--   vapid_public, vapid_private (base64url), push_secret, push_fn_url
-- No se versionan valores reales.
-- ============================================================================

create extension if not exists pg_net;

create table if not exists ts_push_subs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  endpoint text not null unique,
  p256dh text not null,
  auth text not null,
  ua text,
  created_at timestamptz not null default now(),
  last_ok timestamptz,
  last_error text
);

alter table ts_push_subs enable row level security;

create policy subs_own on ts_push_subs for select using (user_id = auth.uid());
create policy subs_own_ins on ts_push_subs for insert with check (user_id = auth.uid());
create policy subs_own_upd on ts_push_subs for update using (user_id = auth.uid());
create policy subs_own_del on ts_push_subs for delete using (user_id = auth.uid());

create or replace function ts_push_save(p_endpoint text, p_p256dh text, p_auth text, p_ua text default null)
returns void language plpgsql security definer set search_path='public','pg_temp' as $f$
begin
  if auth.uid() is null then raise exception 'Hay que iniciar sesión' using errcode='42501'; end if;
  insert into ts_push_subs (user_id, endpoint, p256dh, auth, ua)
  values (auth.uid(), p_endpoint, p_p256dh, p_auth, p_ua)
  on conflict (endpoint) do update
     set p256dh = excluded.p256dh, auth = excluded.auth, ua = excluded.ua, user_id = excluded.user_id
   where ts_push_subs.user_id = auth.uid();
end $f$;

create or replace function ts_push_borrar(p_endpoint text) returns void
language sql security definer set search_path='public','pg_temp' as $$
  delete from ts_push_subs where endpoint = p_endpoint and user_id = auth.uid();
$$;

-- cada mensaje nuevo llama a la Edge Function push-send (nunca frena el envío)
create or replace function ts_push_notify() returns trigger
language plpgsql security definer set search_path='public','pg_temp' as $f$
declare v_url text; v_secret text;
begin
  select value into v_url    from ts_secrets where key = 'push_fn_url';
  select value into v_secret from ts_secrets where key = 'push_secret';
  if v_url is null or v_secret is null then return new; end if;
  begin
    perform net.http_post(
      url := v_url,
      headers := jsonb_build_object('Content-Type','application/json','x-push-secret', v_secret),
      body := jsonb_build_object('message_id', new.id, 'conversation_id', new.conversation_id),
      timeout_milliseconds := 4000);
  exception when others then null;
  end;
  return new;
end $f$;

drop trigger if exists trg_push_msg on ts_chat_messages;
create trigger trg_push_msg after insert on ts_chat_messages
  for each row execute function ts_push_notify();

grant execute on function ts_push_save(text,text,text,text) to authenticated;
grant execute on function ts_push_borrar(text) to authenticated;
