# Dado d20, atributos y orden de turno — diseño (2026-12-28)

Estado: **implementado en v0.6.0 (issue #41)** en lo aprobado; las decisiones marcadas para
hablar con el equipo siguen pendientes y están documentadas en [ADR-0015](../../adr/0015-dado-d20-atributos-y-orden-de-turno.md), el GDD y QA.

## Intención

Cambiar el orden de turno para que use un d20 como en D&D y añadir atributos como núcleo de
los personajes. La estadística `INIC` desaparece. Las stats actuales se derivan de los
atributos y del nivel, y quedan abiertas a más stats y atributos en el futuro. El momento de
la tirada debe ser el más emocionante del juego, como tirar un dado de verdad.

## Aprobado por el jugador

- **Eliminar `INIC` por completo**: datos, UI, cola de turnos, snapshots, tests y documentación.
- **Atributos**: Fuerza, Destreza, Inteligencia y Suerte.
  - Cada **raza** aporta **5 puntos de atributos** repartidos según la raza.
  - Cada **clase** aporta **5 puntos de atributos** repartidos según la clase.
  - En total, cada héroe tiene **10 puntos de atributos base** según su combinación de
    raza y clase. La tabla concreta de reparto queda propuesta más abajo.
  - Son el núcleo del personaje; el resto de stats se derivan de ellos.
  - Se tiran de forma activa para tareas difíciles (investigar, escapar, etc.).
  - Se usan de forma pasiva para defenderse de condiciones, habilidades y trampas.
- **Atributos fijos**: no suben al subir de nivel; se quedan en los 10 puntos base de raza
  + clase. Más adelante, en una fase posterior, el equipamiento podría modificar atributos.
- **Tirada de atributo**: `d20 + valor del atributo`, con tope **20**. Ejemplo: d20 = 7 y
  Destreza = 4 → 7 + 4 = 11. Si la suma pasa de 20, cuenta como 20.
- **Orden de turno por Destreza**:
  - Se tira **una vez al inicio del combate** por cada unidad.
  - El orden de actuación va de mayor a menor resultado.
  - **Empate**: repiten la tirada **solo las unidades empatadas**, como en D&D, hasta
    romper el empate.
- **Invocaciones**: cuando aparece una invocación, tira `d20 + Destreza` en ese momento y
  entra en la cola del combate. Ya no tienen un valor fijo de `INIC`.
- **Unidades individuales y turnos intercalados en todos los modos**: PvE, PvP, FFA o
  cualquier otro modo tratan siempre a cada unidad como individuo. El orden puede ser azul,
  rojo, azul, rojo según la tirada de Destreza; nunca por bloques de equipo. El jugador
  aclaró que el turno por equipo anterior fue un error de comunicación. Al implementar hay
  que actualizar la regla 3 de `AGENTS.md`.
- **Alcance**: el sistema de atributos y tiradas se aplica a **todo** (aventura local y en
  línea, PvP, tiradas activas y defensas pasivas).
- **Nivel de personaje**: los niveles son **infinitos** (sin tope). Las stats crecen de
  forma **exponencial** al subir de nivel, con un porcentaje basado en el atributo que
  afecta a cada stat. La XP necesaria para subir también es **exponencial**.
- **Stats actuales**: PV, ATQ, DEF y MOV siguen existiendo. Sus valores salen de los
  atributos, el nivel y la clase, y se mejoran con habilidades, skills e ítems.
- **Extensibilidad**: se añadirán o modificarán más stats y atributos más adelante; el diseño
  no asume que la lista actual es definitiva.
- **Dado**: gusta la secuencia propuesta de tirada (primer plano, d20 2D pseudo-3D, rebotes,
  sonido creciente, suspenso, destellos y revelación de la cola).

## Pendiente de hablar con el equipo

- Dónde, cuándo y por qué se hacen las tiradas activas además de la iniciativa y las
  invocaciones: trampas, investigación, escape, botín, ataques y habilidades.
- Fórmula y valores de la XP que dan los enemigos (no será exponencial).
- Si los ataques y habilidades también tiran d20 contra DEF o si el combate sigue siendo
  determinista por ahora.
- Qué efecto tienen un 1 natural y un 20 natural en las tiradas.

## Cómo funcionará el orden de turno

1. Al empezar el combate, cada unidad presente tira `d20 + Destreza` (tope 20).
2. Las unidades se ordenan según el resultado, de mayor a menor, sin separar por equipos.
3. Si hay empate, las unidades empatadas repiten la tirada con la misma fórmula. Se repite
   hasta que el orden quede definido.
4. Esa cola se mantiene para el resto del combate; no se vuelve a tirar cada ronda.
5. Al terminar una unidad su turno, actúa la siguiente de la cola. Al cerrar la ronda empieza
   la siguiente con el mismo orden.
6. Cuando se invoca una unidad, tira Destreza en ese momento y se coloca en la cola según su
   resultado. Si su resultado es mayor que el de unidades que aún no han actuado, actúa en
   esta ronda cuando le toque; si no, en la siguiente.
7. En línea, el anfitrión hace las tiradas y envía resultados, orden y cola en el snapshot;
   los clientes muestran las mismas tiradas y el mismo resultado.

## Propuesto: atributos y derivación de stats

### Reparto de puntos ajustado tras verificar el equilibrio (aprobado)

La primera tabla propuesta permitía Fuerza 7 (Orco + Guerrero) o Destreza 6, y con `k = 0,02`
producía extremos a nivel 20 (PV 458 en un Guerrero Orco frente a 14 en un Mago). Se ajusta
para que cada atributo total quede entre 1 y 4 y todos los héroes tengan 10 puntos:

| Raza | Fuerza | Destreza | Inteligencia | Suerte | Total |
|---|---:|---:|---:|---:|---:|
| Humano | 1 | 1 | 1 | 2 | 5 |
| Elfo | 1 | 2 | 1 | 1 | 5 |
| Enano | 2 | 1 | 2 | 0 | 5 |
| Orco | 2 | 2 | 0 | 1 | 5 |

| Clase | Fuerza | Destreza | Inteligencia | Suerte | Total |
|---|---:|---:|---:|---:|---:|
| Guerrero | 2 | 1 | 1 | 1 | 5 |
| Arquero | 1 | 2 | 1 | 1 | 5 |
| Mago | 1 | 1 | 2 | 1 | 5 |

Ejemplo: Humano + Guerrero = Fuerza 3, Destreza 2, Inteligencia 2, Suerte 3 (10 puntos).
Propuesta: estos puntos sustituyen a los modificadores directos de raza actuales (+2 PV,
+1 ATQ, etc.); las clases conservan su estilo mediante su base de stats y su habilidad. El
valor del atributo se suma directo a la tirada, sin tabla de modificadores.

### Atributo principal (explicación)

El «atributo principal» es el atributo que escala el ataque de una clase. Cada clase tiene
uno:

- **Guerrero → Fuerza.** Ejemplo: Guerrero con Fuerza 4 suma +4 ATQ.
- **Arquero → Destreza.** Ejemplo: Arquero con Destreza 3 suma +3 ATQ.
- **Mago → Inteligencia.** Ejemplo: Mago con Inteligencia 3 suma +3 ATQ.

Si más adelante hay clases híbridas o habilidades que usen otro atributo, se define en los
datos de la clase o de la habilidad, no se escribe a mano en cada fórmula.

### Stats a nivel 1 (aprobado)

| Stat | Fórmula a nivel 1 | Atributo que lo escala al subir de nivel |
|---|---|---|
| PV | PV base de clase + Fuerza × 2 | Fuerza |
| ATQ | ATQ base de clase + atributo principal × 1 | Fuerza / Destreza / Inteligencia según la clase |
| DEF | Base de clase + Destreza, mínimo 1 | Destreza |
| MOV | MOV base de clase + 1 si Destreza ≥ 4 | Sin crecimiento exponencial; se mantiene o se limita con un tope |

Las habilidades, skills e ítems suman sus bonificadores encima de esa base.

### Crecimiento exponencial por nivel (aprobado)

Cada nivel multiplica la stat por un porcentaje que sale del atributo que la afecta:

```text
porcentaje_por_nivel = 4 % + atributo_afectante × 1 %
stat(nivel) = stat(1) × (1 + porcentaje_por_nivel)^(nivel - 1)
```

- La forma de la fórmula es la acordada; el `k = 0,02` inicial se bajó a `1 %` por punto y se
  añadió un 4 % base tras la verificación de equilibrio. Con atributos de 1 a 4, cada stat
  crece entre **5 % y 8 % por nivel**, una banda mucho más estrecha que 0–14 %.
- El porcentaje se aplica sobre el valor actual de la stat, por eso el crecimiento es
  compuesto y exponencial, no una suma fija.
- Las stats se guardan con decimales internamente y se redondean solo al mostrarlas o
  aplicarlas, para que las stats pequeñas no se queden estancadas.
- La DEF tiene mínimo 1 para que su crecimiento porcentual no quede en cero.
- MOV no crece con la fórmula exponencial: con niveles infinitos, multiplicar el movimiento
  rompería el tablero. Se mantiene la base y, como mucho, un +1 por Destreza alta.
- La Suerte no modifica estas stats base por ahora; se usa en sus propias tiradas.
- Con niveles infinitos, incluso una diferencia de 5 % a 8 % se acumula con los siglos; para
  partidas reales el rango es razonable, y si el equilibrio a niveles muy altos falla habrá
  que acotar el porcentaje o igualarlo. Queda anotado para revisión.

### Verificación de equilibrio (nivel 20, daño determinista)

Con las tablas ajustadas y `pct = 4 % + atributo × 1 %`, el daño por golpe es
`max(1, ATQ − DEF)` y los golpes para derrotar a otro héroe del mismo nivel quedan entre
**1,8 y 5,1** (magos y arqueros frágiles cerca de 2; guerreros y tanques entre 3,4 y 5,1).
Ejemplos:

| Combinación | Nivel 1 (PV/ATQ/DEF) | Nivel 20 (PV/ATQ/DEF) | Golpes para caer |
|---|---|---|---:|
| Enano Guerrero | 32 / 13 / 5 | 138 / 56 / 15 | 3,4 |
| Elfo Arquero | 22 / 12 / 5 | 67 / 52 / 22 | 2,2 |
| Humano Mago | 18 / 10 / 2 | 54 / 36 / 6 | 1,8 |
| Orco Guerrero | 32 / 13 / 6 | 138 / 56 / 22 | 4,1 |
| Orco Mago | 20 / 9 / 3 | 72 / 27 / 11 | 4,5 |

No aparecen valores de un solo golpe ni de diez golpes a nivel 20. El equilibrio real puede
cambiar cuando el equipo defina tiradas de ataque, habilidades y botín.

### XP exponencial para subir de nivel (propuesta)

```text
xp_para_subir(nivel) = round(100 × 1,5^(nivel - 1))
```

Ejemplos de XP para pasar de nivel: 1→2: 100; 2→3: 150; 3→4: 225; 5→6: 506; 10→11: 3844.
La forma exponencial está aprobada; los valores base y el factor 1,5 quedan pendientes de
equilibrio.

La XP que dan los enemigos **no** será exponencial por decisión del jugador. Su fórmula y sus
valores quedan pendientes de hablar con el equipo.

## Propuesto: dónde, cuándo y por qué se tira

Todo lo que no sea iniciativa o invocación está pendiente de hablar con el equipo.

| Momento | Atributo | Cuándo | Qué decide | Estado |
|---|---|---|---|---|
| Inicio del combate | Destreza | Una vez al empezar | Orden de turno | Aprobado |
| Invocación | Destreza | Al invocar | Posición de la invocación en la cola | Aprobado |
| Trampas y condiciones | Destreza / Fuerza / Inteligencia / Suerte según el efecto | Al activarse o al entrar en la casilla | Evitar daño, quedar atrapado o sufrir una condición | Propuesto, pendiente del equipo |
| Defensa pasiva | El atributo que corresponda | Sin tirada del jugador; compara `10 + atributo` con la dificultad | Resistir condiciones, habilidades y trampas | Propuesto, pendiente del equipo |
| Investigar o interactuar | Inteligencia / Fuerza | Al examinar runas, altares, objetos o forzar algo | Descubrir información, abrir un paso o conseguir una ventaja | Propuesto, pendiente del equipo |
| Escapar o escabullirse | Destreza | Al intentar salir de ataduras, trampas o zonas peligrosas | Recuperar movilidad o evitar un peligro | Propuesto, pendiente del equipo |
| Botín o azar | Suerte | Al abrir cofres, buscar recursos o resolver eventos aleatorios | Mejor botín o evitar un percance | Propuesto, pendiente del equipo |
| Ataques y habilidades | Fuerza / Destreza / Inteligencia | Al atacar o usar una habilidad | Impacto, daño o efecto | Pendiente del equipo |

Criterio: no se tira por cada clic. Se tira solo cuando el resultado es incierto, importa
para la partida y el fallo no bloquea la historia. Así cada tirada conserva emoción y no se
vuelve rutina.

### Qué atributo usar según la situación (propuesta)

| Atributo | Situaciones activas | Defensa pasiva |
|---|---|---|
| Fuerza | Forzar puertas, empujar, escalar, romper objetos, agarrar | Resistir empujones, derribos y agarres |
| Destreza | Iniciativa, escapar de ataduras o trampas, sigilo, acrobacias | Esquivar trampas y ataques de área |
| Inteligencia | Investigar, descifrar, identificar magia u objetos, recordar | Resistir ilusiones, engaños o efectos mentales |
| Suerte | Buscar tesoro, apuestas, situaciones aleatorias, evitar mala suerte | Resistir fatalidades y efectos aleatorios negativos |

### Tiradas activas y pasivas (propuesta)

- Activas: `d20 + atributo` contra una dificultad (DC). Propuesta de dificultades: 10 fácil,
  12 normal, 15 difícil, 18 muy difícil.
- Pasivas: `10 + atributo` contra condiciones, habilidades y trampas que no llevan tirada
  activa del jugador.
- El tope 20 se aplica a todas las tiradas de atributo, no solo a la iniciativa.

## Propuesto: la tirada de dado más emocionante posible

Objetivo: que cada tirada se sienta como lanzar un d20 de verdad en la mesa. El dado es el
protagonista, no un número que aparece en un cuadro.

### Secuencia de la tirada

1. Al empezar el combate se oscurece el fondo y se abre una vista de primer plano sobre una
   mesa de piedra con ascuas. El d20 cae desde fuera de pantalla, rebota y gira con física
   exagerada.
2. El sonido del dado golpeando la piedra va subiendo; la música baja y un tambor o latido
   crece con cada rebote.
3. El dado frena con un balanceo de suspenso, como si estuviera a punto de caer de canto.
   La duración varía ligeramente en cada tirada para que nunca se sienta igual.
4. Al detenerse hay un golpe corto de cámara y un destello. Se revela el número en grande,
   luego la suma (`12 + Destreza 4 = 16`) y el total.
5. Un 20 natural dispara una explosión dorada, partículas y un golpe de sonido propio. Un 1
   natural tiñe la pantalla de carmesí con un golpe grave y una grieta.
6. Si hay empate, aparece `EMPATE · OTRA TIRADA` y solo los dados de las unidades empatadas
   vuelven a la mesa con más tensión y un ritmo más rápido.
7. Cuando todas las unidades han tirado, la cola de turno se revela de abajo arriba como
   sellos de piedra que golpean la pantalla, y termina con `¡COMIENZA EL COMBATE!` y la
   primera unidad resaltada.

### Presentación y accesibilidad

- Dado **2D con giro pseudo-3D** (fotogramas pre-renderizados o proyección dibujada) para
  encajar con el pixel-art Dark Gothic sin meter un mundo 3D. El fondo y las partículas usan
  la paleta de piedra, oro viejo y carmesí.
- Clic o `Espacio` acelera la tirada; mantener pulsado la salta. Con «reducir destellos» se
  sustituye por una tarjeta fija con el resultado y el desglose, sin animación.
- En Android, vibración corta en cada rebote y una más fuerte al salir el resultado.
- En línea, todos los clientes reproducen la misma tirada con los mismos resultados; el
  anfitrión sigue siendo la autoridad y los dados no se pueden manipular desde el cliente.

## Preguntas abiertas

1. ¿Confirmas que la XP para subir usa 100 de base y factor 1,5, o lo dejamos también para
   ajustar con el equipo?
2. ¿Qué efecto tienen el 1 y el 20 natural? (Pendiente de hablar con el equipo.)
3. ¿Ataques y habilidades tiran d20 contra DEF o el combate sigue determinista? (Pendiente
   de hablar con el equipo.)
4. ¿Qué momentos de tirada activa y pasiva quieres proponerle al equipo?
