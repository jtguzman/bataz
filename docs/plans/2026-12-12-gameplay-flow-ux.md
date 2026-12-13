# BATAZ — Auditoría de Flujo de Interacción (Gameplay UX)

> **Branch:** `feature/ui-ux-audit` · **Fecha:** 2026-12-12
> **Alcance:** cómo la UI guía (o no guía) al jugador de una acción/decisión a la siguiente
> **Nota:** sin cambios de reglas — solo la capa de presentación e interacción

---

## 1. El problema, en una frase

El jugador en ningún momento recibe la respuesta a la pregunta **"¿qué hago
ahora?"** — la UI muestra componentes (botones, cartas, highlights) pero
ningún elemento le dice cuál es su siguiente paso en lenguaje natural, ni
dónde mirar para ejecutarlo.

---

## 2. Mapa del flujo actual (paso a paso, del código)

### Turno de un jugador — flujo MOVEMENT (5 pasos, 0 guías)

| # | Acción del jugador | Feedback de la UI | ¿Sabe qué sigue? |
|---|---|---|---|
| 1 | Toca carta MOVEMENT en la mano | Popup central "Roll 1d4" + botón Roll! | ⚠️ No hay hint de "tocá la carta" |
| 2 | Toca "Roll!" | Animación de dado → puntos aparecen en InfoPanel (lado derecho, abajo) | ❌ El InfoPanel está lejos de la mano |
| 3 | Toca su peón | Celda blanca seleccionada + celdas amarillas | ⚠️ Los highlights amarillo 35% y placement amarillo 25% son casi idénticos |
| 4 | Toca destino | Peón se mueve, highlights se recalculan | ❌ ¿Puede seguir moviendo? ¿Cuántos puntos quedan? (solo en InfoPanel, lejos) |
| 5 | Toca "Done" (abajo-izquierda) | Fase END → siguiente jugador | ❌ ¿Por qué "Done"? ¿Qué pasa si no lo toco? |

### Turno de un jugador — flujo ATTACK (4 pasos)

| # | Acción | Feedback | Fricción |
|---|---|---|---|
| 1 | Toca carta ATTACK | Highlight amber en el stack de la mano | ❌ No está claro que hay que tocar **de nuevo** |
| 2 | Toca la carta otra vez | "Tap again to play" (mensaje efímero en InfoPanel) | ❌ El mensaje desaparece; si no lo lees, pareces atascado |
| 3 | Toca tu peón atacante | Peones con targets en rojo | ⚠️ Rojo 45% sobre tiles marrones pierde contraste |
| 4 | Toca el objetivo | Popup dice → defensa del rival | ❌ Sin explicación de qué pasa ahora |

### Flujo DEFENSE (reactivo)

El InfoPanel muta a prompt de defensa ("Play Defense Card" / "Pass"), pero
el InfoPanel es el mismo contenedor que muestra resultados de dados y
mensajes temporales — el jugador puede perder el prompt si otro mensaje
lo reemplaza.

---

## 3. Hallazgos de fricción (grounded en código)

| # | Hallazgo | Código | Severidad |
|---|---|---|---|
| F1 | **Sin CTA contextual** — ningún elemento dice "¿qué hago ahora?" | `hud.gd` no tiene nada equivalente | 🔴 P0 |
| F2 | **Highlights estáticos y poco diferenciados** — MOVE amarillo 0.35 vs PLACEMENT amarillo 0.25 vs SELECTED blanco 0.35 | `board.gd:9-12` | 🔴 P0 |
| F3 | **Sin fase visual** — PLAY_CARD→RESOLVE→END ocurre sin representación | `turn_manager.gd` emite, nadie lo visualiza como progreso | 🔴 P0 |
| F4 | **"Tap again to play" efímero** — mensaje en InfoPanel que desaparece | `hud.gd:274 _info_panel.show_message` | 🟡 P1 |
| F5 | **Puntos de movimiento lejos de la acción** — InfoPanel abajo-derecha, peones en el centro | `hud.gd INFO_Y=480` vs board center | 🟡 P1 |
| F6 | **Stacks de mano opacos** — badge xN pero no se sabe qué carta del stack se juega | `hand_panel.gd:182-205` | 🟡 P1 |
| F7 | **Botones sin jerarquía** — Done, Discard & Pass, Confirm Placement mismo tamaño/estilo | `action_panel.gd` | 🟡 P1 |
| F8 | **Prompt de defensa compartido con mensajes temporales** | `info_panel.gd` triple duty | 🟡 P1 |

---

## 4. Propuesta — Action Guidance System (AGS)

Cinco componentes que juntos hacen el flujo **auto-explicativo**:

### A1. FlowGuide — CTA persistente (el corazón del AGS) 🔴

Un panel flotante bajo el TopBar, siempre visible durante tu turno:

```
┌──────────────────────────────────────────┐
│ 🎴  Juega una carta de tu mano           │
└──────────────────────────────────────────┘
```

Estados (actualizados por eventos existentes, sin lógica nueva):

