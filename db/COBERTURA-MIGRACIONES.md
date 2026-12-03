# Cobertura de migraciones — TechStore SV

Actualizado el **3 de diciembre de 2026**, después de generar las migraciones de las tablas
que vivían solo en Supabase.

## Resumen

| | En la base | En el repositorio |
|---|---|---|
| Tablas | 93 | **93** ✔ |
| Claves foráneas | 129 | **129** ✔ |
| Políticas de acceso (RLS) | 148 | **148** ✔ |
| Disparadores | 17 | **17** ✔ |
| Secuencias | 20 | **20** ✔ |
| Funciones | 227 | **72** ⚠️ |

Lo que sigue faltando son **funciones**: 155 de 227 (las RPC del panel, del punto de venta y
de las alertas) todavía no tienen archivo propio. Las tablas ya están completas.

## Archivos nuevos (20261203)

Se generaron **desde el esquema real** de Supabase, no a mano: cada `create table`,
restricción, índice, política y disparador es el texto que devuelve Postgres al describir su
propio catálogo. Por eso coinciden exactamente con la base.

| Archivo | Tablas | Contenido |
|---|---|---|
| `20261203_18_nucleo_pedidos.sql` | 13 | catálogo, pedidos, pagos, envíos y perfiles (el corazón del sistema) |
| `20261203_19_secuencias.sql` | — | las 20 secuencias de los `bigserial` |
| `20261203_20_operacion_y_seguridad.sql` | 7 | secretos, ajustes, auditoría, respaldos, ayuda, notas |
| `20261203_21_compras_internas.sql` | 8 | departamentos, requisiciones, cotizaciones |
| `20261203_22_catalogo_y_compras.sql` | 5 | proveedores, compras, costos, stock dañado |
| `20261203_23_incidencias_y_casos.sql` | 12 | incidencias, reemplazos, reembolsos, alertas, casos |
| `20261203_24_entrega_y_custodia.sql` | 9 | paquetes, escaneos, pruebas de entrega, custodia, documentos |
| `20261203_25_mensajeria.sql` | 4 | mensajes, notificaciones, bandeja y salida de WhatsApp |
| `20261203_26_caja_y_promociones.sql` | 9 | caja, banco, datos de pago, promociones, referidos |
| `20261203_27_fiscal_y_pos.sql` | 6 | configuración fiscal, series, DTE, punto de venta, teléfonos |
| `20261203_28_marketing.sql` | 5 | campañas, contenidos, métricas, redes |
| `20261203_29_courier_c807.sql` | 3 | departamentos, municipios y agencias C807 |
| `20261203_30_tienda_legado.sql` | 8 | las tablas `shop_*` de la primera tienda |
| `20261203_31_claves_foraneas.sql` | 57 | las 106 claves foráneas de las tablas nuevas |

### Cómo están escritos

- **Idempotentes sin borrar nada**: `create table if not exists`, `create index if not
  exists` y bloques `do $$ ... if not exists (select 1 from pg_constraint ...)`. Se pueden
  aplicar sobre esta misma base sin romper nada ni perder datos.
- **No se usa `drop constraint`**: borrar una clave primaria que tiene claves foráneas
  colgando falla con el error `2BP01`. Se comprobó contra la base real; por eso los bloques
  condicionales.
- **Las claves foráneas van al final** (`31`), en un archivo aparte: entre estos dominios hay
  referencias cruzadas (incidencias ↔ entregas ↔ compras) y crear cada clave dentro de su
  archivo obligaría a un orden frágil.
- **Funciones incluidas**: cada archivo trae las funciones que usan sus políticas y
  disparadores, para que se pueda aplicar solo.

### Duplicados con archivos viejos

Cinco tablas (`ts_messages`, `ts_wa_inbox`, `ts_custody`, `ts_custody_lines`,
`ts_incident_items`) ya tenían un `create table` en migraciones de noviembre: esas versiones
eran las del desarrollo original. Como todo es idempotente, aplicar ambas no rompe nada. Si
más adelante se quiere una historia limpia, el paso es borrar el `create table` de los
archivos viejos y dejar el nuevo.

## Cómo se comprobó

1. **Comparación literal**: las 545 piezas del lote (tablas, restricciones, índices,
   políticas, disparadores) se buscaron textualmente en los archivos; **0 alteradas**.
2. **Conteo contra el catálogo**: tablas, restricciones, índices, políticas y disparadores por
   tabla cuadran con lo que informa Postgres para las 93 tablas.
3. **Referencias huérfanas**: ninguna política, disparador o restricción llama a una función
   que no exista en el repositorio (`public.X(...)` sin definición: 0).
4. **Prueba de ejecución real**: los patrones idempotentes (bloque condicional sobre clave
   primaria, sobre clave foránea, tabla existente y recreación de política) se ejecutaron
   contra la base de producción con resultado correcto y sin cambios de estado.
5. **Pendiente de verificar**: aplicar el lote completo sobre una base vacía. No hay un
   Postgres local ni un proyecto de prueba, así que la reconstrucción desde cero todavía no
   se ejecutó de punta a punta.

## Cómo regenerar todo esto

```bash
# 1. volcar el esquema (pegar antes db/_generar_dump.sql en el editor SQL de Supabase)
python tools/backup_esquema.py
# 2. las migraciones se derivan de db/ESQUEMA-COMPLETO.sql
```

El respaldo completo sigue en `db/ESQUEMA-COMPLETO.sql`.
