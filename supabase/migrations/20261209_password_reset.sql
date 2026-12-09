-- 20261209_password_reset.sql
-- Recuperación de contraseña del personal ("olvidé mi contraseña" en staff.html).
-- Flujo: el empleado escribe su correo -> recibe un código de un solo uso por WhatsApp
-- (a su teléfono ya verificado) -> escribe el código + contraseña nueva.
-- El correo queda como respaldo (resetPasswordForEmail de Supabase Auth, pendiente de config SMTP).

-- 1) Tabla de códigos de recuperación (espejo de ts_phone_verifications, pero sin sesión).
create table if not exists public.ts_password_resets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  email text not null,
  code text not null,
  expires_at timestamptz not null,
  used_at timestamptz,
  attempts int not null default 0,
  created_at timestamptz not null default now()
);

alter table public.ts_password_resets enable row level security;

-- (sin políticas públicas: solo las funciones SECURITY DEFINER acceden a esta tabla)

-- 2) Pedir código de recuperación. Responde SIEMPRE igual para no revelar si el correo existe.
create or replace function public.ts_request_password_reset(p_email text)
returns jsonb
language plpgsql
security definer
set search_path to 'public', 'pg_temp'
as $$
declare
  v_uid uuid;
  v_email text;
  v_phone text;
  v_code text;
  v_ttl int := 10;
  v_url text;
  v_secret text;
begin
  v_email := lower(trim(coalesce(p_email, '')));
  if v_email = '' then
    return jsonb_build_object('ok', true, 'channel', 'whatsapp');
  end if;

  select u.id into v_uid from auth.users u where lower(u.email) = v_email;
  if v_uid is null then
    return jsonb_build_object('ok', true, 'channel', 'whatsapp'); -- sin enumeración
  end if;

  select p.phone into v_phone
    from ts_profiles p
   where p.id = v_uid
     and coalesce(p.active, true)
     and p.role in ('admin','manager','cajero','transportista','superadmin','vendedor')
     and coalesce(p.phone_verified, false);

  if v_phone is null or length(regexp_replace(v_phone, '[^0-9]', '', 'g')) < 8 then
    return jsonb_build_object('ok', true, 'channel', 'whatsapp');
  end if;

  if (select count(*) from ts_password_resets r
       where r.user_id = v_uid and r.created_at > now() - interval '15 minutes') >= 5 then
    raise exception 'Demasiados intentos. Espera 15 minutos.';
  end if;

  v_code := lpad((floor(random() * 900000) + 100000)::int::text, 6, '0');

  insert into ts_password_resets (user_id, email, code, expires_at)
  values (v_uid, v_email, v_code, now() + (v_ttl || ' minutes')::interval);

  select value into v_url from ts_secrets where key = 'wa_code_url';
  select value into v_secret from ts_secrets where key = 'wa_secret';
  if v_url is not null and v_secret is not null then
    begin
      perform net.http_post(
        url := v_url,
        headers := jsonb_build_object('Content-Type', 'application/json', 'x-wa-secret', v_secret),
        body := jsonb_build_object(
          'to', v_phone,
          'texto', 'Tu código para restablecer la contraseña de Compratelosv es ' || v_code || '. Vence en 10 minutos.'
        ),
        timeout_milliseconds := 4000);
    exception when others then null;
    end;
  end if;

  return jsonb_build_object('ok', true, 'channel', 'whatsapp');
end
$$;

-- 3) Confirmar el código y poner la contraseña nueva.
create or replace function public.ts_confirm_password_reset(p_email text, p_code text, p_password text)
returns jsonb
language plpgsql
security definer
set search_path to 'public', 'pg_temp'
as $$
declare
  v_uid uuid;
  v_email text;
  v_row ts_password_resets;
begin
  v_email := lower(trim(coalesce(p_email, '')));

  if length(coalesce(p_password, '')) < 8 then
    raise exception 'La contraseña debe tener al menos 8 caracteres.';
  end if;

  select u.id into v_uid from auth.users u where lower(u.email) = v_email;
  if v_uid is null then
    raise exception 'Código inválido o vencido.';
  end if;

  select * into v_row from ts_password_resets r
   where r.user_id = v_uid and r.used_at is null
   order by r.created_at desc limit 1;
  if not found then
    raise exception 'Pide un código nuevo.';
  end if;
  if v_row.expires_at < now() then
    raise exception 'El código venció. Pide otro.';
  end if;
  if v_row.attempts >= 5 then
    raise exception 'Demasiados intentos con ese código. Pide otro.';
  end if;
  if trim(coalesce(p_code, '')) <> v_row.code then
    update ts_password_resets set attempts = attempts + 1 where id = v_row.id;
    raise exception 'Código incorrecto.';
  end if;

  update auth.users
     set encrypted_password = extensions.crypt(p_password, extensions.gen_salt('bf')), updated_at = now()
   where id = v_uid;

  update ts_profiles
     set must_change_password = false, password_changed_at = now()
   where id = v_uid;

  update ts_password_resets set used_at = now() where id = v_row.id;

  insert into ts_admin_audit (actor_id, actor_email, action, target_id, target_email, reason, details)
  values (v_uid, v_email, 'reset_password_self', v_uid, v_email,
          'Recuperación de contraseña por WhatsApp',
          jsonb_build_object('method', 'whatsapp_otp'));

  return jsonb_build_object('ok', true);
end
$$;

-- 4) URL del envío por WhatsApp (la publica la Edge Function wa-code).
insert into ts_secrets (key, value)
values ('wa_code_url', 'https://hnpjkaiylibjnrqgfiku.supabase.co/functions/v1/wa-code')
on conflict (key) do update set value = excluded.value, updated_at = now();
