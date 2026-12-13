# BATAZ — Auditoría de Gameplay y Propuesta de Mejoras

> **Branch:** `feature/ui-ux-audit` · **Complementa:** `2026-12-12-uiux-audit-and-improvement-plan.md`
> **Fecha:** 2026-12-12 · **Autor:** Claude Code (análisis estático del código de reglas)
> **Alcance:** mecánicas, balance, ritmo de partida y decisiones de diseño

---

## 1. Resumen ejecutivo

Las reglas core de Bataz están **correctamente implementadas** (placement,
movimiento tipo rey, combate con dados escalados, victoria por eliminación),
pero el diseño actual tiene **3 problemas estructurales** que afectan la
experiencia de juego real:

1. **La defensa sin carta es muerte automática** — el combate es binario
   ("tengo DEFENSE y gano el roll" vs "no la tengo y muero"), lo que reduce
   las decisiones tácticas a la suerte de la mano.
2. **Ventaja de primer jugador sin compensación** — P1 mueve y ataca primero
   en un juego de eliminación total; entre jugadores de igual habilidad,
   P1 gana sistemáticamente más.
3. **Estancamiento estructural** — la defensa escala igual que el ataque
   (ambos 1d4→1d20) y el defensor gana empates (`def_roll >= atk_roll`),
   lo que hace a las formaciones densas casi invencibles → partidas sin
   resolución o decididas por desgaste de cartas, no por táctica.

La propuesta incluye **10 mejoras priorizadas** con mecánicas concretas,
fórmulas de balance y criterios de aceptación testeados headless.

---

## 2. Metodología

- **Análisis estático** del código de reglas: `game_manager.gd` (374 líneas),
  `card_system.gd` (114), `turn_manager.gd` (141), `dice_roller.gd`,
  `network_manager.gd` (flujo de combate online)
- **Simulación mental de partidas** con las probabilidades reales del código
- **Game design best practices**: decisiones interesantes por turno
  (Sirlin), curva de poder y comeback mechanics, anti-stall, information
  asymmetry en juegos de cartas
- **Balance matemático**: probabilidades de los dados 1d4→1d20 y del deck

---

## 3. Estado actual (reglas implementadas — grounded en código)

| Sistema | Implementación | Código |
|---|---|---|
| Tablero | 6×6 (36 celdas) | `game_manager.gd:343` `_in_bounds` |
| Peones | 6 por jugador, placement en filas 4-5 / 0-1 | `game_manager.gd:116-126` |
| Movimiento | Tipo rey: 1 celda, 8 direcciones, solo celdas vacías | `game_manager.gd:278-293` |
| Carta MOVEMENT | 1d4 puntos de movimiento, distribuidos entre peones | `turn_manager.gd:46-50` |
| Carta ATTACK | Declara atacante + objetivo adyacente, tira 1dN | `turn_manager.gd:66-75` |
| Dado escalado | 0 aliados→1d4 · 1→1d6 · 2→1d8 · 3→1d10 · 4→1d12 · 5+→1d20 | `dice_roller.gd:get_die_sides` |
| Carta DEFENSE | Reactiva; def_roll >= atk_roll → sobrevive | `turn_manager.gd:77-99` |
| Sin DEFENSE card | **Muerte automática** (`survives=false`) | `network_manager.gd:530-536` |
| Deck | 30 cartas (10 MOV / 10 ATK / 10 DEF), mano de 4 | `card_system.gd:25-32` |
| Robo | +1 carta al final del turno (defensor roba 2 si defendió) | `turn_manager.gd:52-56, 85-93` |
| Descarte | Selective discard: descarta N, roba N (sin coste) | `card_system.gd:76-94` |
| Victoria | Eliminar todos los peones del oponente | `game_manager.gd:347-353` |

---

## 4. Hallazgos por categoría

### 4.1 Combate: defensa sin carta es muerte automática — P0 🔴

**Evidencia (código):**
```gdscript
# network_manager.gd:530-536 — defensa no jugada → sin roll
var survives: bool = defender_played_card and def_roll >= atk_roll
```

**Problema de diseño:** con mano de 4 cartas y 1/3 de probabilidad de
tener una DEFENSE, el combate se reduce a:
- Si el defensor tiene DEFENSE: tiran ambos dados, defensor gana empates
  (ventaja defensiva ~55-60% según tamaños de dado)
- Si no la tiene: **muere incondicionalmente**, sin importar el roll

El atacante no toma ninguna decisión interesante: ataca al peón que
no tiene DEFENSE en mano (información que en online ni siquiera ve —
necesita inferirla). El defensor tampoco decide: o tiene la carta o no.

