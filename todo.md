# TODO — Los Cuatro Reinos

## Game Master (aplazado por ahora)

El Game Master queda para el final; falta decidir:

- Asiento de GM en la sala (¿el anfitrión puede ser GM, jugador o solo servidor?).
- Herramientas del GM:
  - Controlar enemigos y NPCs de la escena (mover, atacar, invocar, saltar turno).
  - Desplegar o retirar refuerzos, ajustar PV y estadísticas, desbloquear o editar terreno.
  - Narrar: notas, mensajes a los jugadores, niebla y descubrimiento.
- Reglas tipo D&D: iniciativa con dados, tiradas de habilidad, condiciones, experiencia y
  botín, eventos narrados fuera de turno.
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
- Iniciativa avanzada: ahora es fija y determinista por raza y clase (`INIC`); falta añadir
  tiradas de dados, desempates configurables, retrasar o adelantar turno, reacciones y bonos
  por equipo o arma.
- Mapas procedurales más grandes o irregulares, niebla y objetivos (escoltar, sobrevivir).
- Sonidos y animaciones propias para invocación y muerte.
- Música y ambiente en la sala y durante el turno enemigo.
