-- =====================================================================
-- TIENDA LEGADO  ·  8 tablas
-- =====================================================================
-- Generado por `tools/generar_migraciones.py` desde db/ESQUEMA-COMPLETO.sql:
-- el texto es el que devuelve Postgres al describir su propio catálogo.
--
-- Tablas: shop_admins, shop_categorias, shop_clientes, shop_cupones, shop_direcciones, shop_pedido_items, shop_pedidos, shop_productos
-- Idempotente sin borrar nada (create ... if not exists y bloques condicionales).
-- =====================================================================


-- ---- funciones que usan estas tablas (RLS y disparadores) ----

CREATE OR REPLACE FUNCTION public.shop_es_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select exists (
    select 1
      from public.shop_admins a
     where lower(a.email) = lower(coalesce(auth.jwt() ->> 'email', ''))
       and a.activo = true
  );

CREATE OR REPLACE FUNCTION public.shop_generar_numero_pedido()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
begin
  if new.numero is null then
    new.numero := 'CLV-' || to_char(now(), 'YYYY') || '-' ||
                  lpad(nextval('public.shop_pedido_seq')::text, 4, '0');

CREATE OR REPLACE FUNCTION public.shop_proteger_montos_pedido()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
begin
  -- Solo la RPC de creación puede fijar los montos.
  if current_setting('shop.permitir_montos', true) = 'on' then
    return new;

CREATE OR REPLACE FUNCTION public.shop_touch_updated()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
begin
  new.actualizado_en = now();

-- ---- tablas ----

