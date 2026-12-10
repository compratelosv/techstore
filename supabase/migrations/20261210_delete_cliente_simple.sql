-- 20261210 — Borrado de cliente simplificado (solo confirmación, sin escribir correo/motivo)
--
-- ts_admin_delete_account ahora acepta como confirmación el correo EXACTO (flujo Usuarios,
-- que además pide la contraseña del admin) o el token fijo 'BORRAR' (botón "Eliminar cliente"
-- del panel de clientes, que solo pide una confirmación en pantalla).

create or replace function public.ts_admin_delete_account(
  p_user_id uuid,
  p_confirmacion text,
  p_reason text default null
) returns jsonb language plpgsql security definer set search_path to 'public','pg_temp'
as $$
declare
  v_email text; v_role text; v_admins int; v_yo uuid := auth.uid(); v_actor_email text; v_reason text;
begin
  if not ts_is_admin() then
    raise exception 'Solo un administrador puede borrar cuentas';
  end if;
  if p_user_id = v_yo then
    raise exception 'No podes borrar tu propia cuenta';
  end if;

  select email into v_email from auth.users where id = p_user_id;
  if v_email is null then
    raise exception 'La cuenta no existe';
  end if;

  -- Acepta el correo exacto (flujo Usuarios) o el token 'BORRAR' (botón rápido del panel)
  if p_confirmacion is null
     or (lower(btrim(p_confirmacion)) <> lower(v_email)
         and lower(btrim(p_confirmacion)) <> 'borrar') then
    raise exception 'La confirmacion no coincide con el correo de la cuenta';
  end if;

  v_reason := coalesce(nullif(btrim(p_reason), ''), 'sin motivo indicado');
  if length(v_reason) < 5 then
    raise exception 'Escribi el motivo del borrado (minimo 5 caracteres)';
  end if;

  select role into v_role from ts_profiles where id = p_user_id;

  if v_role = 'admin' then
    select count(*) into v_admins from ts_profiles where role = 'admin';
    if v_admins <= 1 then
      raise exception 'No se puede borrar el ultimo administrador';
    end if;
  end if;

  select email into v_actor_email from auth.users where id = v_yo;

  insert into ts_admin_audit (actor_id, actor_email, action, target_id, target_email, reason, details)
  values (v_yo, v_actor_email, 'delete_account', p_user_id, v_email, v_reason,
          jsonb_build_object('rol', coalesce(v_role, 'cliente')));

  delete from ts_profiles where id = p_user_id;
  delete from auth.users where id = p_user_id;

  return jsonb_build_object('email', v_email, 'rol', coalesce(v_role, 'cliente'), 'motivo', v_reason);
end $$;
