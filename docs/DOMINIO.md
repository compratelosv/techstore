# Dominio propio — plan de conexión

Estado: **dominio aún no comprado**. Verificado el 2026-11-30.

## Disponibilidad (RDAP de Verisign, fuente autoritativa)

| Dominio | Estado |
|---|---|
| `compratelo.com` | **Registrado** desde 1998, pago hasta sep-2027, registrador Cloudflare, **sitio activo** ("Compratelo – Encuentra y compara los mejores productos"). No es opción. |
| **`compratelosv.com`** | **LIBRE** — sin registro ni DNS. Es el candidato. |
| `compratelosv.store` | Registrado por un tercero. |
| `compratelosv.sv` | Sin dato público: el registro `.sv` (SVNet) no publica RDAP. |

## Registrador elegido: Cloudflare

| Concepto | Valor verificado (pricing.registrar.cloudflare.com) |
|---|---|
| Registro `.com` | **$10.46** |
| Renovación | **$10.46** (a costo, sin subas) |
| WHOIS | Oculto al público, incluido |

La compra la hace el dueño de la cuenta (no se manejan datos de tarjeta desde el agente).

## Secuencia de conexión (orden importante)

El orden elegido evita que la tienda quede caída mientras propaga el DNS: **primero DNS, después
declarar el dominio en el repositorio**. Si se declara antes, GitHub redirige la dirección vieja a
un dominio que todavía no resuelve.

1. **DNS en Cloudflare** (zona `compratelosv.com`):
   - `A @ 185.199.108.153`
   - `A @ 185.199.109.153`
   - `A @ 185.199.110.153`
   - `A @ 185.199.111.153`
   - `CNAME www → compratelosv.github.io`
   - Proxy (nube naranja) **desactivado** al inicio: GitHub Pages debe emitir el certificado.
2. **Comprobar resolución** (`nslookup` / RDAP inverso).
3. **GitHub**: repo `compratelosv/techstore` → Settings → Pages → Custom domain
   `compratelosv.com`. Queda un archivo `CNAME` en la raíz de la rama.
4. **HTTPS**: esperar el certificado de GitHub (minutos) y activar "Enforce HTTPS".
5. **Dependencias a actualizar** (si no, quedan apuntando a la dirección vieja):
   - Supabase → Authentication → URL Configuration: *Site URL* y *Redirect URLs*.
   - Secreto `SITE_URL` de las Edge Functions (lo usa Wompi).
6. **Pruebas**: tienda, login en `staff.html`, rastreo público, confirmación de correo y una compra.

## Lo que ya está preparado

- Los enlaces internos usan `location.origin` (commit `26ba337`): enlace de referidos, mensaje de
  credenciales del panel y aviso de citas. Al cambiar de dominio no queda nada roto.
- No hay rutas absolutas del tipo `/algo` en el HTML: todo es relativo.

## Notas

- La tienda vive en el repo `techstore`, no en el repo raíz `compratelosv.github.io`.
  Al declarar el dominio en `techstore`, el sitio pasa a servirse en la **raíz** del dominio
  (`compratelosv.com/` → `index.html`), no en `/techstore/`.
- Mientras el DNS propaga, la dirección actual sigue funcionando.
