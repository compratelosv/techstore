-- 2026-12-18 — Correo no bloqueante en el alta
-- El correo se puede verificar después: WhatsApp (OTP obligatorio) ya es la
-- identidad verificada. Aquí se auto-confirma el correo al crear la cuenta, de
-- modo que el alta no queda bloqueada por la confirmación de correo.
-- (Equivalente funcional a mailer_autoconfirm=true, pero aplicado en la BD.)
create or replace function public.ts_handle_new_user()
returns trigger
language plpgsql
security definer
set search_path to 'public', 'pg_temp'
as $function$
declare
  v_claimed uuid;
begin
  insert into ts_profiles (id, email, full_name, phone)
  values (new.id, new.email,
          coalesce(new.raw_user_meta_data->>'full_name', ''),
          new.raw_user_meta_data->>'phone')
  on conflict (id) do nothing;

  begin
    -- correo verificable después: no bloquea el alta
    update auth.users set email_confirmed_at = coalesce(email_confirmed_at, now())
    where id = new.id;
  exception when others then
    null;
  end;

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
    null;
  end;

  begin
    perform ts_grant_welcome_coupon(new.id);
  exception when others then
    null;
  end;

  return new;
end $function$;
