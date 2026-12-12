# System Architecture

> Maintained by Claude. Updated when a new system is introduced or significantly restructured.
> **Last Major Update**: 2026-04-17 - Refactoring completo con Controllers y Componentes UI

## System Map

```
[ Main (Node2D) ] ◄── 375 líneas (antes: 679)
      │
      ├── Controllers (delegación de lógica)
      │   ├── MusicController (crossfade automático)
      │   ├── PlacementController (fase inicial)
      │   ├── MovementController (movimiento)
      │   ├── AttackController (ataques)
      │   └── DefenseController (defensa)
      │
      ├── Tutorial System (puzzle manager)
      ├── Stats Tracking (PlayerStats)
      └── Signal Wiring (HUD ↔ Controllers ↔ Autoloads)

[ HUD (CanvasLayer scene) ] ◄── 666 líneas (antes: 1008)
      │
      ├── Componentes UI (delegación de renderizado)
      │   ├── HandPanel (cartas agrupadas con stacking)
      │   ├── InfoPanel (mensajes + UI de defensa)
      │   ├── HistoryPanel (log de acciones)
      │   └── DiceNode (dado animado)
      │
      ├── Dice Roll Panel (request_roll modal)
      ├── Placement UI (colocación inicial)
      └── Waiting Overlay (multiplayer online)

[ GameManager (Autoload) ] ── calls ──► [ TurnManager (Autoload) ]
      │                                        │
  board_state (Dict)                     phase enum
  pawn_count [0,8,8]                     current_player
      │                                        │
  signals: game_started, game_over,      signals: turn_started, phase_changed,
           pawn_removed, pawn_moved              defense_requested, attack_resolved,
                                                 movement_rolled, turn_ended

[ CardSystem (Autoload) ]
  draw_pile, discard_pile
  hand_p1[4], hand_p2[4]
  signals: hand_changed, card_played, card_drawn

[ DiceRoller (static class) ] ◄── called by ── TurnManager

[ Board (Node2D scene) ]
  ◄── signals from GameManager (game_started, pawn_removed, pawn_moved)
  ◄── called by Controllers (highlight_moves, set_selected, clear_highlights)
  ──► emits board_cell_tapped(Vector2i) → Main → Controllers
```

---

## Systems

### GameManager
- **Type:** Autoload
- **Script:** `res://scripts/game/game_manager.gd`
- **Responsibility:** Board state (Vector2i → team int). Pawn placement, movement, removal. Win condition check. Adjacency queries.
- **Signals emitted:** `game_started`, `game_over(winner)`, `pawn_removed(pos, team)`, `pawn_moved(from, to)`
- **Depends on:** CardSystem (calls `setup()`), TurnManager (calls `start_game()`)

### TurnManager
- **Type:** Autoload
- **Script:** `res://scripts/game/turn_manager.gd`
- **Responsibility:** Phase state machine (PLAY_CARD → RESOLVE_MOVEMENT/ATTACK → RESOLVE_DEFENSE → DRAW → END). Dice rolling. Attack pending state.
- **Phase enum:** `PLAY_CARD, RESOLVE_MOVEMENT, RESOLVE_ATTACK, RESOLVE_DEFENSE, DRAW, END`
- **Signals emitted:** `turn_started(player)`, `phase_changed(phase)`, `turn_ended(player)`, `defense_requested(ap, dp, roll, label)`, `attack_resolved(dp, survives, atk, def)`, `movement_rolled(points)`
- **Depends on:** CardSystem (draw_card, discard_and_refill), DiceRoller
- **Critical:** `on_movement_done()` and `on_defense_resolved()` set phase=END only — Main calls `end_turn()` after flip animation.

### CardSystem
- **Type:** Autoload
- **Script:** `res://scripts/cards/card_system.gd`
- **Responsibility:** 30-card deck (10×MOV/ATK/DEF). Two 4-card hands. Draw/discard/reshuffle logic.
- **Reshuffle rule:** Before ANY draw, if draw pile insufficient → shuffle entire discard into draw pile first.
- **Signals emitted:** `hand_changed(player, hand)`, `card_played(player, type)`, `card_drawn(player, type)`