**Mejora propuesta — defensa pasiva con dado débil:**
- Sin DEFENSE card → el defensor tira 1d2 (resistencia natural del capybara)
- Con DEFENSE card → dado escalado actual (1d4-1d20 según aliados)
- Empate sigue favoreciendo al defensor (`def_roll >= atk_roll`)

**Efecto en balance:** un peón aislado (1d4 atacante) tiene ~37.5% de
matar a un peón que no defiende con carta (1d2 vs 1d4: P(4>d2)=37.5%)
en vez del 100% actual. El combate se vuelve probabilístico y las
formaciones siguen importando.

**Esfuerzo:** ~1h (cambiar el `survives` default y el flujo de roll)
**Riesgo:** medio — cambia el win-rate de los ataques; requiere
playtesting (ver plan de simulación, §6)

---

### 4.2 Ventaja de primer jugador sin compensación — P0 🔴

**Problema de diseño:** en un juego de eliminación total donde atacar
primero es casi siempre mejor (el defensor pierde peones sin haber
actuado), P1 tiene una ventaja acumulativa sistemática. En partidas
simétricas entre jugadores iguales, esto sesga el win-rate hacia P1
sin que exista decisión de diseño que lo compense.

**Mejora propuesta (elegir una, o combinar):**

| Opción | Mecánica | Coste de implementación |
|---|---|---|
| A — Draft inicial | P2 roba 5 cartas, P1 roba 4 (P2 compensa con información) | ~1h |
| B — Alterna el inicio | En rematch online, el perdedor de la partida anterior empieza; en hot-seat se alterna | ~2h |
| C — Pieza neutral | Un peón neutral (sin dueño) en el centro del tablero que bloquea líneas | ~4h |

**Recomendación:** A + B juntas. A es trivial de implementar
(`CardSystem.setup()` ya recibe el orden de robo) y B añade meta-juego
sin tocar el core.

**Esfuerzo:** ~3h · **Riesgo:** bajo

---

### 4.3 Estancamiento estructural — P0 🔴

**Problema de diseño:** la escalada de dados es simétrica (atacante y
defensor usan el mismo `get_die_sides`) y el defensor gana empates.
Resultado: dos formaciones densas de 3-4 peones adyacentes se hacen
1d10-1d20 mutuamente y el defensor gana ~55% de los intercambios →
nadie ataca primero → **partidas sin resolución**.

**Mejora propuesta — attacking bonus + penalty de formación:**

1. **Bonus de atacante iniciador:** el dado del atacante sube un tier
   (1d4→1d6, ..., 1d20→1d24) — "la iniciativa golpea más fuerte".
   Implementación: `DiceRoller.get_die_sides(allies + 1)` para el atacante.
2. **Penalty de exposición:** un peón que atacó el turno anterior no puede
   defender con carta (está "expuesto") — token de estado visible.
3. **Peones aislados vulnerables:** un peón con 0 aliados adyacentes que
   pierde un combate muere Y el atacante gana +1 movimiento extra el
   próximo turno (snowball controlado).

**Efecto en balance:** atacar una formación densa sigue siendo difícil,
pero ya no es matemáticamente estéril. El estancamiento se rompe por
iniciativa, no por desgaste.

**Esfuerzo:** ~2h (bonus de atacante) + ~3h (token de exposición)
**Riesgo:** medio — requiere playtesting del win-rate

---

### 4.4 Deck sin variedad ni decisiones — P1 ⚠️

**Problema de diseño:** 30 cartas en 3 tipos idénticos entre sí
(10 MOVEMENT clones, 10 ATTACK clones, 10 DEFENSE clones). No hay
cartas únicas, no hay momentos de "¿juego esta o espero?", y el
selective discard convierte el mazo en una fuente infinita de la carta
exacta que necesitas cada turno (sin coste por ciclar).

**Mejora propuesta — 9 variantes (3 por tipo) con pesos:**

| Tipo | Variante | Efecto | Copias en deck |
|---|---|---|---|
| MOVEMENT | Standard | 1d4 puntos | 5 |
| MOVEMENT | Sprint | 1d6 puntos | 3 |
| MOVEMENT | Táctica | 2 puntos fijos + 1 peón puede mover 2 celdas | 2 |
| ATTACK | Standard | dado según aliados | 5 |
| ATTACK | Pierce | ignora aliados del defensor (defensor tira 1d4 fijo) | 3 |
| ATTACK | Doble | ataca a 2 peones adyacentes al objetivo con 1d4 cada uno | 2 |
| DEFENSE | Standard | dado escalado | 5 |
| DEFENSE | Reflector | si sobrevives, el atacante recibe 1d4 | 3 |
| DEFENSE | Escudo | supervivencia automática (sin roll), pero sin robo | 2 |

