-- 2026-12-10 — OTP por PLANTILLA de autenticación (clientes fríos)
-- Plantilla creada por API: otp_verificacion (AUTHENTICATION, es) → WABA 2719248751879514
-- ID de plantilla: 2350526762154950. Mientras esté PENDING, el envío da 132001 y cae al
-- respaldo de texto libre (solo dentro de la ventana de 24 h).
-- Requiere método de pago en la WABA (Visa ****1085, verificado) para entregar a fríos.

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
  if v_uid is null then raise exception 'Inicia sesion primero' using errcode = '28000'; end if;
  if length(v_digits) = 11 and left(v_digits,3) = '503' then v_digits := substr(v_digits, 4); end if;
  if length(v_digits) <> 8 then
    raise exception 'Escribe un numero de El Salvador de 8 digitos (ej. 7123 4567)'; end if;
  if (select count(*) from ts_phone_verifications
       where user_id = v_uid and created_at > now() - interval '15 minutes') >= 5 then
    raise exception 'Demasiados intentos. Espera 15 minutos.'; end if;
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
          body := jsonb_build_object(
            'to', v_digits,
            'codigo', v_code,
            'template', 'otp_verificacion',
            'texto_fallback', 'Tu codigo de verificacion de Compratelosv es ' || v_code || '. Vence en 10 minutos.'),
          timeout_milliseconds := 4000);
      exception when others then null;
      end;
    end if;
  end if;
  return jsonb_build_object(
    'sent', true, 'phone', v_digits, 'mode', v_mode,
    'message', case when v_mode = 'demo'
                    then 'Modo prueba: el codigo se muestra en pantalla.'
                    else 'Te enviamos un codigo por WhatsApp al ' || v_digits end,
    'demo_code', case when v_mode = 'demo' then v_code else null end);
end $function$;
