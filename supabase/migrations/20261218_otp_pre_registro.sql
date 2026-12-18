-- 2026-12-18 — Verificación de WhatsApp OBLIGATORIA en el pre-registro (paso 2)
-- El cliente verifica su número ANTES de crear la cuenta. El OTP es anónimo
-- (sin auth.uid()), con token de un solo uso que se reclama al crear la cuenta.

-- ============================================================
-- 1) Tabla de OTP anónimos de pre-registro (por teléfono, no por usuario)
-- ============================================================
create table if not exists public.ts_phone_otp (
  id uuid not null default gen_random_uuid(),
  phone text not null,
  code text not null,
  token uuid,                  -- se emite al verificar; sirve para reclamar el teléfono
  expires_at timestamptz not null,
  verified_at timestamptz,
  claimed_at timestamptz,      -- cuándo lo reclamó la cuenta nueva
  attempts int not null default 0,
  created_at timestamptz not null default now(),
  constraint ts_phone_otp_pkey primary key (id)
);
create index if not exists ts_phone_otp_phone_idx on public.ts_phone_otp (phone, created_at desc);
alter table public.ts_phone_otp enable row level security;
-- sin políticas públicas: sólo las RPC security definer tocan esta tabla

-- ============================================================
-- 2) Enviar código (anónimo, con límite por teléfono)
-- ============================================================
create or replace function public.ts_phone_otp_send(p_phone text)
returns jsonb language plpgsql security definer set search_path to 'public','pg_temp'
as $function$
declare
  v_digits text := regexp_replace(coalesce(p_phone,''), '[^0-9]', '', 'g');
  v_code text;
  v_mode text := coalesce(ts_setting('security')->>'phone_mode', 'demo');
  v_ttl int := coalesce((ts_setting('security')->>'code_ttl_minutes')::int, 10);
  v_url text;
  v_secret text;
begin
  if length(v_digits) = 11 and left(v_digits,3) = '503' then v_digits := substr(v_digits, 4); end if;
  if length(v_digits) <> 8 then
    raise exception 'Escribe un número de El Salvador de 8 dígitos (ej. 7123 4567)';
  end if;

  -- anti-abuso por teléfono: máx 3 solicitudes en 15 min y cooldown de 60 s
  if (select count(*) from ts_phone_otp
       where phone = v_digits and created_at > now() - interval '15 minutes') >= 3 then
    raise exception 'Demasiados intentos para ese número. Esperá 15 minutos.';
  end if;
  if exists (select 1 from ts_phone_otp
       where phone = v_digits and created_at > now() - interval '60 seconds') then
    raise exception 'Esperá un minuto antes de pedir otro código.';
  end if;

  v_code := lpad((floor(random() * 900000) + 100000)::int::text, 6, '0');
  insert into ts_phone_otp (phone, code, expires_at)
  values (v_digits, v_code, now() + (v_ttl || ' minutes')::interval);

  if v_mode = 'real' then
    select value into v_url from ts_secrets where key = 'wa_code_url';
    select value into v_secret from ts_secrets where key = 'wa_secret';
    if v_url is not null and v_secret is not null then
      begin
        perform net.http_post(
          url := v_url,
          headers := jsonb_build_object('Content-Type','application/json','x-wa-secret',v_secret),
          body := jsonb_build_object(
            'to', v_digits,
            'codigo', v_code,
            'template', 'otp_verificacion',
            'texto_fallback', 'Tu código de verificación de Compratelosv es ' || v_code || '. Vence en ' || v_ttl || ' minutos.'),
          timeout_milliseconds := 4000);
      exception when others then null; -- best-effort: el código ya quedó guardado
      end;
    end if;
  end if;

  return jsonb_build_object(
    'sent', true, 'phone', v_digits, 'mode', v_mode,
    'ttl_seconds', v_ttl * 60,
    'message', case when v_mode = 'demo'
                    then 'Modo prueba: el código se muestra en pantalla.'
                    else 'Te enviamos un código por WhatsApp al ' || v_digits end,
    'demo_code', case when v_mode = 'demo' then v_code else null end);
end $function$;

-- ============================================================
-- 3) Verificar código (anónimo) y emitir token de un solo uso
-- ============================================================
create or replace function public.ts_phone_otp_verify(p_phone text, p_code text)
returns jsonb language plpgsql security definer set search_path to 'public','pg_temp'
as $function$
declare
  v_digits text := regexp_replace(coalesce(p_phone,''), '[^0-9]', '', 'g');
  v_row ts_phone_otp;
  v_token uuid := gen_random_uuid();
begin
  if length(v_digits) = 11 and left(v_digits,3) = '503' then v_digits := substr(v_digits, 4); end if;

  select * into v_row from ts_phone_otp
    where phone = v_digits and verified_at is null
    order by created_at desc limit 1;
  if not found then raise exception 'Pedí un código nuevo'; end if;
  if v_row.expires_at < now() then raise exception 'El código venció. Pedí otro.'; end if;
  if v_row.attempts >= 5 then raise exception 'Demasiados intentos con ese código. Pedí otro.'; end if;
  if trim(p_code) <> v_row.code then
    update ts_phone_otp set attempts = attempts + 1 where id = v_row.id;
    raise exception 'Código incorrecto';
  end if;

  update ts_phone_otp set verified_at = now(), token = v_token where id = v_row.id;

  return jsonb_build_object('ok', true, 'phone', v_digits, 'token', v_token::text);
end $function$;

-- ============================================================
-- 4) Reclamar el teléfono verificado al crear la cuenta
-- ============================================================
create or replace function public.ts_handle_new_user()
returns trigger
language plpgsql
security definer
set search_path to 'public','pg_temp'
as $function$
declare
  v_claimed uuid;
begin
  insert into ts_profiles (id, email, full_name, phone)
  values (new.id, new.email,
          coalesce(new.raw_user_meta_data->>'full_name', ''),
          new.raw_user_meta_data->>'phone')
  on conflict (id) do nothing;

  -- Si el número se verificó en el pre-registro (paso 2), lo marcamos verificado
  -- y consumimos el token para que no se pueda reusar con otra cuenta.
  begin
    update ts_phone_otp
      set claimed_at = now()
      where phone = new.raw_user_meta_data->>'phone'
        and token is not null
        and token::text = new.raw_user_meta_data->>'phone_token'
        and claimed_at is null
        and verified_at is not null
        and verified_at > now() - interval '60 minutes'
      returning id into v_claimed;
    if v_claimed is not null then
      update ts_profiles set phone_verified = true where id = new.id;
    end if;
  exception when others then
    null; -- un fallo del claim nunca debe impedir el registro
  end;

  begin
    perform ts_grant_welcome_coupon(new.id);
  exception when others then
    null; -- un fallo del cupón nunca debe impedir el registro
  end;
  return new;
end $function$;

-- ============================================================
-- 5) Permisos de ejecución
-- ============================================================
grant execute on function public.ts_phone_otp_send(text) to public;
grant execute on function public.ts_phone_otp_verify(text, text) to public;

-- ============================================================
-- 6) Validez del código: 3 minutos (el frontend muestra cronómetro)
-- ============================================================
insert into ts_settings (key, value)
values ('security', '{"phone_mode":"real","code_ttl_minutes":3}'::jsonb)
on conflict (key) do update
  set value = ts_settings.value || '{"code_ttl_minutes":3}'::jsonb;