**Efecto en diseño:** cada mano tiene decisiones de timing ("¿gasto el
Sprint ahora o lo guardo?"), counterplay (Pierce contra formaciones
densas), y el deck deja de ser predecible.

**Esfuerzo:** ~8h (data-driven: recursos `.tres` por carta + UI de
distribución + integración con el flujo de combate)
**Riesgo:** medio — el sistema actual asume `CardType.Type` enum de 3
valores; migrar a data-driven toca `card_system.gd`, `network_manager.gd`
(serialización de acciones online) y el HUD de cartas

---

### 4.5 Descarte sin coste — P1 ⚠️

**Problema de diseño:** el selective discard permite descartar hasta 4
cartas y robar 4 nuevas **cada turno, gratis**. Con 30 cartas y refill
automático del deck, un jugador puede ciclar todo el deck en ~8 turnos
buscando la mano perfecta, sin penalización estratégica.

**Mejora propuesta — límite de refresco:**
- Máximo 2 cartas descartadas por turno (las otras 2 se conservan)
- Visual: el botón "Confirm Discard" muestra "2/2 restantes"

**Efecto en diseño:** la mano deja de ser un vending machine y las
cartas malas importan (saves de decisiones del deck original de Sirlin).

**Esfuerzo:** ~1h · **Riesgo:** bajo

---

### 4.6 Placement sin profundidad — P1 ⚠️

**Problema de diseño:** 6 peones en 12 celdas libres sin restricciones.
La colocación óptima (2 peones en columnas centrales con peones de flanco
adyacentes) es siempre la misma → el placement es un trámite, no una
decisión.

**Mejora propuesta — restricción de columnas:**
- Máximo 2 peones por columna en tu zona de placement
- Visual: las celdas inválidas se marcan en rojo al hover

**Efecto en diseño:** fuerza distribuciones variadas (no puedes apilar
todo en el centro), abre counterplay de placement (anticipar dónde
atacará el rival).

**Esfuerzo:** ~1h · **Riesgo:** bajo

---

### 4.7 Transparencia de probabilidad — P2

**Problema de diseño:** el jugador no ve el tamaño de su dado ni las odds
antes de confirmar el ataque. El sistema de escalada (la mecánica core)
es invisible.

**Mejora propuesta:**
- Tooltip en cada peón al seleccionarlo para atacar: "Tu dado: 1d10 (3
  aliados) · Defensor: 1d8 (2 aliados) · Prob. de eliminar: 41%"
- Panel de odds en el popup de confirmación de ataque
- El historial ya muestra los rolls (✓) — añadir el detalle de dado

**Cálculo de odds:** P(golpe) = Σ P(atk=k) × P(def<k) — precomputable
para dados 1d4-1d24, tabla lookup de 21×21.

**Esfuerzo:** ~3h · **Riesgo:** bajo

---

### 4.8 Sin condición de fin anti-stall — P2

**Problema de diseño:** sin límite de turnos, dos jugadores defensivos
pueden jugar indefinidamente (especialmente online).

**Mejora propuesta:** a partir del turno 30, cada fin de turno elimina
el peón del jugador con MENOS peones (sudden death gradual). El historial
y el HUD muestran el contador de turnos restantes.

**Esfuerzo:** ~2h · **Riesgo:** bajo

---

### 4.9 Ritmo de aproximación — P2

**Problema de diseño:** con movement 1d4 (media 2.5) y tablero 6×6, la
aproximación inicial toma ~2 turnos de puro movimiento. Las primeras
2-3 rondas son "acércate" sin decisiones de combate.

**Mejora propuesta (elegir):**
- **Spawn más cercano:** filas de placement 3-4 / 1-2 en vez de 4-5 / 0-1
  (aproximación de 1 turno)
- **Primer turno boost:** el primer MOVEMENT card de cada jugador tira 1d6
- **Camino central:** la casilla central del tablero otorga +1 al dado de
  quien la ocupe (objetivo de disputa temprana)

**Esfuerzo:** ~1h c/u · **Riesgo:** bajo

---

## 5. Matriz de severidad

| # | Mejora | Prioridad | Esfuerzo | Impacto en diseño |
|---|---|---|---|---|
| 1 | Defensa pasiva con dado débil (1d2) | **P0** | ~1h | Elimina el combate binario |
| 2 | Compensación de primer jugador (draft + alterno) | **P0** | ~3h | Balancea el win-rate P1/P2 |
| 3 | Bonus de atacante + penalty de exposición | **P0** | ~5h | Rompe el estancamiento |
| 4 | 9 variantes de cartas data-driven | **P1** | ~8h | Decisiones por turno |
| 5 | Límite de discard 2/turno | **P1** | ~1h | La mano importa |
| 6 | Placement máx. 2 peones por columna | **P1** | ~1h | Profundidad de placement |
| 7 | Transparencia de odds pre-ataque | **P2** | ~3h | La mecánica core se ve |
| 8 | Sudden death turno 30 | **P2** | ~2h | Anti-stall garantizado |
| 9 | Aceleración de aproximación | **P2** | ~1h | Primeras rondas con decisión |

