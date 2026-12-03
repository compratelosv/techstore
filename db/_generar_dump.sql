-- =====================================================================
-- Genera el respaldo del esquema dentro de la tabla `ts_schema_dump`.
-- Pasos:
--   1) Pegar este archivo en el editor SQL de Supabase y ejecutarlo.
--   2) En la computadora: python tools/backup_esquema.py
--      → escribe db/ESQUEMA-COMPLETO.sql con el contenido actual.
--
-- El script de Python NO puede crear objetos (PostgREST no ejecuta DDL),
-- por eso este paso se hace a mano cuando cambia el esquema.
-- =====================================================================

truncate ts_schema_dump restart identity;

-- 1) Secuencias (antes que las tablas: los defaults las referencian)
insert into ts_schema_dump (tabla, linea)
select 'secuencias', 'create sequence public.' || sequencename
   || ' start with ' || start_value || ' increment by ' || increment_by
   || ' minvalue ' || min_value || ' maxvalue ' || max_value
   || case when cycle then ' cycle' else ' no cycle' end || ';'
from pg_sequences where schemaname = 'public'
  and sequencename not like 'ts_schema_dump%' order by sequencename;

-- 2) Tablas
insert into ts_schema_dump (tabla, linea)
select c.relname, l from pg_class c join pg_namespace n on n.oid = c.relnamespace,
lateral regexp_split_to_table(
  'create table public.' || c.relname || ' (' || E'\n' ||
  (select string_agg('  ' || a.attname || ' ' || format_type(a.atttypid, a.atttypmod)
        || case when a.attnotnull then ' not null' else '' end
        || case when pg_get_expr(d.adbin, d.adrelid) is not null
                then ' default ' || pg_get_expr(d.adbin, d.adrelid) else '' end,
        E',\n' order by a.attnum)
     from pg_attribute a
     left join pg_attrdef d on d.adrelid = a.attrelid and d.adnum = a.attnum
    where a.attrelid = c.oid and a.attnum > 0 and not a.attisdropped)
  || E'\n' || ');', E'\n') as l
where n.nspname = 'public' and c.relkind = 'r' and c.relname <> 'ts_schema_dump'
order by c.relname;

-- 3) Llaves, uniques y checks
insert into ts_schema_dump (tabla, linea)
select c.relname, 'alter table public.' || c.relname || ' add constraint ' || k.conname || ' ' || pg_get_constraintdef(k.oid) || ';'
from pg_constraint k join pg_class c on c.oid = k.conrelid join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and k.contype in ('p','u','f','c') and c.relkind = 'r' and c.relname <> 'ts_schema_dump'
order by c.relname, k.conname;

-- 4) Índices propios (los de restricciones ya vienen arriba)
insert into ts_schema_dump (tabla, linea)
select c.relname, pg_get_indexdef(i.indexrelid) || ';'
from pg_index i join pg_class c on c.oid = i.indrelid join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and c.relkind = 'r' and c.relname <> 'ts_schema_dump'
  and not exists (select 1 from pg_constraint k where k.conindid = i.indexrelid)
order by c.relname, 2;

-- 5) RLS y políticas
insert into ts_schema_dump (tabla, linea)
select c.relname, 'alter table public.' || c.relname || ' enable row level security;'
from pg_class c join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and c.relkind = 'r' and c.relrowsecurity and c.relname <> 'ts_schema_dump'
order by c.relname;

insert into ts_schema_dump (tabla, linea)
select p.tablename,
  'create policy ' || quote_ident(p.policyname) || ' on public.' || quote_ident(p.tablename)
  || case p.cmd when 'r' then ' for select' when 'a' then ' for insert' when 'w' then ' for update'
                when 'd' then ' for delete' else ' for all' end
  || ' to ' || array_to_string(p.roles, ', ')
  || coalesce(' using (' || p.qual || ')', '')
  || coalesce(' with check (' || p.with_check || ')', '') || ';'
from pg_policies p where p.schemaname = 'public'
order by p.tablename, p.policyname;

-- 6) Disparadores
insert into ts_schema_dump (tabla, linea)
select c.relname, pg_get_triggerdef(t.oid) || ';'
from pg_trigger t join pg_class c on c.oid = t.tgrelid join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and not t.tgisinternal and c.relname <> 'ts_schema_dump'
order by c.relname, t.tgname;

-- 7) Funciones
insert into ts_schema_dump (tabla, linea)
select 'funciones', pg_get_functiondef(f.oid) || ';'
from pg_proc f join pg_namespace n on n.oid = f.pronamespace
where n.nspname = 'public' and f.prokind in ('f','p')
  and not exists (select 1 from pg_depend d where d.objid = f.oid and d.deptype = 'e')
order by f.proname;

-- 8) Permisos vigentes (para que al reconstruir la app funcione igual)
insert into ts_schema_dump (tabla, linea)
select 'permisos', 'grant execute on function public.' || f.proname || '(' || pg_get_function_identity_arguments(f.oid) || ') to authenticated;'
from pg_proc f join pg_namespace n on n.oid = f.pronamespace
where n.nspname = 'public' and f.prokind in ('f','p')
  and not exists (select 1 from pg_depend d where d.objid = f.oid and d.deptype = 'e')
  and has_function_privilege('authenticated', f.oid, 'execute')
order by f.proname;

insert into ts_schema_dump (tabla, linea)
select 'permisos', 'grant select, insert, update, delete on public.' || c.relname || ' to authenticated;'
from pg_class c join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and c.relkind = 'r' and c.relname <> 'ts_schema_dump'
  and has_table_privilege('authenticated', c.oid, 'select')
order by c.relname;

-- La tabla de trabajo queda cerrada: solo la service role la lee
alter table ts_schema_dump enable row level security;
revoke all on ts_schema_dump from anon, authenticated;

select (select count(*) from ts_schema_dump) as lineas,
       (select count(distinct tabla) from ts_schema_dump) as bloques;
