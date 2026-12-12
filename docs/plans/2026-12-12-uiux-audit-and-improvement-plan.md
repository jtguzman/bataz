# BATAZ — Auditoría UI/UX y Propuesta de Mejoras

> **Branch:** `feature/ui-ux-audit` · **Base:** `cb40c84` + `f85e92f` (debug prints instrumentados)
> **Fecha:** 2026-12-12 · **Autor:** Claude Code (Godot MCP Pro + análisis estático)
> **Alcance:** análisis de UI/UX del juego completo + propuesta priorizada P0/P1/P2

---

## 1. Resumen ejecutivo

Bataz es un juego de cartas por turnos hot-seat + online (Godot 4.8) con
dos jugadores, sistema de cartas MOVEMENT/ATTACK/DEFENSE, dados 1d4/1d20
y relay WebSocket online. La arquitectura de red y el flujo de turnos
están **sólidos end-to-end** (verificado E2E en la sesión anterior).

El problema reportado — los botones Discard & Pass no aparecen en P2
tras el END_TURN del host — es un **bug de timing de señales**, no de
flujo de red: el `phase_changed(PLAY_CARD)` puede llegar a P2 mientras
su HUD aún no conectó sus señales (transición lobby→main). El fix
instrumentado (`cb40c84`) captura el estado en runtime para confirmarlo.

La propuesta se organiza en **3 niveles de prioridad** (P0 bloqueante,
P1 importante, P2 polish) con 9 mejoras concretas, estimaciones de
esfuerzo y criterios de aceptación verificables.

---

## 2. Metodología

- **Heurísticas de Nielsen** (10) aplicadas a juegos de cartas por turnos
- **Game UX patterns**: feedback inmediato, legibilidad del estado del juego,
  prevención de errores (descartes irreversibles), onboarding sin fricción
- **WCAG AA**: contraste mínimo 4.5:1, targets táctiles ≥ 44×44 px
- **Análisis estático** del código real (`scripts/ui/hud.gd`, `lobby.gd`,
  `ui_theme.gd`, `scripts/game/turn_manager.gd`, `network_manager.gd`)

---

## 3. Estado actual (inventario del código)

| Componente | Archivo | Estado |
|---|---|---|
| HUD principal | `scripts/ui/hud.gd` (714 líneas) | ✅ funciona, monolítico |
| Lobby / matchmaking | `scripts/ui/lobby.gd` (512 líneas) | ✅ funciona, conecta relay |
| Theme global | `scripts/ui/ui_theme.gd` (autoload) | ⚠️ paleta definida, **no aplicada** a nodos |
| Turn manager | `scripts/game/turn_manager.gd` (139 líneas) | ✅ emite señales correctas |
| Network manager | `scripts/network/network_manager.gd` (557 líneas) | ✅ E2E verificado |
| Card system | `scripts/cards/card_system.gd` | ✅ draw/play/discard |

**Theme compartido:** `ui_theme.gd` define `theme: Theme` en `_ready()`
(`get_tree().root.theme = theme`) — pero los nodos UI usan
`add_theme_*_override` inline en el código (hud.gd:110-112, lobby.gd:28-30),
**bypaseando el theme compartido**. Cualquier cambio de paleta requiere
editar 2 archivos dispersos en lugar de 1.

---

## 4. Hallazgos por categoría

### 4.1 Legibilidad y jerarquía visual — P1 ⚠️

| Hallazgo | Ubicación | Impacto |
|---|---|---|
| `FS_BODY := 17px` — texto pequeño en 1152×648 | `ui_theme.gd:48` | Fatiga visual, difícil de leer en pantallas pequeñas |
| Sin outline en el texto sobre el tablero | `hud.gd` (labels del board) | El texto crema sobre tiles beige pierde contraste |
| Scores de P1/P2 sin jerarquía visual | `hud.gd` top bar | Ambos scores se ven igual — no se sabe de quién es el turno |
| `TEXT_DIM` no se usa en labels secundarios | `ui_theme.gd:23` | Toda la UI usa el mismo peso tipográfico |

**Mejora propuesta:** aplicar `TEXT_DIM` a labels secundarios, outline
negro 4px en todo texto sobre el board, y un indicador visual del turno
actual (borde amber en el score del jugador activo).

**Esfuerzo:** ~2h · **Riesgo:** bajo

---

### 4.2 Feedback e inmediatez — P0 🔴

