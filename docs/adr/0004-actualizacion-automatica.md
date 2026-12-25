# ADR-0004: Actualización automática desde GitHub Releases

- Fecha: 2026-12-24
- Estado: Aceptada
- Versión: 0.3.0 (issue #8); aviso en menú en 0.3.2 (issue #13)
- Actualizada por: [ADR-0011](0011-actualizacion-con-changelog-y-reinicio-manual.md) (v0.5.1: el reinicio o instalador espera al botón del jugador)
- Relacionado: [GDD](../GDD.md#actualización-automática-y-versiones)

## Contexto

La demo se distribuye como ZIP para Windows y APK para Android, y el equipo de prueba necesita recibir correcciones sin reinstalar manualmente cada vez. No hay servidor propio ni presupuesto para uno, y el repositorio es público en GitHub.

## Decisión

- La fuente de versiones es GitHub Releases. El juego consulta la última release desde el menú y compara con la versión instalada.
- La versión publicada coincide en `project.godot` (`application/config/version`), `export_presets.cfg` (`version/name` y `version/code`) y el tag `vX.Y.Z`.
- El menú muestra `VERSIÓN ACTUAL · vX.Y.Z`. Al entrar se comprueba en segundo plano si hay novedad; si la hay, `ACTUALIZAR` pulsa, cambia de estilo y aparece el aviso `ACTUALIZACIÓN DISPONIBLE · vX.Y.Z`. Si la comprobación falla por red, el botón queda normal y no muestra error.
- La descarga tiene barra de progreso y se verifica con SHA-256. El hash viene del `digest` del asset en la API o de las líneas `SHA-256  archivo` de las notas.
- Windows: se descarga el ZIP, se extrae en `user://updates/staged` y un script de PowerShell reemplaza `LosCuatroReinos.exe`, `.pck` y `LEEME.txt` con copia de seguridad y restauración, y reabre el juego.
- Android: se descarga el APK arm64, se verifica y se abre el instalador del sistema con el permiso `REQUEST_INSTALL_PACKAGES`; el usuario confirma el diálogo.
- Una release publicada nunca se reemplaza: una corrección se publica como versión nueva. Un arreglo avanza la versión de parche; una funcionalidad nueva puede avanzar la menor.
- Cada release publica `LosCuatroReinos-X.Y.Z-windows-x64.zip` y `LosCuatroReinos-X.Y.Z-android-arm64-debug.apk` con SHA-256 en las notas.

## Alternativas consideradas

- **Actualizador propio o servidor dedicado:** coste y mantenimiento innecesarios para una demo.
- **Solo descarga manual:** obligaba a avisar a cada probador en cada corrección.
- **Actualización silenciosa en Android:** no es posible fuera de Play Store; se abre el instalador del sistema.

## Consecuencias

- Cada publicación requiere exportar Windows y Android, verificar el APK, empaquetar, calcular SHA-256 y crear la release con `gh`.
- `tests/test_update.gd` cubre versiones, parseo de release, SHA-256, descarga, extracción, script de Windows y el flujo del botón.
- El ejecutable de Windows no está firmado y SmartScreen puede avisar; la publicación en Play Store y la firma de código quedan pendientes.
