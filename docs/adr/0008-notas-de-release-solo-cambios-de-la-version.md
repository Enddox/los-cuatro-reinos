# ADR-0008: Notas de release y changelogs solo con los cambios de su versión

- Fecha: 2026-12-24
- Estado: Aceptada
- Contexto: issue #17
- Relacionado: [GDD](../GDD.md#actualización-automática-y-versiones)

## Contexto

Las notas de release habían acumulado texto de versiones anteriores: frases como «Sin cambios en invocaciones/Espíritu ni en compresión/empaquetado», bullets del tipo «Incluye la fuente del sistema (v0.3.1)…» y secciones repetidas «Qué incluye esta demo». Ese texto hacía más largas las notas, confundía qué había cambiado realmente en la versión y se repetía en cada publicación.

## Decisión

- Las notas de release y los changelogs describen solo los cambios de esa versión.
- No se escriben frases de «sin cambios en…» ni «no cambia…»: si algo no aparece, se asume que no cambió en esa versión.
- No se repiten funcionalidades ni cambios de versiones anteriores, salvo que en la versión actual se haya modificado algo relacionado con ellos.
- No se añaden secciones acumuladas tipo «Qué incluye esta demo»; para el estado general están el README y el GDD.
- Las notas incluyen descargas, actualización básica, verificación, SHA-256 y limitaciones conocidas. El changelog incluye fecha, componente, versión, cambios y verificación.
- Los textos se escriben en UTF-8 sin BOM y se verifica que no haya doble codificación tras editar una release.

## Alternativas consideradas

- **Mantener el resumen acumulado para nuevos jugadores:** el README y la web ya cumplen ese papel; repetirlo en cada release genera ruido.
- **Editar solo las notas nuevas:** se limpiaron también las releases publicadas (sin tocar assets ni SHA-256).

## Consecuencias

- Las releases publicadas v0.1.0 a v0.4.0 se editaron para quitar el texto redundante y conservar sus descargas y hashes.
- La regla quedó escrita en `AGENTS.md` y en el flujo de publicación de la web.
