# ADR-0011: Actualización con changelog visible y reinicio manual

- Fecha: 2026-12-25
- Estado: Aceptada
- Versión: 0.5.1 (issue #29)
- Relacionado: [GDD](../GDD.md#actualización-automática-y-versiones) · [ADR-0004](0004-actualizacion-automatica.md)

## Contexto

Hasta la v0.5.0, en Windows el actualizador se lanzaba en cuanto terminaba la descarga y el juego se cerraba solo para instalar la versión nueva. En Android ocurría algo parecido: el instalador del sistema se abría al terminar la descarga. El jugador no tenía tiempo de leer el changelog en el panel de actualización.

## Decisión

- Después de descargar, verificar con SHA-256 y preparar la actualización (extraer el ZIP en Windows), el panel **no aplica nada ni cierra el juego**.
- El panel sigue abierto con el resumen de novedades en un área desplazable (hasta 30 líneas del changelog de la release) y un botón primario:
  - `REINICIAR` en Windows: lanza el actualizador de PowerShell, espera el cierre del juego, reemplaza los archivos y abre la versión nueva.
  - `INSTALAR` en Android: abre el instalador del sistema para que el usuario confirme.
- `CERRAR` sigue disponible tras terminar la descarga y devuelve al menú sin instalar nada.
- Si el actualizador o el instalador fallan al pulsar el botón, el panel muestra el error y vuelve a habilitar el botón para reintentar.
- Los tests usan el mismo punto de entrada del botón: el override de aplicación se ejecuta al pulsar `REINICIAR`/`INSTALAR`, no al terminar la descarga.

Esta decisión sustituye el momento de aplicar la actualización descrito en [ADR-0004](0004-actualizacion-automatica.md). El resto de ADR-0004 (fuente GitHub Releases, SHA-256, script de Windows, instalador de Android y política de versiones) sigue vigente.

## Alternativas consideradas

- **Mantener el reinicio automático con una espera mayor:** seguía cerrando el juego sin que el jugador decidiera cuándo.
- **Abrir el changelog en el navegador:** sacaba al jugador del panel y dependía de tener navegador; el panel ya mostraba las novedades.
- **Mostrar solo 6 líneas de novedades:** se quedaba corto para releases con varios cambios; se amplió a 30 líneas con desplazamiento.

## Consecuencias

- El jugador decide cuándo reiniciar o instalar después de leer las novedades.
- El archivo descargado y, en Windows, la carpeta `user://updates/staged` permanecen preparados hasta que se pulsa el botón o se cierra el panel.
- `tests/test_update.gd` cubre los flujos de Windows y Android: la actualización espera al botón, el changelog completo es visible y pulsar aplica una sola vez.
- El panel de actualización tiene ahora un área de novedades con scroll y dos botones (`CERRAR` y `REINICIAR`/`INSTALAR`).