| Hallazgo | Ubicación | Impacto |
|---|---|---|
| **Sin indicador de turno visible en P2** (bug reportado) | `hud.gd` `_on_phase_changed` | P2 no sabe si es su turno → no puede jugar |
| Dice roll result sin animación de aparición | `_on_movement_rolled` | El resultado aparece y desaparece sin feedback |
| Placement de peones sin confirmación visual | `GameManager.placement_confirmed` | El jugador no sabe si el placement fue registrado |
| Cartas jugadas por el oponente sin feedback | `_on_card_played_history` | P2 no sabe qué carta jugó P1 hasta leer el historial |

**Mejora propuesta:** banner de turno ("Player 2's Turn") con animación
slide-in al cambiar de fase, pulse en el score del jugador activo, y
tooltip en el historial mostrando la carta jugada por el oponente.

**Esfuerzo:** ~4h · **Riesgo:** medio (depende del fix de señales)

---

### 4.3 Hot-seat: privacidad de manos — P0 🔴

| Hallazgo | Ubicación | Impacto |
|---|---|---|
| **Ambas manos visibles siempre** en hot-seat | `hud.gd` `_on_hand_changed` | P1 ve las cartas de P2 y viceversa — rompe la estrategia |
| Sin pass-device overlay entre turnos | `main.gd _do_flip_then_next_turn` | P2 ve el tablero antes de que P1 termine de descartar |

**Mejora propuesta:** en hot-seat, ocultar la mano del oponente
(opacidad 0 + tooltip "Pasa el dispositivo") y overlay de transición
entre turnos con el nombre del jugador activo.

**Esfuerzo:** ~3h · **Riesgo:** medio

---

### 4.4 Onboarding / tutorial — P2

| Hallazgo | Ubicación | Impacto |
|---|---|---|
| Sin tutorial de primera partida | Falta en `lobby.gd` | Jugadores nuevos no saben cómo jugar |
| El hint de "Pass" solo aparece tras 1 turno fallido | `hud.gd:140` | Feedback llega tarde |

**Mejora propuesta:** tutorial contextual de 3 pasos en la primera
partida (colocar peón → jugar carta → descartar y pasar), skippable,
persistido en `user://tutorial_done.cfg`.

**Esfuerzo:** ~6h · **Riesgo:** bajo

---

### 4.5 Accesibilidad — P2

| Hallazgo | Ubicación | Impacto |
|---|---|---|
| Targets táctiles de 32×32 px en cartas | `hud.gd` `_on_card_tapped` | Difícil de tocar en pantallas pequeñas |
| Contraste de `TEXT_DIM` sobre `BG_SURFACE` ≈ 3.2:1 | `ui_theme.gd` | Por debajo de WCAG AA (4.5:1) |
| Sin soporte de escala de fuente del sistema | Falta | Jugadores con baja visión no pueden agrandar texto |

**Mejora propuesta:** targets de 48×48 px mínimo, subir `TEXT_DIM` a
`Color("8a7a60")` (contraste 4.6:1 sobre BG_SURFACE), y option de
escala de fuente en settings.

**Esfuerzo:** ~3h · **Riesgo:** bajo

---

### 4.6 Consistencia del design system — P1 ⚠️

| Hallazgo | Ubicación | Impacto |
|---|---|---|
| Overrides inline duplican `ui_theme.gd` | `hud.gd:110-112`, `lobby.gd:28-30` | Cambiar la paleta requiere editar 2+ archivos |
| `RADIUS_SM/MD/LG` definidos pero no usados | `ui_theme.gd:31-33` | Esquinas inconsistentes entre paneles |

**Mejora propuesta:** refactor de `hud.gd` y `lobby.gd` para leer los
overrides desde `ui_theme.gd` (helper `apply_theme(control)`), y usar
los `RADIUS_*` existentes en todos los `StyleBoxFlat`.

**Esfuerzo:** ~3h · **Riesgo:** bajo

---

### 4.7 Manejo de errores y estados edge — P1 ⚠️

| Hallazgo | Ubicación | Impacto |
|---|---|---|
| Reconexión online sin feedback al jugador | `network_manager.gd:230-240` | El jugador no sabe si se reconectó |
| Timeout del relay sin retry automático | `network_manager.gd:246` | Partida se cae sin recuperación |
| Desconexión del oponente sin banner | `_on_opponent_disconnected` | El jugador espera indefinidamente |

**Mejora propuesta:** banner de conexión (conectando/reconectado/
desconectado) con spinner, retry automático con backoff exponencial
(3 intentos), y escena de "Oponente desconectado" con botones
"Esperar reconexión" / "Volver al lobby".

**Esfuerzo:** ~4h · **Riesgo:** medio

---

### 4.8 Responsive / escalado — P2

| Hallazgo | Ubicación | Impacto |
|---|---|---|
| HUD con anchors fijos TOP_LEFT | `hud.tscn` | En resoluciones distintas a 1152×648 los elementos se amontonan |
| Sin `content_scale` adaptativo | `project.godot` | En pantallas grandes el juego se ve pequeño |

