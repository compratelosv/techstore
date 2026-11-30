# Ideas pendientes (no aprobadas, no implementadas)

> Buzón de ideas que Leonel pidió guardar sin construir nada todavía.
> Ninguna de estas está en el roadmap ni tiene fecha.

---

## 1. App installable para el transportista (PWA)

**Fecha anotada:** 30 de noviembre de 2026
**Estado:** idea guardada, sin decidir

### Qué se planteó

En lugar de que el repartidor entre a `staff.html` desde el navegador del teléfono,
tener una app que instale y abra directo en sus entregas.

### Vía recomendada: PWA (app web instalable)

No es una app nativa. Es el mismo panel con tres agregados:

- archivo de manifiesto (nombre, ícono, color)
- service worker con el armazón en caché
- pantallas en modo aplicativo, sin barra del navegador

Se instala desde Chrome tocando "Instalar app". **No pasa por Play Store**, no hay
cuenta de desarrollador ni revisión de tienda, y los cambios publicados llegan solos.

### Lo que ganaría el repartidor

- ícono propio y apertura a pantalla completa
- cámara y escaneo más estables que en pestaña del navegador
- **modo sin señal**: escanea en bodega o sótano sin datos y sincroniza al volver
  (esto hoy no existe; es el mayor salto de calidad y también el trabajo más delicado)
- aviso de nueva entrega en el teléfono
- arranque directo en sus entregas

### Costos y límites

- si no se retira la web actual, hay que mantener las dos entradas funcionando
- una PWA no puede leer QR en segundo plano ni instalar sin pasar por el navegador;
  si eso fuera indispensable, ya sería app nativa (Kotlin/Swift, cuenta de tienda,
  dos versiones que mantener)
- en iPhone la instalación desde Safari es más incómoda, aunque funciona

### Pendientes antes de decidir

1. ¿Se retira la página web del repartidor o conviven las dos?
2. ¿El modo sin señal entra en la primera versión o queda para después?

### Cómo se retomaría

La skill `installable-pwa` tiene el procedimiento completo (manifiesto, service worker,
caché y aviso de instalación). El panel ya funciona: el trabajo es la capa de
instalación y, si se incluye, la cola de escaneos offline.
