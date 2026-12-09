-- 2026-12-09 — cupones en el perfil del cliente
-- Regla nueva: en la cuenta del cliente NO se listan los cupones de bienvenida
-- (se aplican solos en el checkout, no se muestran) ni los que ya se usaron.
-- Solo aparecen los asignados por el admin (kind='cupon') o por referidos (kind='referido').
create or replace function public.ts_my_coupons()
returns jsonb
language plpgsql
security definer
set search_path to 'public', 'pg_temp'
as $fn$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then return '[]'::jsonb; end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'code', p.code, 'name', p.name, 'kind', p.kind,
      'discount_type', p.discount_type, 'discount_value', p.discount_value,
      'ends_at', p.ends_at, 'active', p.active,
      'uses', (select count(*) from ts_promo_redemptions r where r.promo_id = p.id and r.user_id = v_uid),
      'max_uses', p.max_uses_per_user)
      order by p.created_at desc)
    from ts_promos p
    where p.owner_id = v_uid
      and p.active
      and p.kind <> 'bienvenida'
      and (p.ends_at is null or p.ends_at > now())
      and (p.max_uses_per_user = 0
           or (select count(*) from ts_promo_redemptions r
               where r.promo_id = p.id and r.user_id = v_uid) < p.max_uses_per_user)
  ), '[]'::jsonb);
end $fn$;
