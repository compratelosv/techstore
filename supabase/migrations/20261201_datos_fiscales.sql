-- 2026-12-01 · Datos fiscales del cliente (para CCF o factura)
-- Opcional: el cliente los llena en su perfil y quedan guardados.

-- 1. Nombre o razon social con la que se emite el CCF
alter table if exists public.ts_profiles
  add column if not exists billing_name text;

comment on column public.ts_profiles.billing_name is
  'Nombre o razon social para factura / CCF. Opcional, lo llena el cliente.';

comment on column public.ts_profiles.nit is
  'NIT del cliente (0614-000000-000-0) para CCF. Opcional.';

comment on column public.ts_profiles.nrc is
  'NRC del cliente (000000-0) para CCF. Opcional.';

-- 2. Limpieza: habia dos versiones de ts_update_my_profile y PostgREST
--    no debe elegir por su cuenta. Se conserva la de 5 argumentos.
drop function if exists public.ts_update_my_profile(text, text, text, text);

-- 3. Guardado de datos fiscales por el propio cliente
create or replace function public.ts_update_my_fiscal(
  p_billing_name text default null,
  p_nit text default null,
  p_nrc text default null
) returns jsonb
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
declare
  v_uid uuid := auth.uid();
  v_name text := nullif(trim(coalesce(p_billing_name,'')),'');
  v_nit  text := nullif(regexp_replace(coalesce(p_nit,''), '[^0-9]', '', 'g'),'');
  v_nrc  text := nullif(regexp_replace(coalesce(p_nrc,''), '[^0-9]', '', 'g'),'');
  v_nit_fmt text;
  v_nrc_fmt text;
begin
  if v_uid is null then raise exception 'Inicia sesión primero' using errcode = '28000'; end if;

  if v_name is not null and length(v_name) > 120 then
    raise exception 'El nombre fiscal es demasiado largo';
  end if;

  if v_nit is not null then
    if length(v_nit) <> 14 then
      raise exception 'El NIT debe tener 14 dígitos: 0614-000000-000-0';
    end if;
    v_nit_fmt := substr(v_nit,1,4) || '-' || substr(v_nit,5,6) || '-' || substr(v_nit,11,3) || '-' || substr(v_nit,14,1);
  end if;

  if v_nrc is not null then
    if length(v_nrc) <> 7 then
      raise exception 'El NRC debe tener 7 dígitos: 000000-0';
    end if;
    v_nrc_fmt := substr(v_nrc,1,6) || '-' || substr(v_nrc,7,1);
  end if;

  update public.ts_profiles set
    billing_name = v_name,
    nit = v_nit_fmt,
    nrc = v_nrc_fmt
  where id = v_uid;

  return jsonb_build_object('ok', true, 'billing_name', v_name, 'nit', v_nit_fmt, 'nrc', v_nrc_fmt);
end $$;

grant execute on function public.ts_update_my_fiscal(text, text, text) to authenticated;

-- 4. El panel del administrador debe ver el campo nuevo.
--    IMPORTANTE: si la lista no lo devuelve, al guardar se borraria.
create or replace function public.ts_admin_list_users()
returns jsonb
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
begin
  if not ts_is_admin() then
    raise exception 'Solo el administrador puede ver los usuarios' using errcode = '42501';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', p.id, 'email', u.email, 'full_name', p.full_name, 'phone', p.phone,
      'role', p.role, 'active', p.active, 'scan_delivery', p.scan_delivery,
      'last_sign_in', u.last_sign_in_at, 'created_at', p.created_at,
      'phone_verified', p.phone_verified, 'must_change_password', p.must_change_password,
      'password_changed_at', p.password_changed_at, 'source', p.source,
      'nit', p.nit, 'nrc', p.nrc, 'dui', p.dui, 'address', p.address,
      'billing_name', p.billing_name,
      'referral_code', p.referral_code,
      'email_confirmed', u.email_confirmed_at is not null
    ) order by
      case p.role when 'admin' then 0 when 'operador' then 1 when 'transportista' then 2 else 3 end, p.created_at)
    from ts_profiles p join auth.users u on u.id = p.id
  ), '[]'::jsonb);
end $$;