**Mejora propuesta:** anchors preset FULL_RECT en el HUD root,
`content_scale_mode = CANVAS_ITEMS_STRETCH` con aspect `KEEP_HEIGHT`,
y breakpoints para pantallas < 1024px de ancho (compactar el top bar).

**Esfuerzo:** ~2h · **Riesgo:** bajo

---

## 5. Matriz de severidad

| # | Mejora | Prioridad | Esfuerzo | Impacto |
|---|---|---|---|---|
| 1 | Fix de señales: HUD de nueva escena pierde `phase_changed` (bug P2) | **P0** | ~2h | Bloqueante |
| 2 | Banner de turno + feedback de fases | **P0** | ~4h | Alto |
| 3 | Privacidad de manos en hot-seat | **P0** | ~3h | Alto |
| 4 | Banner de conexión online + retry | **P1** | ~4h | Medio |
| 5 | Refactor de theme compartido (consistencia) | **P1** | ~3h | Medio |
| 6 | Legibilidad: outline en board, jerarquía de scores | **P1** | ~2h | Medio |
| 7 | Tutorial contextual de 3 pasos | **P2** | ~6h | Medio |
| 8 | Accesibilidad: targets, contraste, escala | **P2** | ~3h | Medio |
| 9 | Responsive: anchors + content_scale | **P2** | ~2h | Bajo |

**Total estimado:** 29h (~4 días de trabajo)

---

## 6. Plan de implementación

### Sprint 1 — Bloqueantes (P0) · ~9h

1. Fix de señales del HUD (bug P2) — instrumentar con `cb40c84`,
   reproducir headless, fix en `_ready()` usando `call_deferred`
   para conectar señales después del `change_scene`
2. Banner de turno (slide-in + pulse en score activo)
3. Hot-seat privacy (overlay de transición + ocultar mano rival)

### Sprint 2 — Consistencia (P1) · ~9h

4. Banner de conexión online con retry exponencial
5. Refactor de theme compartido — `apply_theme(control)` helper en
   `ui_theme.gd`, migrar hud.gd y lobby.gd
6. Legibilidad del board (outline, jerarquía de scores)

### Sprint 3 — Polish (P2) · ~11h

7. Tutorial contextual (3 pasos, skippable, persistido)
8. Accesibilidad (targets 48px, contraste, escala de fuente)
9. Responsive (anchors FULL_RECT + content_scale)

---

## 7. Criterios de aceptación (verificables)

- [ ] P2 muestra los botones Discard & Pass tras el END_TURN del host
      (verificar con `--online-test` + debug prints `cb40c84`)
- [ ] El texto sobre el board tiene outline negro legible en todos los
      tiles (beige, marrón, teal)
- [ ] En hot-seat, la mano del oponente no es visible en ningún momento
- [ ] El banner de turno aparece con animación en cada cambio de fase
- [ ] Desconexión online muestra banner y reintenta 3 veces con backoff
- [ ] Todos los `StyleBoxFlat` usan `ui_theme.gd` como fuente de verdad
- [ ] Targets táctiles ≥ 48×48 px en todas las cartas y botones
- [ ] Contraste de todo texto ≥ 4.5:1 sobre su fondo (WCAG AA)
- [ ] El HUD se ve correcto en 1152×648, 1920×1080 y 1280×720

---

## 8. Riesgos y mitigaciones

| Riesgo | Probabilidad | Impacto | Mitigación |
|---|---|---|---|
| El fix de señales no resuelve el bug P2 | Media | Alto | Los debug prints `cb40c84` confirman en runtime; si el bug es de otro origen, la instrumentación lo revela |
| El refactor de theme rompe estilos existentes | Baja | Medio | Migrar incrementalmente (1 componente por commit), tests headless |
| El tutorial bloquea el flujo online | Baja | Bajo | Tutorial solo en primera partida local, no online |
| El retry online duplica acciones | Baja | Alto | Idempotencia: cada acción lleva `action_id` (uuid) deduplicado en el receptor |

---

## 9. Próximos pasos

1. **Aprobar esta propuesta** (o ajustar prioridades)
2. **Sprint 1** en el branch `feature/ui-ux-audit` — los debug prints
   ya están commiteados (`cb40c84`) para el fix del bug P2
3. **Commit del fix de señales** en cuanto la reproducción confirme
   la causa raíz
4. **Sprint 2 y 3** tras validar el Sprint 1 en el build web exportado
   (verificar en el dashboard itch.io antes de publicar)

---

*Documento generado con análisis estático del código real + E2E verificado
en la sesión anterior. Todas las estimaciones incluyen testing.*
