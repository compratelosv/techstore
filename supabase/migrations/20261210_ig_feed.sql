-- =====================================================================
-- FEED DE INSTAGRAM · caché ts_ig_media (2026-12-10)
-- La edge function `ig-feed` rellena esta tabla con las últimas fotos
-- públicas de la cuenta y la lee como caché de 1 hora. Nadie la lee por
-- la API pública: solo la edge function (service role) la toca.
-- =====================================================================

create table if not exists public.ts_ig_media (
  id bigint generated always as identity primary key,
  ig_media_id text not null unique,
  media_type text not null default 'IMAGE',
  media_url text,
  thumbnail_url text,
  permalink text,
  caption text,
  taken_at timestamptz,
  position integer not null default 0,
  fetched_at timestamptz not null default now()
);

alter table public.ts_ig_media enable row level security;

-- Sin políticas: 0 filas por API (anon y authenticated). Igual que ts_secrets.