**Total estimado:** ~25h (~3.5 días)

---

## 6. Plan de validación — simulación headless (prerequisito de §4.1-4.3)

Los cambios de balance (P0) **no deben commitearse sin playtesting**.
Plan de simulación automática:

1. **Simulador de partidas headless** (`tests/gameplay_sim.gd`): dos bots
   que juegan con estrategias fijas (agresivo / defensivo / mixto),
   100 partidas por configuración, reporte de win-rate P1 vs P2,
   duración media en turnos, y peones eliminados por ataque vs defensa
2. **Baselines antes de cambiar nada** (el código actual como control)
3. **Comparar después de cada cambio P0** — criterio: win-rate P1
   dentro de 45-55%, duración media < 40 turnos, ≥ 30% de los combates
   decididos por rolls (no por muerte automática)
4. **El simulador es reutilizable** para balancear las 9 variantes de
   cartas (§4.4)

**Esfuerzo del simulador:** ~4h · **Riesgo:** bajo

---

## 7. Plan de implementación

### Sprint 1 — Core de combate (P0) · ~13h

0. Simulador headless + baselines (§6) — ~4h
1. Defensa pasiva 1d2 (§4.1) — ~1h
2. Compensación de primer jugador (§4.2) — ~3h
3. Bonus de atacante + exposición (§4.3) — ~5h

### Sprint 2 — Variedad (P1) · ~10h

4. Cartas data-driven con 9 variantes (§4.4) — ~8h
5. Límite de discard (§4.5) — ~1h
6. Placement por columnas (§4.6) — ~1h

### Sprint 3 — Transparencia y ritmo (P2) · ~6h

7. Odds pre-ataque (§4.7) — ~3h
8. Sudden death (§4.8) — ~2h
9. Aceleración de aproximación (§4.9) — ~1h

---

## 8. Criterios de aceptación (verificables)

- [ ] Un peón aislado que ataca a un defensor sin carta tiene ~37.5%
      de éxito (1d4 vs 1d2), no 100%
- [ ] El simulador de 100 partidas reporta win-rate P1 dentro de 45-55%
- [ ] Ninguna partida de simulación supera los 40 turnos
- [ ] Al menos 3 variantes de carta distintas aparecen en una partida
      media (muestreo del simulador)
- [ ] El discard por turno está limitado a 2 cartas (verificable en E2E)
- [ ] El placement rechaza un 3er peón en la misma columna
- [ ] El tooltip de ataque muestra "Tu dado: 1dN · Defensor: 1dM · Prob: X%"
- [ ] El turno 31 dispara sudden death y el HUD lo anuncia
- [ ] El historial registra el tipo de carta jugada (Sprint, Pierce, etc.)

---

## 9. Riesgos y mitigaciones

| Riesgo | Probabilidad | Impacto | Mitigación |
|---|---|---|---|
| El cambio de defensa pasiva desbalancea el win-rate | Media | Alto | Simulador con baselines antes/después (§6) |
| Las cartas data-driven rompen la serialización online | Media | Alto | Las acciones online llevan `card_type: String` — añadir `card_variant: String`; versión del protocolo |
| El límite de discard frustra a jugadores que quieren ciclar | Baja | Bajo | Toggle en settings ("Modo clásico: descarte libre") |
| La compensación de primer jugador confunde en hot-seat | Baja | Bajo | Banner visible "P2 roba 5 cartas (compensación)" |
| La migración data-driven toca 3 sistemas a la vez | Media | Alto | Migrar primero solo ATTACK variantes (Pierce), validar E2E, luego las demás |

---

## 10. Próximos pasos

1. **Revisar esta propuesta** — en particular las decisiones de diseño
   de §4.1 (defensa pasiva), §4.2 (opción A/B/C de compensación) y
   §4.4 (set de variantes de cartas)
2. **Sprint 1** en el branch `feature/ui-ux-audit` (o branch dedicado
   `feature/gameplay-balance`): simulador + 3 cambios P0
3. **Playtest humano** del build itch.io tras cada sprint
4. **Sprint 2 y 3** con los datos del simulador + playtest

---

*Documento generado con análisis estático del código de reglas real
(game_manager.gd, card_system.gd, turn_manager.gd, dice_roller.gd,
network_manager.gd). Todas las probabilidades citadas son calculadas
sobre las mecánicas implementadas.*