| Estado | Texto | Disparador |
|---|---|---|
| PLAY_CARD | "🎴 Juega una carta de tu mano" | `turn_started` (mi turno) |
| PLAY_CARD sin jugables | "🗑️ Descarta y pasa el turno" | `hand_changed` (solo DEFENSE o nada útil) |
| ROLL | "🎲 Tira el dado" | popup de dice visible |
| MOVEMENT | "🏃 Mueve tus peones — 3 pts" | `movement_rolled` |
| MOVEMENT 0 pts | "✅ Toca Done para terminar" | `movement_points_changed(0)` |
| ATTACK selección | "⚔️ Toca tu carta ATTACK otra vez" | `attack_card_pending` |
| ATTACK target | "🎯 Elige el peón enemigo a atacar" | highlights de ataque activos |
| DEFENSE | "🛡️ ¡Defiende! Juega DEFENSE o pasa" | `defense_requested` |
| Espera | "⏳ Turno del oponente…" | !mi turno |

Reglas: texto corto, icono al inicio, animación slide-in al cambiar de
estado, color de fondo según urgencia (normal: BG_SURFACE, acción
requerida: PRIMARY tenue).

### A2. Phase stepper en el TopBar 🔴

Tres chips junto al TurnLabel:

```
[1 CARTA] → [2 ACCIÓN] → [3 FIN]
```

- Chip actual: fondo amber, texto oscuro
- Chips completados: verde tenue ✓
- Chips futuros: gris tenue
- En RESOLVE_DEFENSE el chip 2 cambia a "DEFENSA" en rojo

### A3. Highlights con pulso 🟡

- Celdas de movimiento: pulso de alpha 0.25→0.45 (cíclico, 1.2s)
- Targets de ataque: pulso rojo 0.35→0.55
- Peón seleccionado: anillo animado (rotation lenta)
- Implementación: `_process(delta)` en board.gd con `sin(time)` — sin
  tweens por celda (barato)

### A4. Wizard de ActionPanel 🟡

- El botón relevante de la fase actual: `scale 1.08` + borde amber 3px
- Los otros: `modulate alpha 0.55`
- Implementación: `action_panel.gd.set_focus_mode("done"|"discard"|"placement")`

### A5. Hints de primera vez 🟢

- La primera vez en cada fase, un hint flotante de 1 línea cerca del
  elemento interactivo ("Tocá una carta para jugarla")
- Persistido en `user://hints_seen.cfg`, desaparece al ejecutar la acción
- Toggle en Settings ("Mostrar consejos")

---

## 5. Estados del FlowGuide — mapa completo

```
                 ┌─────────────┐
     turn_started│  PLAY_CARD  │hand_changed(solo DEFENSE)
   ┌────────────►│ juega carta ├──────────────┐
   │             └──────┬──────┘              │
   │                    │ MOVEMENT jugada     │ ATTACK jugada (1er tap)
   │                    ▼                     ▼
   │             ┌─────────────┐      ┌──────────────┐
   │             │    ROLL     │      │ ATTACK SEL.  │
   │             │ tira el dado│      │ tap de nuevo │
   │             └──────┬──────┘      └──────┬───────┘
   │                    │ rolled              │ 2do tap
   │                    ▼                     ▼
   │             ┌─────────────┐      ┌──────────────┐
   │             │  MOVEMENT   │      │ ATTACK TARGET│
   │             │ mueve (Npts)│      │ elige target │
   │             └──────┬──────┘      └──────┬───────┘
   │                    │ done/0pts           │ target elegido
   │                    ▼                     ▼
   │             ┌─────────────┐      ┌──────────────┐
   │             │     END     │      │    DEFENSE   │
   │             │ cerrando... │      │ (turno rival)│
   │             └─────────────┘      └──────────────┘
```

---

## 6. Plan de implementación priorizado

| # | Componente | Prioridad | Esfuerzo | Toques |
|---|---|---|---|---|
| A1 | FlowGuide bar (CTA) | P0 | ~3h | `flow_guide.gd` nuevo + integración en hud.gd |
| A2 | Phase stepper | P0 | ~2h | `hud.gd` (TopBar) |
| A3 | Highlights con pulso | P1 | ~1h | `board.gd _draw` + `_process` |
| A4 | Wizard ActionPanel | P1 | ~1h | `action_panel.gd` |
| A5 | Hints de primera vez | P2 | ~2h | `flow_guide.gd` + config persist |

**Total:** ~9h

---

## 7. Criterios de aceptación

- [ ] En cualquier momento de mi turno, el FlowGuide dice exactamente mi
      siguiente acción en ≤ 8 palabras
- [ ] El FlowGuide cambia de estado en < 100ms tras cada acción del jugador
- [ ] Los highlights de movimiento pulsan (distinguibles del placement zone)
- [ ] El stepper muestra la fase actual sin tapar el TurnLabel
- [ ] El botón activo del ActionPanel se distingue a simple vista
- [ ] Un jugador nuevo completa su primer turno sin ayuda externa
      (testeable: repro con `--onet-repro` y observar el flujo)

---

## 8. Riesgos

| Riesgo | Mitigación |
|---|---|
| El FlowGuide tapa elementos del board | Posición fija bajo el TopBar (zona muerta), altura 44px, semitransparente |
| Estados del FlowGuide desincronizados con la lógica | Los triggers son las SEÑALES existentes (fuente única de verdad), no flags duplicados |
| El stepper satura el TopBar en móvil | Los chips son de 24px de alto, colapsan a puntos en < 900px de ancho |
