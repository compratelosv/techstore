-- 2026-12-18 · NIT homologado con el DUI (personas naturales)
-- Por el art. 4 inc. 2 de la LRCECF y el Decreto Legislativo No. 94 (2024),
-- el NIT de una persona natural salvadoreña mayor de edad es homologado con su DUI (9 dígitos).
-- Hasta ahora ts_update_my_fiscal exigía SIEMPRE 14 dígitos, lo que dejaba fuera a las personas naturales.
-- Ahora acepta 9 dígitos (DUI, se guarda 00000000-0) o 14 dígitos (empresa / extranjero, 0614-000000-000-0).

comment on column public.ts_profiles.nit is
  'NIT del cliente para CCF. 14 dígitos (0614-000000-000-0) si es empresa o extranjero; 9 dígitos (DUI, 00000000-0) si es persona natural salvadoreña. Opcional.';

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
    if length(v_nit) = 14 then
      -- persona jurídica o persona natural extranjera
      v_nit_fmt := substr(v_nit,1,4) || '-' || substr(v_nit,5,6) || '-' || substr(v_nit,11,3) || '-' || substr(v_nit,14,1);
    elsif length(v_nit) = 9 then
      -- persona natural salvadoreña: NIT homologado con el DUI
      v_nit_fmt := substr(v_nit,1,8) || '-' || substr(v_nit,9,1);
    else
      raise exception 'El NIT debe tener 9 dígitos (tu DUI) o 14 dígitos (empresa)';
    end if;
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
