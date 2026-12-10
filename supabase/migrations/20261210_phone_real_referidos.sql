-- 2026-12-09/10 — Verificación de teléfono REAL por WhatsApp + sistema de referidos
-- Aplicado en vivo en el proyecto hnpjkaiylibjnrqgfiku. Este archivo documenta el estado.

-- ============================================================
-- 1) VERIFICACIÓN DE TELÉFONO REAL (envía por WhatsApp)
-- ============================================================
create or replace function public.ts_request_phone_code(p_phone text)
returns jsonb language plpgsql security definer set search_path to 'public','pg_temp'
as $function$
declare
  v_uid uuid := auth.uid();
  v_digits text := regexp_replace(coalesce(p_phone,''), '[^0-9]', '', 'g');
  v_code text;
  v_mode text := coalesce(ts_setting('security')->>'phone_mode', 'demo');
  v_ttl int := coalesce((ts_setting('security')->>'code_ttl_minutes')::int, 10);
  v_url text;
  v_secret text;
begin
  if v_uid is null then raise exception 'Inicia sesión primero' using errcode = '28000'; end if;
  if length(v_digits) = 11 and left(v_digits,3) = '503' then v_digits := substr(v_digits, 4); end if;
  if length(v_digits) <> 8 then
    raise exception 'Escribe un número de El Salvador de 8 dígitos (ej. 7123 4567)';
  end if;
  if (select count(*) from ts_phone_verifications
       where user_id = v_uid and created_at > now() - interval '15 minutes') >= 5 then
    raise exception 'Demasiados intentos. Espera 15 minutos.';
  end if;

  v_code := lpad((floor(random() * 900000) + 100000)::int::text, 6, '0');
  insert into ts_phone_verifications (user_id, phone, code, expires_at)
  values (v_uid, v_digits, v_code, now() + (v_ttl || ' minutes')::interval);

  if v_mode = 'real' then
    select value into v_url from ts_secrets where key = 'wa_code_url';
    select value into v_secret from ts_secrets where key = 'wa_secret';
    if v_url is not null and v_secret is not null then
      begin
        perform net.http_post(
          url := v_url,
          headers := jsonb_build_object('Content-Type','application/json','x-wa-secret',v_secret),
          body := jsonb_build_object('to', v_digits, 'texto',
            'Tu código de verificación de Compratelosv es ' || v_code || '. Vence en 10 minutos.'),
          timeout_milliseconds := 4000);
      exception when others then null;
      end;
    end if;
  end if;

  return jsonb_build_object(
    'sent', true, 'phone', v_digits, 'mode', v_mode,
    'message', case when v_mode = 'demo'
                    then 'Modo prueba: el código se muestra en pantalla (en producción se envía por WhatsApp).'
                    else 'Te enviamos un código por WhatsApp al ' || v_digits end,
    'demo_code', case when v_mode = 'demo' then v_code else null end);
end $function$;

update public.ts_settings set value = value || '{"phone_mode":"real"}'::jsonb where key='security';

-- ============================================================
-- 2) SISTEMA DE REFERIDOS (código automático por cliente + premio)
-- ============================================================

-- Generador de código único (sin caracteres ambiguos O/0/I/1/L)
create or replace function public.ts_gen_referral_code()
returns text language plpgsql security definer set search_path to 'public','pg_temp'
as $function$
declare
  v_chars text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  v_code text;
  v_n int := 0;
begin
  loop
    v_code := '';
    for i in 1..6 loop
      v_code := v_code || substr(v_chars, 1 + floor(random()*length(v_chars))::int, 1);
    end loop;
    exit when not exists (select 1 from public.ts_profiles where referral_code = v_code);
    v_n := v_n + 1;
    if v_n > 50 then raise exception 'No se pudo generar código'; end if;
  end loop;
  return v_code;
end $function$;

-- Trigger: al crear un perfil, si no trae código, se genera
create or replace function public.ts_profiles_set_referral() returns trigger
language plpgsql security definer set search_path to 'public','pg_temp'
as $function$
begin
  if new.referral_code is null or btrim(new.referral_code) = '' then
    new.referral_code := public.ts_gen_referral_code();
  end if;
  return new;
end $function$;
drop trigger if exists ts_profiles_set_referral on public.ts_profiles;
create trigger ts_profiles_set_referral before insert on public.ts_profiles
for each row execute function public.ts_profiles_set_referral();

