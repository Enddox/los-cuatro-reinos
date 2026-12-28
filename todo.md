# TODO — Los Cuatro Reinos

## Game Master (aplazado por ahora)

El Game Master queda para el final; falta decidir:

- Asiento de GM en la sala (¿el anfitrión puede ser GM, jugador o solo servidor?).
- Herramientas del GM:
  - Controlar enemigos y NPCs de la escena (mover, atacar, invocar, saltar turno).
  - Desplegar o retirar refuerzos, ajustar PV y estadísticas, desbloquear o editar terreno.
  - Narrar: notas, mensajes a los jugadores, niebla y descubrimiento.
- Reglas tipo D&D: tiradas de habilidad con atributos, condiciones, experiencia y botín,
  eventos narrados fuera de turno.
- Papel del GM en la victoria o derrota (encuentros ajustables, moralejas, huida).
- Autoridad de red: el GM arbitra desde el servidor o como cliente con permisos.

## Otros pendientes

- Guardado/persistencia de partidas en línea y reconexión tras reiniciar la app (la
  reconexión de la misma sesión cliente durante una pausa por desconexión ya funciona).
- Firma de código del ejecutable de Windows (el actualizador no firma; Windows SmartScreen
  puede avisar al abrir la primera descarga) y publicación en Play Store para actualizaciones
  automáticas sin diálogo del instalador en Android.
- Invitación sin abrir puertos: UPnP, relay, servidor dedicado headless o código de sala.
- Nombres de jugador y personajes personalizados en la sala.
- **Reclutamiento fuera de batalla**: el jugador decidió que reclutar no ocurra en combate.
  Falta diseñarlo entre encuentros (campamento o posada, coste en oro, límite de NPCs
  reclutados por héroe, cuántos puede manejar cada jugador en la siguiente batalla). Las
  constantes de Mercenario siguen en `adventure_data.gd` como reserva.
- Más razas, clases y habilidades: ahora cada clase tiene una (Guerrero: Segundo aliento;
  Arquero: Disparo certero; Mago: Invocar Espíritu). Queda pendiente añadir más habilidades
  por clase, costes de maná o PV, niveles y una lista de invocaciones por escuela de magia.
- IA enemiga y aliada con magos que invoquen, uso de habilidades y dificultad escalable.
- Orden por Destreza: ya usa `d20 + Destreza` al inicio con repetición de empates; falta
  retrasar o adelantar turno, reacciones y bonos por equipo o arma. Las decisiones de
  tiradas activas, 1/20 natural, ataque con d20 y XP de enemigos quedan pendientes con el
  equipo (ver ADR-0015, GDD y QA).
- **Evolución y clases de Rango 2 (aplazado)**: las seis clases base de Rango 1 ya están
  implementadas (Guerrero, Mago, Pícaro, Arquero, Lancer y Healer); falta diseñar el sistema
  de evolución, los requisitos y las clases especializadas de Rango 2.
- IA enemiga usando habilidades de las clases nuevas (Pícaro, Lancer, Healer) y roster enemigo
  con las seis clases.
- Mapas procedurales más grandes o irregulares, niebla y objetivos (escoltar, sobrevivir).
- Sonidos y animaciones propias para invocación y muerte.
- Música y ambiente en la sala y durante el turno enemigo.

## Salas guardadas y códigos de sala (aplazado para mucho más adelante)

Se probaron antes de la v0.6.0 actual y se retiraron porque la apertura automática del puerto con UPnP
bloqueaba `CREAR PARTIDA` entre 2 y 5 segundos sin feedback de carga. Queda pendiente para
más adelante:

- Libreta local de salas guardadas (`user://saved_rooms.json`) con botones UNIRSE y ELIMINAR.
- Código de sala sin servidor central: `REINOS-XXXX-XXXX-XXXX` con IPv4, puerto y CRC-8;
  añadir también por `IP:puerto`.
- Botón COPIAR CÓDIGO en la sala del anfitrión y apertura automática del puerto UDP por UPnP
  con aviso claro y respaldo manual si falla.
- Cualquier apertura de puerto o búsqueda de red debe mostrar un indicador de carga y no
  bloquear la interfaz; si tarda, debe poder cancelarse.