### DiceRoller
- **Type:** Static class (no autoload)
- **Script:** `res://scripts/global/dice_roller.gd`
- **Responsibility:** `roll(sides) -> int`, `get_die_sides(adjacent_allies) -> int` (0→4, 1→6, 2→8, 3→10, 4→12, 5+→20)

### CardType
- **Type:** Global enum class
- **Script:** `res://scripts/global/card_type.gd`
- **Responsibility:** `enum Type { MOVEMENT, ATTACK, DEFENSE }`

### Main
- **Type:** Node2D (root scene)
- **Script:** `res://scripts/game/main.gd` (375 líneas)
- **Responsibility:** Orquestador principal. Instancia y configura controllers. Conecta signals entre HUD y controllers. Maneja tutorial system. Screen flip Tween.
- **Delegación:** Música → MusicController, Placement → PlacementController, Movimiento → MovementController, Ataques → AttackController, Defensa → DefenseController

### Board
- **Type:** Node2D (scene)
- **Script:** `res://scripts/board/board.gd`
- **Responsibility:** Visual rendering of grid + pawns. Input handling → `board_cell_tapped`. Highlight management. Animaciones de pawns.

### HUD
- **Type:** CanvasLayer (scene)
- **Script:** `res://scripts/ui/hud.gd` (666 líneas)
- **Responsibility:** Layout manager. Instancia y posiciona componentes UI. Maneja dice roll modal. Emite signals hacia Main. Actualiza estado visual según fase del juego.
- **Delegación:** Cartas → HandPanel, Mensajes → InfoPanel, Historial → HistoryPanel

---

## Controllers (Lógica de Juego)

### MusicController
- **Type:** Node (controller)
- **Script:** `res://scripts/controllers/music_controller.gd`
- **Responsibility:** Sistema de música con crossfade automático. Reproduce 4 tracks de juego con selección aleatoria. Transición suave entre tracks (5 segundos antes del fin). Track especial de victoria.
- **API pública:**
  - `start_game_music()` - Inicia reproducción de música del juego
  - `play_win_track()` - Reproduce track de victoria
  - `stop()` - Detiene toda la música

### PlacementController
- **Type:** Node (controller)
- **Script:** `res://scripts/controllers/placement_controller.gd`
- **Responsibility:** Maneja la fase de placement (colocación inicial de 6 pawns por jugador). Valida zona de placement. Añade/quita pawns con click. Confirma placement y avanza estado del juego.
- **API pública:**
  - `setup(board, hud)` - Configura referencias
  - `start_placement(player)` - Inicia fase para un jugador
  - `handle_cell_tap(cell, player)` - Maneja click en celda
  - `confirm_placement(player)` - Confirma y avanza

### MovementController
- **Type:** Node (controller)
- **Script:** `res://scripts/controllers/movement_controller.gd`
- **Responsibility:** Maneja movimiento de pawns. Selección de pawn, validación de destinos, ejecución de movimiento. Auto-termina cuando se agotan puntos de movimiento. Soporte para tutorial tracking.
- **API pública:**
  - `setup(board, tutorial_overlay)` - Configura referencias
  - `handle_cell_tap(cell)` - Maneja selección/movimiento
  - `finish_movement()` - Termina fase de movimiento
  - `reset()` - Limpia estado

### AttackController
- **Type:** Node (controller)
- **Script:** `res://scripts/controllers/attack_controller.gd`
- **Responsibility:** Maneja ataques con carta o directos. Selección de atacante y objetivo. Validación de targets adyacentes. Animaciones de ataque. Coordina con NetworkManager en modo online.
- **API pública:**
  - `setup(board, hud, tutorial_overlay)` - Configura referencias
  - `on_attack_card_pending(player, card_index)` - Inicia selección de atacante
  - `handle_attack_card_tap(cell)` - Maneja click con carta de ataque
  - `handle_attack_tap(cell)` - Maneja click en fase RESOLVE_ATTACK
  - `highlight_pending_attack(attacker, defender)` - Resalta ataque en progreso
  - `reset()` - Limpia estado
