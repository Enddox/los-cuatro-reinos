# ADR-0013: Salas guardadas con código local y apertura automática de puerto por UPnP

- Fecha: 2026-12-25
- Estado: Aceptada
- Versión: 0.6.0 (issue #35)
- Relacionado: [GDD](../GDD.md#en-línea-y-desconexiones)

## Contexto

Para unirse a una partida en línea había que escribir la IP y el puerto del anfitrión cada vez. Se descartó montar un VPS o un directorio central para esta demo: el objetivo era guardar las salas en el propio equipo, compartirlas con un código corto y evitar que el anfitrión tuviera que abrir el puerto del router a mano cuando el router lo permita.

## Decisión

- **Salas guardadas locales**: botón `SALAS GUARDADAS` en el menú, persistencia en `user://saved_rooms.json` con versión, escritura atómica (`.tmp` + `.bak`) y validación al cargar. Cada sala guarda nombre, IP, puerto, código canónico y último uso; se ordena por uso reciente, se limita a 30 y se actualiza si se añade la misma IP y puerto.
- **Código de sala sin servidor**: `REINOS-XXXX-XXXX-XXXX` (12 caracteres en Crockford Base32 sin caracteres ambiguos) con 4 bytes de IPv4, 2 de puerto y 1 de CRC-8. Se acepta en minúsculas, con o sin prefijo y con guiones o espacios. Un checksum inválido o una IP/puerto fuera de rango se rechazan con un mensaje claro.
- **Añadir y unirse**: el campo de `SALAS GUARDADAS` acepta tanto el código como `IP:puerto` (puerto 7777 por defecto). Al pulsar `UNIRSE` se rellenan los campos de conexión directa existentes y se usa el flujo ENet actual; la conexión directa por IP sigue disponible.
- **Apertura automática del puerto**: al crear partida, el anfitrión intenta mapear el puerto UDP con la clase `UPNP` de Godot (descubrimiento de 1 s, mapeo con caducidad de 1 hora). Si funciona, el código usa la IP externa que devuelve el router y la sala muestra `UPnP activo`.
- **Respaldo si UPnP falla**: si no hay router compatible, el puerto se rechaza o no se obtiene una IPv4 externa, la sala muestra `UPnP no disponible`, el código usa la IP local y se avisa de que hay que abrir el puerto UDP en el router para jugar por Internet. El mapeo se cierra al salir de la sala, volver al menú o cerrar el juego.
- **Compartir**: la sala de espera del anfitrión muestra el código y un botón `COPIAR CÓDIGO` que lo copia al portapapeles.
- **Límites**: el código solo admite IPv4; no es secreto (quien lo tiene puede leer la IP y el puerto) y no hay descubrimiento público de salas. La Prueba local PVP y la conexión directa no cambian.

## Alternativas consideradas

- **Directorio central o VPS:** permitía listas públicas y códigos de 4–6 caracteres, pero exigía servidor, dominio y mantenimiento; se descartó para esta demo.
- **Código sin checksum:** más corto, pero un error al dictarlo o copiarlo podía guardar una IP equivocada sin aviso.
- **Guardar solo la IP y el puerto:** funcionaba, pero seguía obligando a dictar o copiar una IP larga.
- **Confiar solo en UPnP:** muchos routers lo tienen desactivado o el anfitrión está detrás de CGNAT; se añadió el respaldo de IP local con aviso.

## Consecuencias

- El menú incorpora `SALAS GUARDADAS`, y la sala de espera del anfitrión muestra el código y el estado de UPnP.
- `RoomCode`, `SavedRoomsStore` y `PortMapper` están cubiertos por pruebas unitarias y de interfaz en `tests/test_tactics.gd`.
- Para jugar entre países sigue haciendo falta que el router del anfitrión permita UPnP o abrir el puerto UDP manualmente; si no, quedan pendientes el relay o un servicio gestionado.
- Los tests no abren puertos reales: la interfaz usa un resultado de UPnP inyectable y `PortMapper` valida el puerto antes de tocar la red.
