#!/usr/bin/env python
"""
Exporta el esquema real de la base a un archivo .sql.

Para qué: hay tablas que solo existen dentro de Supabase (nunca se escribieron
como migracion). Este script se trae el DDL generado por Postgres y lo deja en
db/ESQUEMA-COMPLETO.sql, que si es un respaldo reproducible.

Como funciona:
  1. La funcion ts_schema_dump_sql() (en la base) arma el DDL linea por linea.
  2. Este script lo lee por PostgREST con la service role, en paginas,
     para no traer 2.000 lineas de golpe a la conversacion.

Uso:  python tools/backup_esquema.py
"""
import json
import os
import sys
import urllib.request

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ENV = os.path.expanduser(r"~\AppData\Local\hermes\profiles\mysoftware\.env")
URL = "https://hnpjkaiylibjnrqgfiku.supabase.co"


def clave():
    with open(ENV, encoding="utf-8") as f:
        for linea in f:
            if linea.startswith("SUPABASE_SERVICE_ROLE="):
                return linea.split("=", 1)[1].strip().strip('"')
    sys.exit("no encontré SUPABASE_SERVICE_ROLE en el .env")


def pedir(ruta, rango=None):
    req = urllib.request.Request(URL + ruta)
    req.add_header("apikey", clave())
    req.add_header("Authorization", "Bearer " + clave())
    req.add_header("Accept", "application/json")
    if rango:
        req.add_header("Range-Unit", "items")
        req.add_header("Range", rango)
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.loads(r.read().decode())


def main():
    cabecera = [
        "-- TechStore SV · esquema completo de la base",
        "-- Generado con tools/backup_esquema.py (no editar a mano).",
        "-- Orden: secuencias, tablas, llaves, índices, RLS, políticas, disparadores,",
        "--        funciones y permisos (así se puede aplicar de corrido).",
        "-- Para reconstruir: psql -f db/ESQUEMA-COMPLETO.sql sobre una base vacía.",
        "",
    ]
    lineas = []
    pagina = 500
    desde = 0
    while True:
        trozo = pedir(
            "/rest/v1/ts_schema_dump?select=tabla,linea&order=id.asc",
            f"{desde}-{desde + pagina - 1}",
        )
        if not trozo:
            break
        for f in trozo:
            lineas.append(f["linea"] if f["linea"] is not None else "")
        if len(trozo) < pagina:
            break
        desde += pagina

    destino = os.path.join(RAIZ, "db", "ESQUEMA-COMPLETO.sql")
    with open(destino, "w", encoding="utf-8") as f:
        f.write("\n".join(cabecera + lineas) + "\n")

    print(f"escrito {destino}")
    print(f"lineas: {len(lineas)}")
    print("create table:", sum(1 for l in lineas if l.lower().startswith("create table")))
    print("create policy:", sum(1 for l in lineas if l.lower().startswith("create policy")))
    print("create function:", sum(1 for l in lineas if l.lower().startswith("create or replace function")))
    print("create trigger:", sum(1 for l in lineas if l.lower().startswith("create trigger")))


if __name__ == "__main__":
    main()
