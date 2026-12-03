# Cambios

## 1.5.0 (2026-12-03)

- El resultado va primero: el paso 2 muestra el primer método que ofrece el Mac.
- El paso 3 ("Por qué") junta las dos causas del orden: el ajuste de Apple, con lo que pide, y las líneas de `~/.ssh/config`, que tienen prioridad.
- Cuatro pasos en lugar de cinco.

## 1.4.1 (2026-12-03)

- Textos: "no post-cuántico" en lugar de "clásico" para los métodos sin protección post-cuántica.

## 1.4.0 (2026-12-03)

Primera versión pública.

- Revisa el Mac en cinco pasos: programas ssh y sus métodos post-cuánticos, ajuste de Apple, primer método, origen del orden e historial.
- Modo guiado: propone una línea para `~/.ssh/config`, la prueba antes de escribirla, pide permiso, guarda una copia y verifica el resultado. Si la verificación falla, restaura el estado anterior.
- `--deshacer`: quita solo la línea del script.
- `--servidores`: comprueba qué método acuerda el Mac con cada servidor, uno a uno o con una lista.
- `--actualizaciones`: pregunta a Apple si hay actualizaciones de macOS pendientes.
- Detecta listas cerradas de métodos (por ejemplo, FIPS) y pide una confirmación especial.
- Revisa todos los ssh del Mac (Apple, Homebrew, MacPorts).
