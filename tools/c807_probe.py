#!/usr/bin/env python3
"""Descubre el método de autenticación de la API de C807 (Xpress).

La documentación oficial no explica cómo autenticarse: todas las rutas
responden 401. Este script prueba los esquemas habituales contra el endpoint
de catálogo (el más liviano) y reporta cuál devuelve 200.

Lee las credenciales de las variables de entorno C807_USUARIO y C807_CLAVE
(o del .env del perfil de Hermes).

Uso:
    python tools/c807_probe.py
"""
from __future__ import annotations

import base64
import json
import os
import re
import ssl
import sys
import urllib.error
import urllib.parse
import urllib.request

BASE = "https://app.c807.com/guia.php"
PROBE_PATH = "/catalogo/departamento"
ENV_FILE = os.path.expanduser(
    r"~/AppData/Local/hermes/profiles/mysoftware/.env"
)


def load_env() -> dict[str, str]:
    cfg: dict[str, str] = {}
    if os.path.exists(ENV_FILE):
        for line in open(ENV_FILE, encoding="utf-8", errors="ignore"):
            m = re.match(r"\s*([A-Z0-9_]+)\s*=\s*(.+?)\s*$", line)
            if m:
                cfg[m.group(1)] = m.group(2).strip().strip('"').strip("'")
    for k in ("C807_USUARIO", "C807_CLAVE", "C807_SEDE"):
        if os.environ.get(k):
            cfg[k] = os.environ[k]
    return cfg


def call(path: str, headers: dict[str, str] | None = None) -> tuple[int | None, str]:
    req = urllib.request.Request(BASE + path, headers=headers or {})
    try:
        with urllib.request.urlopen(req, timeout=25) as r:
            return r.status, r.read()[:400].decode("utf-8", "ignore")
    except urllib.error.HTTPError as e:
        return e.code, e.read()[:200].decode("utf-8", "ignore")
    except Exception as e:  # red, DNS, TLS
        return None, f"{type(e).__name__}: {e}"


def schemes(user: str, pwd: str) -> list[tuple[str, dict[str, str]]]:
    b64 = base64.b64encode(f"{user}:{pwd}".encode()).decode()
    pwd_b64 = base64.b64encode(pwd.encode()).decode()
    return [
        ("HTTP Basic (usuario:clave)", {"Authorization": "Basic " + b64}),
        ("Basic con base64 de la clave sola", {"Authorization": "Basic " + pwd_b64}),
        ("Bearer con la clave", {"Authorization": "Bearer " + pwd}),
        ("X-Auth-Token", {"X-Auth-Token": pwd}),
        ("X-Api-Key", {"X-Api-Key": pwd}),
        ("Api-Key", {"Api-Key": pwd}),
        ("Token (cabecera)", {"Token": pwd}),
        ("Authorization: clave directa", {"Authorization": pwd}),
        ("usuario/clave por query string", {}),  # se completa abajo
    ]


def main() -> int:
    cfg = load_env()
    user = cfg.get("C807_USUARIO", "")
    pwd = cfg.get("C807_CLAVE", "")

    print("== sonda de autenticación C807 ==")
    sin_auth, body0 = call(PROBE_PATH)
    print(f"sin credenciales: HTTP {sin_auth}")

    if not user or not pwd:
        print("\nFALTAN CREDENCIALES en C807_USUARIO / C807_CLAVE")
        print("Pegalas en ~/Desktop/credenciales-c807.txt y volvé a correr.")
        return 2

    print(f"usuario: {user[:3]}*** ({len(user)} car.) · clave: {len(pwd)} car.\n")

    ok = False
    for nombre, hdrs in schemes(user, pwd):
        path = PROBE_PATH
        if not hdrs:
            q = urllib.parse.urlencode({"usuario": user, "clave": pwd})
            path = f"{PROBE_PATH}?{q}"
        status, body = call(path, hdrs)
        marca = "  <-- FUNCIONA" if status == 200 else ""
        print(f"{nombre:38s} HTTP {status}{marca}")
        if status == 200:
            ok = True
            print("   respuesta:", body[:220].replace("\n", " "))
            print("\nGuarda este método: es el que usarán las Edge Functions.")

    if not ok:
        print("\nNingún esquema funcionó. Todas las variantes dan 401/otro.")
        print("Hay que pedir al ejecutivo de ventas de C807:")
        print("  · el método de autenticación de guia.php")
        print("  · si las credenciales del portal son las mismas de la API")
        print("  · si la API requiere habilitación por contrato")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