- **Signal emitido:** `attack_executed(attacker_pos, defender_pos)` - Para stats tracking

### DefenseController
- **Type:** Node (controller)
- **Script:** `res://scripts/controllers/defense_controller.gd`
- **Responsibility:** Maneja respuesta defensiva (jugar carta o pasar). Coordina rolls de dados en modo online (attacker roll → defender roll → resolución). Rolls locales en modo hot-seat. Animación de defensa.
- **API pública:**
  - `setup(board, hud, tutorial_overlay)` - Configura referencias
  - `handle_defense_choice(played, card_index)` - Maneja decisión del defensor
  - `handle_defense_response_received(played, card_index)` - Callback online (atacante)
  - `handle_attack_roll_received(atk_roll, die_sides)` - Callback online (defensor)
  - `handle_defense_roll_received(def_roll, def_die_sides)` - Callback online (atacante)

---

## UI Components (Presentación)

### DiceNode
- **Type:** Control (UI component)
- **Script:** `res://scripts/ui/components/dice_node.gd`
- **Responsibility:** Componente visual de dado con animación. Soporta d4, d6, d8, d10, d12, d20 con formas geométricas y colores distintivos. Animación de roll: rotación 360° + escala con bounce elástico.
- **API pública:**
  - `setup(sides)` - Configura tipo de dado
  - `play_animation(result)` - Anima y muestra resultado

### HandPanel
- **Type:** Control (UI component)
- **Script:** `res://scripts/ui/components/hand_panel.gd`
- **Responsibility:** Panel de cartas en mano con agrupación por tipo (Movement, Attack, Defense). Stacking visual con offset. Badge de conteo para múltiples cartas. Modos: normal, selección (glow amarillo), descarte (tint rojo).
- **API pública:**
  - `rebuild_hand(hand)` - Reconstruye visualización de mano
  - `highlight_cards_of_type(card_type)` - Resalta cartas de un tipo
  - `set_discard_selection(indices)` - Marca cartas para descarte
  - `clear_selection()` - Limpia selecciones
- **Signal emitido:** `card_tapped(hand_index, card_type)` - Click en carta

### InfoPanel
- **Type:** PanelContainer (UI component)
- **Script:** `res://scripts/ui/components/info_panel.gd`
- **Responsibility:** Panel de información (derecha inferior). Muestra resultados de dados y mensajes temporales. UI de solicitud de defensa (botones Play Defense / Pass). Auto-limpieza de mensajes con timer.
- **API pública:**
  - `show_dice(die_label, result)` - Muestra resultado de dado (auto-limpia en 1.5s)
  - `show_message(msg)` - Muestra mensaje temporal (auto-limpia en 2.0s)
  - `show_attack_result(atk, def, survives, atk_die, def_die)` - Resultado de ataque
  - `show_defense_request(defender, die_sides, has_card)` - Muestra UI de defensa
  - `hide_defense_request()` - Oculta UI de defensa
  - `clear()` - Limpia todo
- **Signals emitidos:** `defense_play_requested()`, `defense_pass_requested()`

### HistoryPanel
- **Type:** PanelContainer (UI component)
- **Script:** `res://scripts/ui/components/history_panel.gd`
- **Responsibility:** Panel de historial (columna derecha superior). Log de acciones del juego. Auto-scroll al final. Tracking de historia pendiente (se completa al final del turno). Soporte para modo hot-seat y online.
- **API pública:**
  - `add_event(text)` - Añade evento instantáneo (online)
  - `start_turn_entry(player, card_type)` - Inicia entrada pendiente
  - `add_detail(detail)` - Añade detalle a entrada pendiente
  - `mark_discard_pass(player, discard_count)` - Marca pase con descarte
  - `finish_turn_entry()` - Escribe entrada pendiente al historial
  - `clear()` - Limpia todo el historial
