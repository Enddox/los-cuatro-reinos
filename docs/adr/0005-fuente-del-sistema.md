# ADR-0005: Fuente del sistema por defecto en toda la interfaz

- Fecha: 2026-12-24
- Estado: Aceptada
- Versión: 0.3.1 (issue #10)
- Relacionado: [GDD](../GDD.md#dirección-de-arte-y-audio)

## Contexto

La interfaz usaba fuentes góticas (Pirata One, Grenze Gotisch y Crimson Text) que daban identidad pero reducían la legibilidad de números, descripciones y textos pequeños en el HUD y en las pantallas de ajustes y actualización. Se quería mantener la identidad visual sin depender de fuentes decorativas para leer reglas.

## Decisión

- `GameStyle.title_font()`, `heading_font()` y `body_font()` usan `SystemFont` con una lista de fuentes del sistema (`Segoe UI`, `Roboto`, `Noto Sans`, `Arial`, `DejaVu Sans`, `sans-serif`) y pesos del sistema.
- Toda la interfaz usa esa fuente: títulos, botones, banner de turno, HUD, registro, pausa, panel de actualización, ajustes y texto flotante del tablero.
- Los archivos OFL de `assets/fonts/` se conservan como referencia histórica, sin uso activo, y quedan excluidos de las exportaciones (`exclude_filter`).

## Alternativas consideradas

- **Mantener las fuentes góticas y solo agrandar textos:** no resolvía la legibilidad en pantallas pequeñas ni en Android.
- **Eliminar los archivos OFL del repositorio:** se prefirió conservarlos por licencia y como referencia para una posible opción tipográfica futura.
- **Incluir una fuente propia en el paquete:** añadía peso y no era necesaria usando la fuente del sistema.

## Consecuencias

- La interfaz es legible en Windows y Android sin cargar fuentes externas.
- La estética Dark Gothic se sostiene con paleta, texturas 9-patch, marcos, ribbon y motivos góticos.
- Las fuentes no aumentan el tamaño del paquete.
