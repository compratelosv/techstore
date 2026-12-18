-- 2026-12-18 — Cupón del referido (invitada) + correo editable/verificable después
-- 1) La invitada (quien se registra con un código de referido) recibe un cupón 10%
--    con validez de 30 días, solo productos a precio regular y no combinable con
--    otras promos (el motor ts_promo_eval ya salta los productos con promo propia).
-- 2) El correo deja de ser un candado: se puede editar y verificar después. Aquí se
--    sincroniza el correo del perfil cuando cambia en Auth (updateUser).

-- ============================================================
-- 1) Cupón de la invitada (referido)
-- ============================================================
create or replace function public.ts_grant_referral_coupon(p_user uuid)
returns text language plpgsql security definer set search_path to 'public','pg_temp'
as $function$
declare
  v_code text;
  v_n int := 0;
begin
  if p_user is distinct from auth.uid() then
    raise exception 'No autorizado' using errcode = '42501';
  end if;

  -- un solo cupón de invitada activo por cuenta (no se apilan)
  if exists (select 1 from ts_promos
             where owner_id = p_user and name = 'Invitada 10%'
               and (ends_at is null or ends_at > now())) then
    return null;
  end if;

  loop
    v_code := 'INVITADA-' || upper(substr(md5(random()::text), 1, 5));
    exit when not exists (select 1 from ts_promos where code = v_code);
    v_n := v_n + 1;
    if v_n > 20 then raise exception 'No se pudo generar el cupón'; end if;
  end loop;

  insert into ts_promos (code, name, kind, discount_type, discount_value,
                         max_uses_per_user, scope, new_customers_only, owner_id, ends_at)
  values (v_code, 'Invitada 10%', 'cupon', 'percent', 10, 1,
          'all', false, p_user, now() + interval '30 days');
  return v_code;
end $function$;

-- no se expone al cliente: solo se llama desde ts_redeem_referral
revoke execute on function public.ts_grant_referral_coupon(uuid) from public, anon, authenticated;

-- ============================================================
-- 2) Al canjear el código, la invitada recibe su cupón
-- ============================================================
create or replace function public.ts_redeem_referral(p_code text)
returns jsonb language plpgsql security definer set search_path to 'public','pg_temp'
as $function$
declare
  v_uid uuid := auth.uid();
  v_ref uuid;
  v_codigo text := upper(btrim(coalesce(p_code,'')));
  v_cupon text;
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

  -- cupón para la invitada: 10%, 30 días, precio regular, no combinable
  v_cupon := public.ts_grant_referral_coupon(v_uid);

  return jsonb_build_object('ok', true, 'referrer', v_ref, 'cupon', v_cupon);
end $function$;

-- ============================================================
-- 3) Sincronizar el correo del perfil cuando cambia en Auth
-- ============================================================
create or replace function public.ts_sync_profile_email() returns trigger
language plpgsql security definer set search_path to 'public','pg_temp'
as $function$
begin
  if new.email is distinct from old.email then
    update ts_profiles set email = new.email where id = new.id;
  end if;
  return new;
end $function$;

drop trigger if exists on_auth_user_email_sync on auth.users;
create trigger on_auth_user_email_sync after update of email on auth.users
for each row execute function public.ts_sync_profile_email();
