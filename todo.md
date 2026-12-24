# TODO — Los Cuatro Reinos

## Game Master (aplazado por ahora)

El jugador pidió dejar al GM para el final y pensarlo mejor. Pendiente de diseñar:

- Asiento de GM en el lobby (¿el anfitrión puede ser GM, jugador o solo servidor?).
- Herramientas del GM:
  - Controlar enemigos y NPCs de la escena (mover, atacar, invocar, saltar turno).
  - Desplegar/retirar refuerzos, ajustar PV/estadísticas, desbloquear/editar terreno.
  - Narración: notas, mensajes a los jugadores, niebla/descubrimiento.
- Reglas tipo D&D: iniciativa con dados, tiradas de habilidad, condiciones, experiencia y
  botín, eventos narrados fuera de turno.
- Rol del GM en la victoria/derrota (encuentros ajustables, moralejas, huida).
- Autoridad de red: el GM arbitra desde el servidor o como cliente con permisos.

## Otros pendientes

- Guardado/persistencia de partidas en línea y reconexión tras reiniciar la app (la
  reconexión de la misma sesión cliente durante una pausa por desconexión ya funciona).
- Firma de código del ejecutable de Windows (el actualizador no firma; Windows SmartScreen
  puede avisar al abrir la primera descarga) y publicación en Play Store para actualizaciones
  automáticas sin diálogo del instalador en Android.
- Invitación sin abrir puertos: UPnP/relay/servidor dedicado headless o código de sala.
- Nombres de jugador y personajes personalizados en el lobby.
- **Reclutamiento fuera de batalla**: el jugador decidió que reclutar no ocurra en combate.
  Pendiente de diseñar entre encuentros (campamento/posada, coste en oro, límite de NPCs
  reclutados por héroe, cuántos puede manejar cada jugador en la siguiente batalla). Las
  constantes de Mercenario siguen en `adventure_data.gd` como reserva.
- Más razas, clases y habilidades: ahora cada clase tiene una (Guerrero: Segundo aliento;
  Arquero: Disparo certero; Mago: Invocar Espíritu). Pendiente añadir más habilidades por
  clase, costes de maná/PV, niveles y lista de invocaciones por escuela de magia.
- IA enemiga y aliada con magos que invoquen, habilidades y dificultad escalable.
- Iniciativa avanzada: ahora es fija y determinista por raza/clase (`INIC`); pendiente añadir
  tiradas de dados, desempates configurables, retrasar/adelantar turno, reacciones y bonos
  por equipo/arma.
- Mapas procedurales más grandes/cuadrados irregulares, niebla y objetivos (escoltar, sobrevivir).
- Sonidos y animaciones propias para invocación y muerte.
- Música/ambiente en lobby y turno enemigo.
