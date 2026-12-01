#!/usr/bin/env python
"""Publica TechStore SV en el dominio principal.

La fuente es C:\\mysoftware\\techstore. El sitio publico es el repo
compratelosv/compratelosv.github.io (raiz del dominio). Este script:

  1. versiona los assets (cache-busting)
  2. commitea y sube el repo de trabajo (historial y respaldo)
  3. espeja exactamente ese arbol en el repo de la raiz
  4. sube la raiz y espera a que GitHub Pages termine

Uso:
    python tools/publicar.py "mensaje del commit"
    python tools/publicar.py            # mensaje automatico
"""
import json
import os
import shutil
import subprocess
import sys
import time

TECH = r"C:\mysoftware\techstore"
RAIZ = r"C:\mysoftware\_sitio"
GH = r"C:\Program Files\GitHub CLI\gh.exe"
AUTOR = ["-c", "user.name=Leonel Portillo", "-c", "user.email=fractalconstructora.sv@gmail.com"]
# credencial por comando: el helper global apunta a un token vencido
CRED = ["-c", "credential.helper=", "-c", "credential.helper=!gh auth git-credential", "-c", "http.version=HTTP/1.1"]

# /techstore/ conserva un desvio por si quedaron enlaces viejos
DESVIO = """<!DOCTYPE html>
<html lang="es-SV">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>TechStore SV</title>
  <meta name="robots" content="noindex, nofollow">
  <link rel="canonical" href="https://compratelosv.github.io/">
  <meta http-equiv="refresh" content="0; url=/">
  <style>
    body { margin: 0; min-height: 100vh; display: grid; place-items: center;
      background: #0a0a0a; color: #e8e8e8; text-align: center;
      font-family: ui-monospace, Menlo, monospace; padding: 1.5rem; }
    a { color: #ff3300; }
  </style>
</head>
<body>
  <p>La tienda se mudó. <a href="/">Entrar a TechStore SV</a></p>
  <script>location.replace('/');</script>
</body>
</html>
"""


def sh(cmd, cwd, check=True, capture=True):
    r = subprocess.run(cmd, cwd=cwd, shell=isinstance(cmd, str), text=True,
                       capture_output=capture, encoding="utf-8", errors="replace")
    if check and r.returncode != 0:
        print("FALLO:", " ".join(cmd) if isinstance(cmd, list) else cmd)
        print((r.stdout or "") + (r.stderr or ""))
        sys.exit(1)
    return r


def rama(cwd):
    return sh(["git", "rev-parse", "--abbrev-ref", "HEAD"], cwd).stdout.strip()


def hay_cambios(cwd):
    return bool(sh(["git", "status", "--porcelain"], cwd).stdout.strip())


def subir(cwd, mensaje):
    if not hay_cambios(cwd):
        print("  sin cambios")
        return False
    sh(["git", "add", "-A"], cwd)
    sh(["git", *AUTOR, "commit", "-q", "-m", mensaje], cwd)
    sh(["git", *CRED, "push", "origin", rama(cwd)], cwd)
    return True


def esperar_pages(repo):
    for _ in range(24):
        r = sh([GH, "api", f"repos/compratelosv/{repo}/pages/builds/latest", "--jq", ".status"],
               cwd=RAIZ, check=False)
        estado = (r.stdout or "").strip()
        if estado == "built":
            return True
        if estado in ("errored", "cancelled"):
            print(f"  Pages de {repo}: {estado}")
            return False
        time.sleep(15)
    return False


def espejar():
    """Deja la raiz identica al arbol de trabajo, sin tocar .git."""
    sh(["git", "fetch", "-q", "origin"], RAIZ)
    sh(["git", "reset", "-q", "--hard", "origin/main"], RAIZ)
    sh(["git", "rm", "-rq", ".", "--quiet"], RAIZ, check=False)
    for nombre in os.listdir(RAIZ):
        if nombre == ".git":
            continue
        ruta = os.path.join(RAIZ, nombre)
        shutil.rmtree(ruta, ignore_errors=True) if os.path.isdir(ruta) else os.remove(ruta)

    # git archive del repo de trabajo -> descomprimir en la raiz
    archivo = os.path.join(RAIZ, "..", "_sitio.tar")
    with open(archivo, "wb") as f:
        subprocess.run(["git", "archive", "HEAD"], cwd=TECH, stdout=f, check=True)
    subprocess.run(["tar", "-x", "-f", archivo, "-C", RAIZ], check=True)
    os.remove(archivo)

    desvio = os.path.join(RAIZ, "techstore")
    os.makedirs(desvio, exist_ok=True)
    with open(os.path.join(desvio, "index.html"), "w", encoding="utf-8", newline="\n") as f:
        f.write(DESVIO)


def main():
    mensaje = sys.argv[1] if len(sys.argv) > 1 else "publicar: sincronizar tienda"

    print("1/4 versionando assets")
    r = sh([sys.executable, "tools/stamp_assets.py"], TECH, check=False)
    print("   " + (r.stdout or "").strip().splitlines()[0] if r.stdout else "   ok")

    print("2/4 repo de trabajo")
    subir(TECH, mensaje)

    print("3/4 espejando en la raiz")
    espejar()
    subido = subir(RAIZ, mensaje)

    print("4/4 GitHub Pages")
    if subido:
        print("   raiz:", "lista" if esperar_pages("compratelosv.github.io") else "revisar")
    else:
        print("   raiz: sin cambios, no se reconstruye")

    print("\nlisto → https://compratelosv.github.io/")


if __name__ == "__main__":
    main()