-- Tabla de relaciones de referido
create table if not exists public.ts_referrals (
  id bigserial primary key,
  referrer_id uuid not null references auth.users(id) on delete cascade,
  referred_id uuid not null unique references auth.users(id) on delete cascade,
  code text not null,
  status text not null default 'pendiente',
  created_at timestamptz not null default now(),
  qualified_at timestamptz
);
alter table public.ts_referrals enable row level security;
create index if not exists ts_referrals_referrer_idx on public.ts_referrals(referrer_id);

-- RPC: devuelve el código del usuario + estadísticas (para la tarjeta "Invita a un amigo")
create or replace function public.ts_my_referral()
returns jsonb language plpgsql security definer set search_path to 'public','pg_temp'
as $function$
declare
  v_uid uuid := auth.uid();
  v_code text;
  v_exitosos int;
  v_limite int := 10;
begin
  if v_uid is null then raise exception 'Inicia sesión' using errcode='28000'; end if;
  select referral_code into v_code from public.ts_profiles where id = v_uid;
  if v_code is null or btrim(v_code) = '' then
    v_code := public.ts_gen_referral_code();
    update public.ts_profiles set referral_code = v_code where id = v_uid;
  end if;
  select count(*) into v_exitosos from public.ts_referrals
    where referrer_id = v_uid and status = 'calificado' and created_at >= date_trunc('year', now());
  return jsonb_build_object('code', v_code, 'exitosos', v_exitosos,
    'limite_anual', v_limite, 'disponibles', greatest(v_limite - v_exitosos, 0));
end $function$;

-- RPC: canjea un código de referido al registrarse
create or replace function public.ts_redeem_referral(p_code text)
returns jsonb language plpgsql security definer set search_path to 'public','pg_temp'
as $function$
declare
  v_uid uuid := auth.uid();
  v_ref uuid;
  v_codigo text := upper(btrim(coalesce(p_code,'')));
begin
  if v_uid is null then raise exception 'Inicia sesión' using errcode='28000'; end if;
  if v_codigo = '' then return jsonb_build_object('ok', false, 'reason', 'sin_codigo'); end if;
  select id into v_ref from public.ts_profiles where upper(referral_code) = v_codigo;
  if v_ref is null then return jsonb_build_object('ok', false, 'reason', 'codigo_invalido'); end if;
  if v_ref = v_uid then return jsonb_build_object('ok', false, 'reason', 'propio_codigo'); end if;
  if exists (select 1 from public.ts_referrals where referred_id = v_uid) then
    return jsonb_build_object('ok', false, 'reason', 'ya_referido');
  end if;
  insert into public.ts_referrals (referrer_id, referred_id, code, status)
  values (v_ref, v_uid, v_codigo, 'pendiente');
  return jsonb_build_object('ok', true, 'referrer', v_ref);
end $function$;

-- Premio: cuando el pedido del invitado pasa a 'entregado', el que invitó gana cupón 10%
create or replace function public.ts_referral_qualify()
returns trigger language plpgsql security definer set search_path to 'public','pg_temp'
as $function$
declare
  v_referrer uuid;
  v_code text;
  v_n int := 0;
begin
  if new.status = 'entregado' and old.status is distinct from 'entregado' and new.user_id is not null then
    select referrer_id into v_referrer from public.ts_referrals
      where referred_id = new.user_id and status = 'pendiente';
    if v_referrer is not null then
      update public.ts_referrals set status='calificado', qualified_at=now()
        where referred_id = new.user_id and status='pendiente';
      if not exists (select 1 from public.ts_promos where owner_id = v_referrer
                      and name='Referido 10%' and (ends_at is null or ends_at > now())) then
        loop
          v_code := 'REF-' || upper(substr(md5(random()::text),1,6));
          exit when not exists (select 1 from public.ts_promos where code = v_code);
          v_n := v_n + 1;
          if v_n > 20 then raise exception 'No se pudo generar cupón'; end if;
        end loop;
        insert into public.ts_promos (code, name, kind, discount_type, discount_value,
                                       max_uses_per_user, scope, owner_id, ends_at)
        values (v_code, 'Referido 10%', 'cupon', 'percent', 10, 1, 'all', v_referrer, now() + interval '90 days');
      end if;
    end if;
  end if;
  return new;
end $function$;
drop trigger if exists ts_orders_referral_qualify on public.ts_orders;
create trigger ts_orders_referral_qualify after update of status on public.ts_orders
for each row execute function public.ts_referral_qualify();