CREATE TABLE IF NOT EXISTS public.shop_admins (
  email text not null,
  nombre text,
  activo boolean not null default true,
  creado_en timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.shop_categorias (
  id uuid not null default gen_random_uuid(),
  slug text not null,
  nombre text not null,
  descripcion text,
  orden integer not null default 0,
  activa boolean not null default true,
  creado_en timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.shop_clientes (
  id uuid not null,
  nombre text,
  telefono text,
  dui text,
  codigo_ref text,
  referido_por text,
  creado_en timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.shop_cupones (
  id uuid not null default gen_random_uuid(),
  codigo text not null,
  descripcion text,
  tipo text not null,
  valor numeric(10,2) not null,
  minimo_compra numeric(10,2) not null default 0,
  usos_maximos integer,
  usos_actuales integer not null default 0,
  cliente_id uuid,
  valido_desde timestamp with time zone not null default now(),
  valido_hasta timestamp with time zone,
  activo boolean not null default true,
  creado_en timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.shop_direcciones (
  id uuid not null default gen_random_uuid(),
  cliente_id uuid not null,
  etiqueta text,
  nombre_recibe text not null,
  telefono text not null,
  departamento text not null,
  municipio text not null,
  direccion text not null,
  referencia text,
  lat numeric(9,6),
  lng numeric(9,6),
  predeterminada boolean not null default false,
  creado_en timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.shop_pedido_items (
  id uuid not null default gen_random_uuid(),
  pedido_id uuid not null,
  producto_id uuid,
  nombre_producto text not null,
  precio_unitario numeric(10,2) not null,
  cantidad integer not null default 1,
  talla text,
  imagen text,
  creado_en timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.shop_pedidos (
  id uuid not null default gen_random_uuid(),
  numero text,
  estado text not null default 'pendiente'::text,
  cliente_id uuid,
  invitado_email text,
  nombre_contacto text not null,
  telefono text not null,
  email text,
  tipo_entrega text not null default 'casa'::text,
  direccion text,
  departamento text,
  municipio text,
  referencia text,
  subtotal numeric(10,2) not null default 0,
  descuento numeric(10,2) not null default 0,
  envio numeric(10,2) not null default 0,
  total numeric(10,2) not null default 0,
  cupon_codigo text,
  metodo_pago text not null default 'contraentrega'::text,
  estado_pago text not null default 'pendiente'::text,
  wompi_id_transaccion text,
  wompi_enlace_id text,
  idempotency_key text,
  notas text,
  creado_en timestamp with time zone not null default now(),
  actualizado_en timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.shop_productos (
  id uuid not null default gen_random_uuid(),
  sku text,
  nombre text not null,
  slug text,
  descripcion text,
  categoria_id uuid not null,
  subtipo text,
  marca text,
  talla text,
  color text,
  condicion text not null default 'Como nuevo'::text,
  precio numeric(10,2) not null,
  precio_antes numeric(10,2),
  stock integer not null default 1,
  imagenes text[] not null default '{}'::text[],
  destacado boolean not null default false,
  activo boolean not null default true,
  vence_en date,
  creado_en timestamp with time zone not null default now(),
  actualizado_en timestamp with time zone not null default now(),
  orden integer not null default 100
);

-- ---- claves primarias, únicas y de control ----

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_admins_pkey'
                 and conrelid = 'public.shop_admins'::regclass) then
    alter table public.shop_admins add constraint shop_admins_pkey PRIMARY KEY (email);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_categorias_pkey'
                 and conrelid = 'public.shop_categorias'::regclass) then
    alter table public.shop_categorias add constraint shop_categorias_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_categorias_slug_key'
                 and conrelid = 'public.shop_categorias'::regclass) then
    alter table public.shop_categorias add constraint shop_categorias_slug_key UNIQUE (slug);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_clientes_codigo_ref_key'
                 and conrelid = 'public.shop_clientes'::regclass) then
    alter table public.shop_clientes add constraint shop_clientes_codigo_ref_key UNIQUE (codigo_ref);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_clientes_pkey'
                 and conrelid = 'public.shop_clientes'::regclass) then
    alter table public.shop_clientes add constraint shop_clientes_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_cupones_codigo_key'
                 and conrelid = 'public.shop_cupones'::regclass) then
    alter table public.shop_cupones add constraint shop_cupones_codigo_key UNIQUE (codigo);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_cupones_pkey'
                 and conrelid = 'public.shop_cupones'::regclass) then
    alter table public.shop_cupones add constraint shop_cupones_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_cupones_tipo_check'
                 and conrelid = 'public.shop_cupones'::regclass) then
    alter table public.shop_cupones add constraint shop_cupones_tipo_check CHECK ((tipo = ANY (ARRAY['porcentaje'::text, 'monto_fijo'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_cupones_valor_check'
                 and conrelid = 'public.shop_cupones'::regclass) then
    alter table public.shop_cupones add constraint shop_cupones_valor_check CHECK ((valor > (0)::numeric));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_direcciones_pkey'
                 and conrelid = 'public.shop_direcciones'::regclass) then
    alter table public.shop_direcciones add constraint shop_direcciones_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_pedido_items_cantidad_check'
                 and conrelid = 'public.shop_pedido_items'::regclass) then
    alter table public.shop_pedido_items add constraint shop_pedido_items_cantidad_check CHECK ((cantidad > 0));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_pedido_items_pkey'
                 and conrelid = 'public.shop_pedido_items'::regclass) then
    alter table public.shop_pedido_items add constraint shop_pedido_items_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_pedido_items_precio_unitario_check'
                 and conrelid = 'public.shop_pedido_items'::regclass) then
    alter table public.shop_pedido_items add constraint shop_pedido_items_precio_unitario_check CHECK ((precio_unitario >= (0)::numeric));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_pedidos_descuento_check'
                 and conrelid = 'public.shop_pedidos'::regclass) then
    alter table public.shop_pedidos add constraint shop_pedidos_descuento_check CHECK ((descuento >= (0)::numeric));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_pedidos_envio_check'
                 and conrelid = 'public.shop_pedidos'::regclass) then
    alter table public.shop_pedidos add constraint shop_pedidos_envio_check CHECK ((envio >= (0)::numeric));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_pedidos_estado_check'
                 and conrelid = 'public.shop_pedidos'::regclass) then
    alter table public.shop_pedidos add constraint shop_pedidos_estado_check CHECK ((estado = ANY (ARRAY['pendiente'::text, 'pagado'::text, 'en_preparacion'::text, 'enviado'::text, 'entregado'::text, 'cancelado'::text, 'reembolsado'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_pedidos_estado_pago_check'
                 and conrelid = 'public.shop_pedidos'::regclass) then
    alter table public.shop_pedidos add constraint shop_pedidos_estado_pago_check CHECK ((estado_pago = ANY (ARRAY['pendiente'::text, 'aprobado'::text, 'rechazado'::text, 'reembolsado'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_pedidos_idempotency_key_key'
                 and conrelid = 'public.shop_pedidos'::regclass) then
    alter table public.shop_pedidos add constraint shop_pedidos_idempotency_key_key UNIQUE (idempotency_key);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_pedidos_metodo_pago_check'
                 and conrelid = 'public.shop_pedidos'::regclass) then
    alter table public.shop_pedidos add constraint shop_pedidos_metodo_pago_check CHECK ((metodo_pago = ANY (ARRAY['tarjeta'::text, 'transferencia'::text, 'contraentrega'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_pedidos_numero_key'
                 and conrelid = 'public.shop_pedidos'::regclass) then
    alter table public.shop_pedidos add constraint shop_pedidos_numero_key UNIQUE (numero);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_pedidos_pkey'
                 and conrelid = 'public.shop_pedidos'::regclass) then
    alter table public.shop_pedidos add constraint shop_pedidos_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_pedidos_subtotal_check'
                 and conrelid = 'public.shop_pedidos'::regclass) then
    alter table public.shop_pedidos add constraint shop_pedidos_subtotal_check CHECK ((subtotal >= (0)::numeric));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_pedidos_tipo_entrega_check'
                 and conrelid = 'public.shop_pedidos'::regclass) then
    alter table public.shop_pedidos add constraint shop_pedidos_tipo_entrega_check CHECK ((tipo_entrega = ANY (ARRAY['casa'::text, 'agencia'::text, 'retiro'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_pedidos_total_check'
                 and conrelid = 'public.shop_pedidos'::regclass) then
    alter table public.shop_pedidos add constraint shop_pedidos_total_check CHECK ((total >= (0)::numeric));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_productos_check'
                 and conrelid = 'public.shop_productos'::regclass) then
    alter table public.shop_productos add constraint shop_productos_check CHECK (((precio_antes IS NULL) OR (precio_antes >= precio)));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_productos_condicion_check'
                 and conrelid = 'public.shop_productos'::regclass) then
    alter table public.shop_productos add constraint shop_productos_condicion_check CHECK ((condicion = ANY (ARRAY['Nuevo con etiqueta'::text, 'Nuevo sellado'::text, 'Como nuevo'::text, 'Usado - buen estado'::text, 'Usado - con detalles'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_productos_pkey'
                 and conrelid = 'public.shop_productos'::regclass) then
    alter table public.shop_productos add constraint shop_productos_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_productos_precio_check'
                 and conrelid = 'public.shop_productos'::regclass) then
    alter table public.shop_productos add constraint shop_productos_precio_check CHECK ((precio >= (0)::numeric));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_productos_sku_key'
                 and conrelid = 'public.shop_productos'::regclass) then
    alter table public.shop_productos add constraint shop_productos_sku_key UNIQUE (sku);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_productos_slug_key'
                 and conrelid = 'public.shop_productos'::regclass) then
    alter table public.shop_productos add constraint shop_productos_slug_key UNIQUE (slug);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_productos_stock_check'
                 and conrelid = 'public.shop_productos'::regclass) then
    alter table public.shop_productos add constraint shop_productos_stock_check CHECK ((stock >= 0));
  end if;
end $$;

-- ---- índices ----

CREATE INDEX IF NOT EXISTS idx_shop_cup_cliente ON public.shop_cupones USING btree (cliente_id);
CREATE INDEX IF NOT EXISTS idx_shop_dir_cliente ON public.shop_direcciones USING btree (cliente_id);
CREATE INDEX IF NOT EXISTS idx_shop_item_pedido ON public.shop_pedido_items USING btree (pedido_id);
CREATE INDEX IF NOT EXISTS idx_shop_item_prod ON public.shop_pedido_items USING btree (producto_id);
CREATE INDEX IF NOT EXISTS idx_shop_ped_cliente ON public.shop_pedidos USING btree (cliente_id);
CREATE INDEX IF NOT EXISTS idx_shop_ped_estado ON public.shop_pedidos USING btree (estado, creado_en DESC);
CREATE INDEX IF NOT EXISTS idx_shop_ped_numero ON public.shop_pedidos USING btree (numero);
CREATE INDEX IF NOT EXISTS idx_shop_prod_activo ON public.shop_productos USING btree (activo, creado_en DESC);
CREATE INDEX IF NOT EXISTS idx_shop_prod_categoria ON public.shop_productos USING btree (categoria_id) WHERE activo;
CREATE INDEX IF NOT EXISTS idx_shop_prod_destacado ON public.shop_productos USING btree (destacado) WHERE (activo AND destacado);
CREATE INDEX IF NOT EXISTS idx_shop_prod_orden ON public.shop_productos USING btree (orden) WHERE activo;
CREATE INDEX IF NOT EXISTS idx_shop_prod_precio ON public.shop_productos USING btree (precio);
CREATE INDEX IF NOT EXISTS idx_shop_prod_talla ON public.shop_productos USING btree (talla) WHERE activo;

-- ---- seguridad por fila ----

ALTER TABLE public.shop_admins ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.shop_categorias ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.shop_clientes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.shop_cupones ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.shop_direcciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.shop_pedido_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.shop_pedidos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.shop_productos ENABLE ROW LEVEL SECURITY;

-- ---- políticas de acceso ----

DROP POLICY IF EXISTS "categorias_admin_all" ON public.shop_categorias;
create policy categorias_admin_all on public.shop_categorias for all to authenticated using (shop_es_admin()) with check (shop_es_admin());

DROP POLICY IF EXISTS "categorias_lectura_publica" ON public.shop_categorias;
create policy categorias_lectura_publica on public.shop_categorias for all to anon, authenticated using ((activa = true));

DROP POLICY IF EXISTS "clientes_admin_select" ON public.shop_clientes;
create policy clientes_admin_select on public.shop_clientes for all to authenticated using (shop_es_admin());

DROP POLICY IF EXISTS "clientes_propio_insert" ON public.shop_clientes;
create policy clientes_propio_insert on public.shop_clientes for all to authenticated with check ((auth.uid() = id));

DROP POLICY IF EXISTS "clientes_propio_select" ON public.shop_clientes;
create policy clientes_propio_select on public.shop_clientes for all to authenticated using ((auth.uid() = id));

DROP POLICY IF EXISTS "clientes_propio_update" ON public.shop_clientes;
create policy clientes_propio_update on public.shop_clientes for all to authenticated using ((auth.uid() = id)) with check ((auth.uid() = id));

DROP POLICY IF EXISTS "cupones_admin_all" ON public.shop_cupones;
create policy cupones_admin_all on public.shop_cupones for all to authenticated using (shop_es_admin()) with check (shop_es_admin());

DROP POLICY IF EXISTS "cupones_propios" ON public.shop_cupones;
create policy cupones_propios on public.shop_cupones for all to authenticated using (((cliente_id = auth.uid()) AND (activo = true)));

DROP POLICY IF EXISTS "direcciones_propias" ON public.shop_direcciones;
create policy direcciones_propias on public.shop_direcciones for all to authenticated using ((auth.uid() = cliente_id)) with check ((auth.uid() = cliente_id));

DROP POLICY IF EXISTS "items_admin_select" ON public.shop_pedido_items;
create policy items_admin_select on public.shop_pedido_items for all to authenticated using (shop_es_admin());

DROP POLICY IF EXISTS "items_de_mis_pedidos" ON public.shop_pedido_items;
create policy items_de_mis_pedidos on public.shop_pedido_items for all to authenticated using ((EXISTS ( SELECT 1
   FROM shop_pedidos p
  WHERE ((p.id = shop_pedido_items.pedido_id) AND (p.cliente_id = auth.uid())))));

DROP POLICY IF EXISTS "pedidos_admin_select" ON public.shop_pedidos;
create policy pedidos_admin_select on public.shop_pedidos for all to authenticated using (shop_es_admin());

DROP POLICY IF EXISTS "pedidos_admin_update" ON public.shop_pedidos;
create policy pedidos_admin_update on public.shop_pedidos for all to authenticated using (shop_es_admin()) with check (shop_es_admin());

DROP POLICY IF EXISTS "pedidos_propios_insert" ON public.shop_pedidos;
create policy pedidos_propios_insert on public.shop_pedidos for all to authenticated with check (((cliente_id = auth.uid()) AND (estado = 'pendiente'::text) AND (estado_pago = 'pendiente'::text)));

DROP POLICY IF EXISTS "pedidos_propios_select" ON public.shop_pedidos;
create policy pedidos_propios_select on public.shop_pedidos for all to authenticated using ((cliente_id = auth.uid()));

DROP POLICY IF EXISTS "productos_admin_delete" ON public.shop_productos;
create policy productos_admin_delete on public.shop_productos for all to authenticated using (shop_es_admin());

DROP POLICY IF EXISTS "productos_admin_insert" ON public.shop_productos;
create policy productos_admin_insert on public.shop_productos for all to authenticated with check (shop_es_admin());

DROP POLICY IF EXISTS "productos_admin_select_todos" ON public.shop_productos;
create policy productos_admin_select_todos on public.shop_productos for all to authenticated using (shop_es_admin());

DROP POLICY IF EXISTS "productos_admin_update" ON public.shop_productos;
create policy productos_admin_update on public.shop_productos for all to authenticated using (shop_es_admin()) with check (shop_es_admin());

DROP POLICY IF EXISTS "productos_lectura_publica" ON public.shop_productos;
create policy productos_lectura_publica on public.shop_productos for all to anon, authenticated using ((activo = true));

-- ---- disparadores ----

DROP TRIGGER IF EXISTS trg_shop_ped_montos ON public.shop_pedidos;
CREATE TRIGGER trg_shop_ped_montos BEFORE UPDATE ON public.shop_pedidos FOR EACH ROW EXECUTE FUNCTION shop_proteger_montos_pedido();
DROP TRIGGER IF EXISTS trg_shop_ped_numero ON public.shop_pedidos;
CREATE TRIGGER trg_shop_ped_numero BEFORE INSERT ON public.shop_pedidos FOR EACH ROW EXECUTE FUNCTION shop_generar_numero_pedido();
DROP TRIGGER IF EXISTS trg_shop_ped_touch ON public.shop_pedidos;
CREATE TRIGGER trg_shop_ped_touch BEFORE UPDATE ON public.shop_pedidos FOR EACH ROW EXECUTE FUNCTION shop_touch_updated();
DROP TRIGGER IF EXISTS trg_shop_prod_touch ON public.shop_productos;
CREATE TRIGGER trg_shop_prod_touch BEFORE UPDATE ON public.shop_productos FOR EACH ROW EXECUTE FUNCTION shop_touch_updated();
