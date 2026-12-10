#!/usr/bin/env python
"""Conecta Instagram a la tienda: intercambia un token corto por uno de larga
duración y localiza el ID de la cuenta de Instagram Business vinculada a la página.

Los tres valores se sacan de Meta (developers.facebook.com):
  1. APP_ID       -> App settings -> Basic -> App ID (numérico)
  2. APP_SECRET   -> App settings -> Basic -> App Secret
  3. TOKEN_CORTO  -> Graph API Explorer, permisos:
                     instagram_basic, pages_show_list, pages_read_engagement
                     (genera el token con tu usuario; dura ~1-2 h)

Uso:
    python tools/meta_ig_setup.py <APP_ID> <APP_SECRET> <TOKEN_CORTO>

Salida: el token de larga duración (60 días) y el ID de la cuenta de Instagram.
Ese token se pega en Panel -> Configuración -> Redes y APIs -> Instagram -> Token.
"""
import json
import sys
import urllib.parse
import urllib.request

GRAPH = "https://graph.facebook.com/v25.0"


def get(url: str):
    with urllib.request.urlopen(url, timeout=30) as r:
        return json.loads(r.read().decode("utf-8"))


def main() -> int:
    if len(sys.argv) != 4:
        print(__doc__)
        return 2
    app_id, app_secret, short = sys.argv[1], sys.argv[2], sys.argv[3]

    # 1) token corto -> token de larga duración (60 días)
    ex = get(
        f"{GRAPH}/oauth/access_token"
        f"?grant_type=fb_exchange_token"
        f"&client_id={urllib.parse.quote(app_id)}"
        f"&client_secret={urllib.parse.quote(app_secret)}"
        f"&fb_exchange_token={urllib.parse.quote(short)}"
    )
    if "access_token" not in ex:
        print("No se pudo intercambiar el token:", json.dumps(ex, ensure_ascii=False))
        return 1
    long_token = ex["access_token"]
    dias = int(ex.get("expires_in", 0)) / 86400 if ex.get("expires_in") else 0
    print(f"Token de larga duración: ~{dias:.0f} días")

    # 2) páginas y cuenta de Instagram vinculada
    acc = get(
        f"{GRAPH}/me/accounts"
        f"?fields=id,name,instagram_business_account{{id,username,name}}"
        f"&access_token={urllib.parse.quote(long_token)}"
    )
    for page in acc.get("data", []):
        ig = page.get("instagram_business_account")
        if ig:
            print("\nPágina:", page.get("name"), f"({page.get('id')})")
            print("Instagram:", ig.get("username"), f"(id {ig.get('id')})")
            print("\n--- Copiar al panel ---")
            print("Token de acceso:", long_token)
            print("ID de la cuenta de Instagram:", ig.get("id"))
            return 0

    print("\nNo se encontró una cuenta de Instagram Business vinculada a ninguna página.")
    print("Páginas visibles:", json.dumps(acc, ensure_ascii=False))
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
