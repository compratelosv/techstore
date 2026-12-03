-- =====================================================================
-- MARKETING  ·  5 tablas
-- =====================================================================
-- Generado por `tools/generar_migraciones.py` desde db/ESQUEMA-COMPLETO.sql:
-- el texto es el que devuelve Postgres al describir su propio catálogo.
--
-- Tablas: ts_campaigns, ts_content, ts_content_ideas, ts_content_metrics, ts_social_stats
-- Idempotente sin borrar nada (create ... if not exists y bloques condicionales).
-- =====================================================================


-- ---- funciones que usan estas tablas (RLS y disparadores) ----

CREATE OR REPLACE FUNCTION public.ts_is_marketing()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select exists (
    select 1 from ts_profiles p
     where p.id = auth.uid()
       and p.role in ('admin','community_manager')
  );

-- ---- tablas ----

CREATE TABLE IF NOT EXISTS public.ts_campaigns (
  id uuid not null default gen_random_uuid(),
  name text not null,
  objective text,
  starts_on date,
  ends_on date,
  status text not null default 'planeada'::text,
  color text default '#6366f1'::text,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_content (
  id uuid not null default gen_random_uuid(),
  code text not null default ('MK-'::text || lpad((nextval('ts_content_seq'::regclass))::text, 5, '0'::text)),
  title text not null,
  kind text not null default 'producto'::text,
  status ts_content_status not null default 'idea'::ts_content_status,
  networks text[] not null default ARRAY['instagram'::text],
  product_id uuid,
  campaign_id uuid,
  hook text,
  body text,
  cta text,
  hashtags text,
  template text default 'precio'::text,
  media_url text,
  scheduled_for timestamp with time zone,
  published_at timestamp with time zone,
  published_url text,
  notes text,
  created_by uuid,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_content_ideas (
  id uuid not null default gen_random_uuid(),
  text text not null,
  tags text,
  used boolean not null default false,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_content_metrics (
  id uuid not null default gen_random_uuid(),
  content_id uuid not null,
  network text not null,
  measured_on date not null default CURRENT_DATE,
  reach integer not null default 0,
  likes integer not null default 0,
  comments integer not null default 0,
  saves integer not null default 0,
  shares integer not null default 0,
  clicks integer not null default 0
);

CREATE TABLE IF NOT EXISTS public.ts_social_stats (
  network text not null,
  followers integer,
  followers_at date,
  posts_count integer,
  api_status text not null default 'sin_conectar'::text,
  api_key_ref text,
  last_post_at date,
  notes text,
  updated_at timestamp with time zone not null default now()
);

-- ---- claves primarias, únicas y de control ----

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_campaigns_pkey'
                 and conrelid = 'public.ts_campaigns'::regclass) then
    alter table public.ts_campaigns add constraint ts_campaigns_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_campaigns_status_check'
                 and conrelid = 'public.ts_campaigns'::regclass) then
    alter table public.ts_campaigns add constraint ts_campaigns_status_check CHECK ((status = ANY (ARRAY['planeada'::text, 'activa'::text, 'cerrada'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_content_code_key'
                 and conrelid = 'public.ts_content'::regclass) then
    alter table public.ts_content add constraint ts_content_code_key UNIQUE (code);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_content_kind_check'
                 and conrelid = 'public.ts_content'::regclass) then
    alter table public.ts_content add constraint ts_content_kind_check CHECK ((kind = ANY (ARRAY['producto'::text, 'promo'::text, 'educativo'::text, 'prueba'::text, 'detras'::text, 'aviso'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_content_pkey'
                 and conrelid = 'public.ts_content'::regclass) then
    alter table public.ts_content add constraint ts_content_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_content_template_check'
                 and conrelid = 'public.ts_content'::regclass) then
    alter table public.ts_content add constraint ts_content_template_check CHECK ((template = ANY (ARRAY['precio'::text, 'nuevo'::text, 'oferta'::text, 'solo_foto'::text, 'texto'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_content_ideas_pkey'
                 and conrelid = 'public.ts_content_ideas'::regclass) then
    alter table public.ts_content_ideas add constraint ts_content_ideas_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_content_metrics_content_id_network_measured_on_key'
                 and conrelid = 'public.ts_content_metrics'::regclass) then
    alter table public.ts_content_metrics add constraint ts_content_metrics_content_id_network_measured_on_key UNIQUE (content_id, network, measured_on);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_content_metrics_network_check'
                 and conrelid = 'public.ts_content_metrics'::regclass) then
    alter table public.ts_content_metrics add constraint ts_content_metrics_network_check CHECK ((network = ANY (ARRAY['instagram'::text, 'facebook'::text, 'tiktok'::text, 'whatsapp'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_content_metrics_pkey'
                 and conrelid = 'public.ts_content_metrics'::regclass) then
    alter table public.ts_content_metrics add constraint ts_content_metrics_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_social_stats_api_status_check'
                 and conrelid = 'public.ts_social_stats'::regclass) then
    alter table public.ts_social_stats add constraint ts_social_stats_api_status_check CHECK ((api_status = ANY (ARRAY['sin_conectar'::text, 'credencial_guardada'::text, 'conectada'::text, 'token_vencido'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_social_stats_network_check'
                 and conrelid = 'public.ts_social_stats'::regclass) then
    alter table public.ts_social_stats add constraint ts_social_stats_network_check CHECK ((network = ANY (ARRAY['instagram'::text, 'facebook'::text, 'tiktok'::text, 'whatsapp'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_social_stats_pkey'
                 and conrelid = 'public.ts_social_stats'::regclass) then
    alter table public.ts_social_stats add constraint ts_social_stats_pkey PRIMARY KEY (network);
  end if;
end $$;

-- ---- índices ----

CREATE INDEX IF NOT EXISTS ts_content_sched_idx ON public.ts_content USING btree (scheduled_for);
CREATE INDEX IF NOT EXISTS ts_content_status_idx ON public.ts_content USING btree (status);

-- ---- seguridad por fila ----

ALTER TABLE public.ts_campaigns ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_content ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_content_ideas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_content_metrics ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_social_stats ENABLE ROW LEVEL SECURITY;

-- ---- políticas de acceso ----

DROP POLICY IF EXISTS "ts_campaigns_all" ON public.ts_campaigns;
create policy ts_campaigns_all on public.ts_campaigns for all to authenticated using (ts_is_marketing()) with check (ts_is_marketing());

DROP POLICY IF EXISTS "ts_content_all" ON public.ts_content;
create policy ts_content_all on public.ts_content for all to authenticated using (ts_is_marketing()) with check (ts_is_marketing());

DROP POLICY IF EXISTS "ts_content_ideas_all" ON public.ts_content_ideas;
create policy ts_content_ideas_all on public.ts_content_ideas for all to authenticated using (ts_is_marketing()) with check (ts_is_marketing());

DROP POLICY IF EXISTS "ts_content_metrics_all" ON public.ts_content_metrics;
create policy ts_content_metrics_all on public.ts_content_metrics for all to authenticated using (ts_is_marketing()) with check (ts_is_marketing());

DROP POLICY IF EXISTS "ts_social_stats_all" ON public.ts_social_stats;
create policy ts_social_stats_all on public.ts_social_stats for all to authenticated using (ts_is_marketing()) with check (ts_is_marketing());
