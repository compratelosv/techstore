# Base de datos — cómo se versiona

Hay dos caminos y conviene no confundirlos:

1. **Migraciones** (`supabase/migrations/*.sql`) — el paso a paso de cada cambio: qué se
   creó, por qué y en qué orden. Es lo que se lee para entender el sistema.
2. **Respaldo del esquema** (`db/ESQUEMA-COMPLETO.sql`) — la foto completa de cómo está
   hoy la base: secuencias, tablas, llaves, índices, RLS, políticas, disparadores,
   funciones y permisos. Sirve para reconstruir desde cero, no para leer historia.

## Regenerar el respaldo

PostgREST no ejecuta DDL, así que la foto se arma en dos pasos:

1. Pegar `db/_generar_dump.sql` en el editor SQL de Supabase y ejecutarlo (deja todo en
   la tabla interna `ts_schema_dump`).
2. En la computadora: `python tools/backup_esquema.py` → reescribe `db/ESQUEMA-COMPLETO.sql`.

Hacerlo cada vez que cambie el esquema; si no, el respaldo queda viejo.

## Qué falta

`COBERTURA-MIGRACIONES.md` lista las tablas que ya tienen migración y las que existen
solo en Supabase. Las de la segunda lista están respaldadas por la foto, pero sin historia
escrita.
