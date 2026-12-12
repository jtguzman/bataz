# Guía de Desarrollo - Bataz

**Para**: Desarrolladores que quieren contribuir o modificar el código  
**Última actualización**: 2026-04-17 ✅ Actualizado con arquitectura modular

---

## Tabla de Contenidos

1. [Arquitectura general](#arquitectura-general)
2. [Flujo de datos y señales](#flujo-de-datos-y-señales)
3. [Sistemas principales](#sistemas-principales)
4. [Cómo añadir features](#cómo-añadir-features)
5. [Debugging y troubleshooting](#debugging-y-troubleshooting)
6. [Convenciones de código](#convenciones-de-código)
7. [FAQ](#faq)

---

## Arquitectura general

### Estructura de directorios

```
res://
├── scenes/              # Escenas de Godot (.tscn)
│   ├── board/           # Tablero y celdas
│   ├── pieces/          # Pawn
│   ├── cards/           # Visual de carta
│   ├── ui/              # HUD, lobby
│   └── main.tscn        # Escena principal del juego
│
├── scripts/             # Código GDScript
│   ├── game/            # Lógica core del juego
│   │   ├── game_manager.gd        # Estado del tablero (autoload)
│   │   ├── turn_manager.gd        # Fases y turnos (autoload)
│   │   ├── main.gd                # Orquestador principal (375 líneas)
│   │   └── game_config.gd         # Configuración de partida
│   │
│   ├── controllers/     # 🆕 Controllers de juego (lógica modular)
│   │   ├── music_controller.gd    # Sistema de música con crossfade
│   │   ├── placement_controller.gd # Fase de colocación inicial
│   │   ├── movement_controller.gd  # Movimiento de pawns
│   │   ├── attack_controller.gd    # Selección y ejecución de ataques
│   │   └── defense_controller.gd   # Respuesta defensiva y rolls
│   │
│   ├── cards/           # Sistema de cartas
│   │   ├── card_system.gd         # Deck, hands (autoload)
│   │   └── card_ui.gd             # Botón visual de carta
│   │
│   ├── board/           # Tablero y visualización
│   │   └── board.gd               # Rendering + input
│   │
│   ├── pieces/          # Piezas del juego
│   │   └── pawn.gd                # Lógica y animaciones de pawn
│   │
│   ├── ui/              # Interfaz de usuario
│   │   ├── hud.gd                 # Layout manager (666 líneas)
│   │   ├── lobby.gd               # Pantalla de inicio
│   │   └── components/            # 🆕 Componentes UI reutilizables
│   │       ├── dice_node.gd       # Dado animado
│   │       ├── hand_panel.gd      # Panel de cartas en mano
│   │       ├── info_panel.gd      # Mensajes y UI de defensa
│   │       └── history_panel.gd   # Historial de acciones
│   │
│   ├── global/          # Utilidades globales
│   │   ├── card_type.gd           # Enum de tipos de carta
│   │   └── dice_roller.gd         # Lógica de dados
│   │
│   ├── network/         # Multiplayer online
│   │   └── network_manager.gd     # WebSocket relay (autoload)
│   │
│   ├── tutorial/        # Sistema de tutoriales
│   │   ├── tutorial_manager.gd    # Control de tutorial
│   │   ├── puzzle_manager.gd      # Puzzles de entrenamiento
│   │   └── ...
│   │
│   ├── progression/     # Stats y progresión
│   │   └── player_stats.gd        # Tracking de estadísticas
│   │
│   └── settings/        # Configuración
│       └── settings_manager.gd    # Audio, gráficos, etc.
│
├── assets/              # Assets visuales y audio
│   ├── sprites/
│   ├── audio/
│   └── fonts/
│
├── docs/                # Documentación
│   ├── architecture.md
│   ├── CODE_REVIEW_COMPLETE.md
│   ├── REFACTORING_PLAN.md
│   └── DEVELOPER_GUIDE.md (este archivo)
│
└── addons/              # Plugins de Godot
	└── godot_mcp/       # Plugin MCP (NO MODIFICAR)
```

---

### 🆕 Arquitectura Modular (Post-Refactoring 2026-04-17)

El código ha sido refactorizado para eliminar "God Objects":
- **Main.gd**: 679 → 375 líneas (-44.8%) — ahora solo orquesta
- **HUD.gd**: 1008 → 666 líneas (-34.0%) — ahora solo layout

#### Controllers (scripts/controllers/)

Cada controller maneja **una sola responsabilidad**:

| Controller | Responsabilidad | Líneas |
|------------|-----------------|--------|
| `MusicController` | Música con crossfade automático | 165 |
| `PlacementController` | Fase de colocación inicial (6 pawns) | 160 |
| `MovementController` | Movimiento con validación de puntos | 130 |
| `AttackController` | Selección y ejecución de ataques | 248 |
| `DefenseController` | Defensa reactiva y coordinación de rolls | 153 |

**Patrón**: Dependency Injection + Signal-based communication

```gdscript
# En Main.gd
var _movement_controller: MovementController

func _ready():
	_movement_controller = MovementController.new()
	_movement_controller.setup(board, _tutorial_overlay)  # Dependency Injection
	add_child(_movement_controller)
	
	# Signal wiring
	hud.movement_done_requested.connect(_movement_controller.finish_movement)
```

#### Componentes UI (scripts/ui/components/)

Cada componente renderiza **un solo elemento**:

| Componente | Responsabilidad | Líneas |
|------------|-----------------|--------|
| `DiceNode` | Dado animado con formas geométricas | 176 |
| `HandPanel` | Cartas agrupadas con stacking y badges | 251 |
| `InfoPanel` | Mensajes temporales y UI de defensa | 181 |
| `HistoryPanel` | Log de acciones con auto-scroll | 160 |

**Patrón**: Component Pattern + Encapsulation

```gdscript
# En HUD.gd
var _hand_panel: HandPanel

func _ready():
	_hand_panel = HandPanel.new()
	_hand_panel.position = Vector2(12, 20)
	add_child(_hand_panel)
	
	# Signal wiring
	_hand_panel.card_tapped.connect(_on_hand_card_tapped)

func update_hand(hand: Array):
	_hand_panel.rebuild_hand(hand)  # Delega a componente
```

**Beneficios**:
- ✅ Código más legible y mantenible
- ✅ Testing unitario facilitado
- ✅ Reutilización de componentes
- ✅ Cambios localizados sin efectos secundarios

**Documentación detallada**:
- Controllers: `scripts/controllers/README.md`
- Componentes: `scripts/ui/components/README.md`
- Resumen: `docs/development/REFACTORING_SUMMARY.md`

---

## Flujo de datos y señales

### Autoloads (singletons globales)

```
GameManager     — Estado del tablero (board_state, pawn_count)
TurnManager     — Estado del turno (current_player, phase)
CardSystem      — Cartas (draw_pile, hands, discard_pile)
NetworkManager  — Comunicación online (WebSocket)
PlayerStats     — Estadísticas del jugador
TutorialManager — Progreso del tutorial
SettingsManager — Configuración del juego
```

**Acceso**: Desde cualquier script con `GameManager.metodo()` o `TurnManager.current_player`

---

### Flujo de señales (signals)

```mermaid
┌──────────┐
│   HUD    │ Jugador toca carta
└────┬─────┘
	 │ card_played_by_ui(player, card_index)
	 ▼
┌──────────┐
│  Main    │ Procesa acción, llama CardSystem
└────┬─────┘
	 │
	 ▼
┌─────────────┐
│ CardSystem  │ Ejecuta play_card()
└────┬────────┘
	 │ card_played(player, type)
	 ├─────────────────────────┐
	 ▼                         ▼
┌──────────────┐         ┌──────────────┐
│ TurnManager  │         │     HUD      │
│ Avanza fase  │         │ Actualiza UI │
└──────────────┘         └──────────────┘
```

#### Señales principales

**GameManager**:
- `game_started` — Partida iniciada (después de placement)
- `game_over(winner: int)` — Partida terminada
- `pawn_removed(pos, team)` — Pawn eliminado
- `pawn_moved(from, to)` — Pawn movido
- `placement_started(player)` — Inicio de fase de colocación

**TurnManager**:
- `turn_started(player)` — Nuevo turno
- `phase_changed(phase)` — Cambio de fase
- `turn_ended(player)` — Turno finalizado
- `defense_requested(attacker, defender, die_sides)` — Solicita defensa
- `attack_resolved(...)` — Ataque resuelto
- `movement_rolled(points)` — Dado de movimiento tirado

**CardSystem**:
- `card_played(player, type)` — Carta jugada
- `card_drawn(player, type)` — Carta robada
- `hand_changed(player, hand)` — Mano cambió

**Board**:
- `board_cell_tapped(cell: Vector2i)` — Celda tocada

**HUD**:
- `card_played_by_ui(player, card_index)` — Usuario tocó carta
- `discard_pass_requested(player)` — Usuario pide pasar
- `movement_done_requested` — Usuario terminó movimiento
- `defense_chosen(played, card_index)` — Usuario eligió defensa
- `placement_confirmed(player)` — Placement confirmado

---

## Sistemas principales

### 1. GameManager (estado del tablero)

**Responsabilidad**: Mantener el estado del tablero y validar acciones.

**Estado interno**:
```gdscript
var board_state: Dictionary = {}  # Vector2i → int (team)
var pawn_count: Array[int] = [0, 6, 6]  # pawn_count[1] = pawns de P1
```

**API pública**:

```gdscript
# Consultas
func get_team_at(pos: Vector2i) -> int
func is_occupied(pos: Vector2i) -> bool
func get_adjacent_allies(pos: Vector2i, team: int) -> int
func get_valid_moves(pos: Vector2i) -> Array[Vector2i]
func get_valid_attack_targets(pos: Vector2i) -> Array[Vector2i]
func has_valid_attacker(team: int) -> bool

# Mutaciones
func move_pawn(from: Vector2i, to: Vector2i) -> void
func remove_pawn_at(pos: Vector2i) -> void
func load_custom_state(custom_board: Dictionary) -> void  # Para puzzles
```

**Cuándo usar**:
- Necesitas saber qué equipo está en una celda
- Quieres validar si un movimiento es legal
- Necesitas contar aliados adyacentes para calcular el dado

**No usar para**:
- Renderizar el tablero (usa Board.gd)
- Mover pawns directamente sin validación (siempre llama a `move_pawn`)

---

### 2. TurnManager (lógica de turnos)

**Responsabilidad**: Controlar el flujo de turnos y fases.

**Estado interno**:
```gdscript
enum Phase { PLAY_CARD, RESOLVE_MOVEMENT, RESOLVE_ATTACK, RESOLVE_DEFENSE, END }
var current_player: int = 1
var phase: Phase = Phase.PLAY_CARD
var movement_points: int = 0
var pending_attack: Dictionary = {}
```

**API pública**:

```gdscript
# Control de turnos
func start_game() -> void
func end_turn() -> void

# Eventos de fase
func on_card_played(type: CardType.Type) -> void
func begin_movement_with_roll(roll: int) -> void
func on_movement_done() -> void
func consume_movement_point() -> void
func on_attack_declared(attacker, defender, adjacent) -> void
func on_defense_resolved_with_rolls(played, atk_roll, def_roll, def_die) -> void
func on_discard_and_pass() -> void

# Tutorial helpers
func set_phase_direct(phase: Phase) -> void  # Salta a una fase
```

**Diagrama de fases**:

```
PLAY_CARD → [Carta jugada]
	↓
	├─ RESOLVE_MOVEMENT → [Movimiento completo] → END
	├─ RESOLVE_ATTACK → RESOLVE_DEFENSE → [Defensa resuelta] → END
	└─ END (descarte/pass)
		 ↓
	[Flip board]
		 ↓
	PLAY_CARD (siguiente jugador)
```

**Cuándo usar**:
- Necesitas saber de quién es el turno: `TurnManager.current_player`
- Quieres saber en qué fase estamos: `TurnManager.phase`
- Necesitas avanzar la lógica del turno: llama a `on_*` methods

---

### 3. CardSystem (mazo y manos)

**Responsabilidad**: Gestionar el deck, manos de jugadores, descarte.

**Estado interno**:
```gdscript
var draw_pile: Array[CardType.Type] = []
var discard_pile: Array[CardType.Type] = []
var hand_p1: Array[CardType.Type] = []
var hand_p2: Array[CardType.Type] = []
```

**API pública**:

```gdscript
# Setup inicial
func setup() -> void  # Crea deck de 30, shuffle, reparte 4 a cada jugador

# Acciones
func play_card(player: int, index: int) -> CardType.Type
func draw_card(player: int) -> void
func selective_discard(player: int, indices: Array[int]) -> void
func discard_and_refill(player: int) -> void  # Obsoleto, usar selective_discard

# Consultas
func get_hand(player: int) -> Array  # Retorna copia de la mano

# Tutorial helpers
func set_hands_direct(p1: Array, p2: Array) -> void
```

**Cuándo usar**:
- Usuario juega carta: `CardSystem.play_card(player, index)`
- Necesitas ver la mano: `var hand = CardSystem.get_hand(1)`
- Post-ataque o post-movimiento: `CardSystem.draw_card(player)`

**Comportamiento automático**:
- Si `draw_pile` está vacío, auto-shuffle de `discard_pile` → `draw_pile`

---

### 4. Board (visualización del tablero)

**Responsabilidad**: Renderizar el tablero, pawns, highlights. Detectar input táctil.

**No mantiene estado de juego** — lee de `GameManager.board_state`.

**API pública**:

```gdscript
# Highlights
func highlight_moves(cells: Array[Vector2i]) -> void
func highlight_attack_targets(cells: Array[Vector2i]) -> void
func highlight_placement_zone(cells: Array[Vector2i]) -> void
func set_selected(pos: Vector2i) -> void
func clear_highlights() -> void

# Rendering
func render_placement(placement_dict: Dictionary, team: int) -> void
func render_board(board_state: Dictionary) -> void  # Para puzzles
func clear_placement_pawns(team: int) -> void

# Utilidades
func get_cell_center(pos: Vector2i) -> Vector2
```

**Señales**:
- `board_cell_tapped(cell: Vector2i)` — Usuario tocó una celda

**Cuándo usar**:
- Mostrar movimientos válidos: `board.highlight_moves(GameManager.get_valid_moves(pos))`
- Limpiar highlights: `board.clear_highlights()`
- Renderizar estado custom: `board.render_board(custom_state)`

---

### 5. Main.gd (orquestador) — ✅ Refactorizado

**Responsabilidad**: Orquestar controllers, tutorial system, y stats tracking.

**📊 Antes**: 679 líneas con toda la lógica  
**📊 Ahora**: 375 líneas (-44.8%), solo orquestación

**Estructura actual**:

```gdscript
# Controllers (delegación)
var _music_controller: MusicController
var _placement_controller: PlacementController
var _movement_controller: MovementController
var _attack_controller: AttackController
var _defense_controller: DefenseController

func _ready():
	# Instanciar controllers
	_movement_controller = MovementController.new()
	_movement_controller.setup(board, _tutorial_overlay)
	add_child(_movement_controller)
	
	# Conectar señales HUD → Controllers
	hud.movement_done_requested.connect(_movement_controller.finish_movement)
	hud.defense_chosen.connect(_defense_controller.handle_defense_choice)
	
	# Conectar señales de sistemas
	TurnManager.phase_changed.connect(_on_phase_changed)
	GameManager.placement_started.connect(_placement_controller.start_placement)

# Delegación de input
func _on_board_cell_tapped(cell: Vector2i):
	match GameManager.state:
		GameManager.State.PLACEMENT_P1:
			_placement_controller.handle_cell_tap(cell, 1)
		GameManager.State.PLAYING:
			match TurnManager.phase:
				TurnManager.Phase.RESOLVE_MOVEMENT:
					_movement_controller.handle_cell_tap(cell)
				TurnManager.Phase.RESOLVE_ATTACK:
					_attack_controller.handle_attack_tap(cell)

func _on_phase_changed(phase):
	board.clear_highlights()
	_movement_controller.reset()
	_attack_controller.reset()
```

**Cuándo modificar**:
- ✅ Añadir nuevo controller: instanciar en `_ready()` y conectar señales
- ✅ Cambiar wiring de señales: actualizar conexiones en `_ready()`
- ❌ NO añadir lógica aquí: crear nuevo controller o extender uno existente

**Beneficios**:
- Código más legible y mantenible
- Testing facilitado (mock controllers)
- Fácil añadir features sin tocar orquestación central

---

### 6. HUD.gd (layout manager) — ✅ Refactorizado

**Responsabilidad**: Layout de UI y delegación a componentes.

**📊 Antes**: 1008 líneas con toda la renderización  
**📊 Ahora**: 666 líneas (-34.0%), solo layout

**Estructura actual**:

```gdscript
# Componentes (delegación)
var _hand_panel: HandPanel
var _info_panel: InfoPanel
var _history_panel: HistoryPanel
var _roll_node: DiceNode  # Para panel de roll modal

func _ready():
	# Instanciar componentes
	_hand_panel = HandPanel.new()
	_hand_panel.position = Vector2(12, 20)
	add_child(_hand_panel)
	_hand_panel.card_tapped.connect(_on_hand_card_tapped)
	
	_info_panel = InfoPanel.new()
	_info_panel.position = Vector2(910, 480)
	_info_panel.size = Vector2(242, 168)
	add_child(_info_panel)
	_info_panel.defense_play_requested.connect(_on_defense_play)
	
	_history_panel = HistoryPanel.new()
	_history_panel.position = Vector2(910, 0)
	_history_panel.size = Vector2(242, 480)
	add_child(_history_panel)

# Delegación a componentes
func update_hand(hand: Array):
	_hand_panel.rebuild_hand(hand)

func show_dice_result(die_label: String, result: int):
	_info_panel.show_dice(die_label, result)

func start_turn_entry(player: int, card_type: int):
	_history_panel.start_turn_entry(player, card_type)
```

**API pública** (delegación):

```gdscript
# Hand panel
func update_hand(hand: Array) -> void
func highlight_attack_cards() -> void
func set_discard_selection(indices: Array[int]) -> void

# Info panel
func show_dice_result(die_label: String, result: int) -> void
func show_message(msg: String) -> void
func show_defense_request(defender: int, die_sides: int, has_card: bool) -> void

# History panel
func start_turn_entry(player: int, card_type: int) -> void
func add_history_detail(detail: String) -> void
func finish_turn_entry() -> void

# Placement UI (aún en HUD.gd)
func show_placement_ui(player: int) -> void
func update_placement_count(n: int) -> void
func hide_placement_ui() -> void

# Dice rolling modal (aún en HUD.gd)
func request_roll(die_sides: int, cancellable: bool) -> int  # async
func show_opponent_roll(title: String, die_sides: int, value: int) -> void
```

**Señales**:
- `card_played_by_ui(player, card_index)`
- `discard_pass_requested(player)`
- `movement_done_requested`
- `defense_chosen(played, card_index)`
- `placement_confirmed(player)`
- `attack_card_pending(player, card_index)`
- `attack_card_cancelled`

**Cuándo modificar**:
- ✅ Añadir nuevo componente UI: instanciar en `_ready()` y posicionar
- ✅ Cambiar layout: ajustar posiciones y tamaños
- ❌ NO añadir lógica de rendering aquí: crear nuevo componente en `scripts/ui/components/`

**Beneficios**:
- Componentes reutilizables (ej: DiceNode en tutoriales)
- Testing visual facilitado
- Código más organizado y legible

---

### 7. 🆕 Controllers (lógica de juego modular)

Los controllers encapsulan lógica de juego específica. Ver `scripts/controllers/README.md` para documentación completa.

#### MusicController

**Responsabilidad**: Sistema de música con crossfade automático.

```gdscript
var _music_controller: MusicController

func _ready():
	_music_controller = MusicController.new()
	add_child(_music_controller)
	_music_controller.start_game_music()  # 4 tracks random
	
	GameManager.game_over.connect(func(winner):
		_music_controller.play_win_track()
	)
```

**API**: `start_game_music()`, `play_win_track()`, `stop()`

---

#### PlacementController

**Responsabilidad**: Fase de colocación inicial (6 pawns por jugador).

```gdscript
var _placement_controller: PlacementController

func _ready():
	_placement_controller = PlacementController.new()
	_placement_controller.setup(board, hud)
	add_child(_placement_controller)
	
	GameManager.placement_started.connect(_placement_controller.start_placement)
	hud.placement_confirmed.connect(_placement_controller.confirm_placement)

func _on_board_cell_tapped(cell):
	if GameManager.state == GameManager.State.PLACEMENT_P1:
		_placement_controller.handle_cell_tap(cell, 1)
```

**API**: `setup()`, `start_placement()`, `handle_cell_tap()`, `confirm_placement()`

---

#### MovementController

**Responsabilidad**: Movimiento de pawns con validación de puntos.

```gdscript
var _movement_controller: MovementController

func _ready():
	_movement_controller = MovementController.new()
	_movement_controller.setup(board, _tutorial_overlay)
	add_child(_movement_controller)
	
	hud.movement_done_requested.connect(_movement_controller.finish_movement)

func _on_board_cell_tapped(cell):
	if TurnManager.phase == TurnManager.Phase.RESOLVE_MOVEMENT:
		_movement_controller.handle_cell_tap(cell)

func _on_phase_changed(phase):
	_movement_controller.reset()
```

**API**: `setup()`, `handle_cell_tap()`, `finish_movement()`, `reset()`

---

#### AttackController

**Responsabilidad**: Selección y ejecución de ataques (con carta o directos).

```gdscript
var _attack_controller: AttackController

func _ready():
	_attack_controller = AttackController.new()
	_attack_controller.setup(board, hud, _tutorial_overlay)
	add_child(_attack_controller)
	
	hud.attack_card_pending.connect(_attack_controller.on_attack_card_pending)
	hud.attack_card_cancelled.connect(_attack_controller.on_attack_card_cancelled)
	
	# Stats tracking
	_attack_controller.attack_executed.connect(func(ap, dp):
		PlayerStats.record_attack(TurnManager.current_player)
	)

func _on_board_cell_tapped(cell):
	if TurnManager.phase == TurnManager.Phase.PLAY_CARD:
		if _attack_controller.has_pending_attack_card():
			_attack_controller.handle_attack_card_tap(cell)
	elif TurnManager.phase == TurnManager.Phase.RESOLVE_ATTACK:
		_attack_controller.handle_attack_tap(cell)
```

**API**: `setup()`, `on_attack_card_pending()`, `handle_attack_card_tap()`, `handle_attack_tap()`, `highlight_pending_attack()`, `has_pending_attack_card()`, `reset()`

**Signals**: `attack_executed(attacker_pos, defender_pos)`

---

#### DefenseController

**Responsabilidad**: Defensa reactiva y coordinación de rolls (online/local).

```gdscript
var _defense_controller: DefenseController

func _ready():
	_defense_controller = DefenseController.new()
	_defense_controller.setup(board, hud, _tutorial_overlay)
	add_child(_defense_controller)
	
	hud.defense_chosen.connect(_defense_controller.handle_defense_choice)
	
	if NetworkManager.is_online:
		NetworkManager.defense_response_received.connect(
			_defense_controller.handle_defense_response_received
		)
		NetworkManager.attack_roll_received.connect(
			_defense_controller.handle_attack_roll_received
		)
		NetworkManager.defense_roll_received.connect(
			_defense_controller.handle_defense_roll_received
		)
```

**API**: `setup()`, `handle_defense_choice()`, `handle_defense_response_received()`, `handle_attack_roll_received()`, `handle_defense_roll_received()`

---

### 8. 🆕 Componentes UI (rendering modular)

Los componentes UI encapsulan renderizado de elementos específicos. Ver `scripts/ui/components/README.md` para documentación completa.

#### DiceNode

**Responsabilidad**: Dado animado con formas geométricas (d4-d20).

```gdscript
var dice := DiceNode.new()
dice.custom_minimum_size = Vector2(80, 80)
add_child(dice)

dice.setup(6)  # Configurar como d6 (azul, cuadrado)
await dice.play_animation(4)  # Animar y mostrar resultado 4
```

**API**: `setup(sides)`, `play_animation(result)` → Signal

---

#### HandPanel

**Responsabilidad**: Panel de cartas en mano con agrupación por tipo.

```gdscript
var hand := HandPanel.new()
hand.position = Vector2(12, 20)
add_child(hand)
hand.card_tapped.connect(_on_hand_card_tapped)

# Reconstruir mano
var cards := [CardType.Type.MOVEMENT, CardType.Type.ATTACK]
hand.rebuild_hand(cards)

# Resaltar cartas de un tipo
hand.highlight_cards_of_type(CardType.Type.ATTACK)

# Marcar cartas para descarte
hand.set_discard_selection([0, 2])
```

**API**: `rebuild_hand()`, `highlight_cards_of_type()`, `set_discard_selection()`, `clear_selection()`

**Signals**: `card_tapped(hand_index, card_type)`

---

#### InfoPanel

**Responsabilidad**: Panel de información (dados, mensajes, UI de defensa).

```gdscript
var info := InfoPanel.new()
info.position = Vector2(910, 480)
info.size = Vector2(242, 168)
add_child(info)
info.defense_play_requested.connect(_on_defense_play)

# Mostrar dado (auto-limpia en 1.5s)
info.show_dice("1d6", 4)

# Mostrar mensaje
info.show_message("No pawns adjacent to enemies")

# UI de defensa
info.show_defense_request(2, 8, true)
```

**API**: `show_dice()`, `show_message()`, `show_attack_result()`, `show_defense_request()`, `hide_defense_request()`, `clear()`

**Signals**: `defense_play_requested()`, `defense_pass_requested()`

---

#### HistoryPanel

**Responsabilidad**: Panel de historial con log de acciones.

```gdscript
var history := HistoryPanel.new()
history.position = Vector2(910, 0)
history.size = Vector2(242, 480)
add_child(history)

# Modo hot-seat: tracking de turno
history.start_turn_entry(1, CardType.Type.MOVEMENT)
history.add_detail("  Rolled 3 pts")
history.finish_turn_entry()

# Modo online: evento instantáneo
history.add_event("Player 1 played Movement card\n  Rolled 3 pts")
```

**API**: `add_event()`, `start_turn_entry()`, `add_detail()`, `mark_discard_pass()`, `finish_turn_entry()`, `clear()`

---

## Cómo añadir features

### Feature: Nueva carta especial

**Ejemplo**: Carta "Teleport" que mueve un pawn a cualquier celda vacía.

**Paso 1**: Añadir el tipo de carta

```gdscript
# res://scripts/global/card_type.gd
class_name CardType

enum Type {
	MOVEMENT,
	ATTACK,
	DEFENSE,
	TELEPORT,  # ← Nueva
}
```

**Paso 2**: Añadir cartas al deck

```gdscript
# res://scripts/cards/card_system.gd
func _build_deck() -> void:
	draw_pile.clear()
	discard_pile.clear()
	for i in 10:
		draw_pile.append(CardType.Type.MOVEMENT)
		draw_pile.append(CardType.Type.ATTACK)
		draw_pile.append(CardType.Type.DEFENSE)
	for i in 5:
		draw_pile.append(CardType.Type.TELEPORT)  # ← 5 cartas teleport
```

**Paso 3**: Añadir fase de resolución

```gdscript
# res://scripts/game/turn_manager.gd
func on_card_played(type: CardType.Type) -> void:
	match type:
		CardType.Type.ATTACK:
			phase = Phase.RESOLVE_ATTACK
			phase_changed.emit(phase)
		CardType.Type.TELEPORT:
			phase = Phase.RESOLVE_TELEPORT  # ← Nueva fase
			phase_changed.emit(phase)
		CardType.Type.DEFENSE:
			push_warning("[TurnManager] Defense card cannot be played proactively")
```

**Paso 4**: Manejar input en Main

```gdscript
# res://scripts/game/main.gd
func _on_board_cell_tapped(cell: Vector2i) -> void:
	match GameManager.state:
		GameManager.State.PLAYING:
			match TurnManager.phase:
				# ...
				TurnManager.Phase.RESOLVE_TELEPORT:
					_handle_teleport_tap(cell)

func _handle_teleport_tap(cell: Vector2i) -> void:
	if _teleport_selected == Vector2i(-1, -1):
		# Seleccionar pawn a teleportar
		if GameManager.get_team_at(cell) == TurnManager.current_player:
			_teleport_selected = cell
			board.set_selected(cell)
	else:
		# Teleportar a celda vacía
		if not GameManager.is_occupied(cell):
			GameManager.move_pawn(_teleport_selected, cell)
			CardSystem.draw_card(TurnManager.current_player)
			_teleport_selected = Vector2i(-1, -1)
			board.clear_highlights()
			TurnManager.phase = TurnManager.Phase.END
			TurnManager.phase_changed.emit(TurnManager.phase)
```

**Paso 5**: Añadir textura de carta

1. Crear `res://assets/sprites/cards/card-teleport.png`
2. Cargar en HUD:

```gdscript
# res://scripts/ui/hud.gd
func _load_card_textures() -> void:
	_card_textures[CardType.Type.MOVEMENT] = load("res://assets/sprites/cards/card-move.png")
	_card_textures[CardType.Type.ATTACK]   = load("res://assets/sprites/cards/card-attack.png")
	_card_textures[CardType.Type.DEFENSE]  = load("res://assets/sprites/cards/card-defense.png")
	_card_textures[CardType.Type.TELEPORT] = load("res://assets/sprites/cards/card-teleport.png")  # ← Nueva
```

---

### Feature: Nueva fase de colocación "estratégica"

**Objetivo**: En lugar de colocar 6 pawns en 2 filas, permitir colocar en cualquier parte del tablero.

**Paso 1**: Modificar zona de colocación

```gdscript
# res://scripts/game/game_manager.gd
func get_placement_zone(player: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	# Permitir todo el tablero
	for row in 6:
		for col in 6:
			cells.append(Vector2i(col, row))
	return cells
```

**Paso 2**: Actualizar validación

```gdscript
func place_pawn(player: int, pos: Vector2i) -> void:
	var dict := placement_p1 if player == 1 else placement_p2
	if dict.size() >= 6 and not dict.has(pos):
		return
	var zone := get_placement_zone(player)
	if pos not in zone:
		return
	# Validar que no está ocupada por el otro jugador
	var other_dict := placement_p2 if player == 1 else placement_p1
	if other_dict.has(pos):
		push_warning("[GameManager] Cell already occupied by other player")
		return
	dict[pos] = player
```

**Paso 3**: (Opcional) Añadir restricciones

Ejemplo: No permitir colocar pawns adyacentes al oponente.

```gdscript
func is_valid_placement(player: int, pos: Vector2i) -> bool:
	var other_dict := placement_p2 if player == 1 else placement_p1
	# Verificar celdas adyacentes
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var neighbor := Vector2i(pos.x + dx, pos.y + dy)
			if other_dict.has(neighbor):
				return false  # Adyacente a enemigo
	return true
```

---

### Feature: Power-ups en el tablero

**Objetivo**: Algunas celdas dan bonus (ej: +1 al dado de ataque).

**Paso 1**: Añadir data de power-ups

```gdscript
# res://scripts/game/game_manager.gd
var power_ups: Dictionary = {}  # Vector2i → String ("attack_boost", "defense_boost", etc.)

func place_power_ups() -> void:
	power_ups[Vector2i(2, 2)] = "attack_boost"
	power_ups[Vector2i(3, 3)] = "defense_boost"
```

**Paso 2**: Modificar cálculo de dados

```gdscript
# res://scripts/game/turn_manager.gd
func on_attack_declared(attacker_pos: Vector2i, defender_pos: Vector2i, attacker_adjacent: int) -> void:
	var die_sides := DiceRoller.get_die_sides(attacker_adjacent)
	
	# Aplicar power-up si el atacante está en una celda con boost
	if GameManager.power_ups.get(attacker_pos) == "attack_boost":
		die_sides += 2  # d4 → d6, d6 → d8, etc.
	
	pending_attack = {
		"attacker_pos": attacker_pos,
		"defender_pos": defender_pos,
		"die_sides": die_sides,
	}
	# ...
```

**Paso 3**: Renderizar power-ups en el tablero

```gdscript
# res://scripts/board/board.gd
func _draw() -> void:
	# ... código de board normal ...
	
	# Dibujar íconos de power-ups
	for pos in GameManager.power_ups:
		var icon_pos := get_cell_center(pos)
		var type := GameManager.power_ups[pos]
		var color := Color.RED if type == "attack_boost" else Color.BLUE
		draw_circle(icon_pos, 10.0, color)
```

---

## Debugging y troubleshooting

### Problema: "Carta no se puede jugar"

**Síntomas**: Usuario toca carta pero no pasa nada.

**Debug steps**:

1. Verificar que la carta es del tipo correcto:
```gdscript
var hand = CardSystem.get_hand(TurnManager.current_player)
print("Hand: ", hand)  # [1, 0, 2, 1] → 0=MOV, 1=ATK, 2=DEF
```

2. Verificar la fase actual:
```gdscript
print("Phase: ", TurnManager.phase)  # Debe ser PLAY_CARD
```

3. Verificar que es el turno del jugador:
```gdscript
print("Current player: ", TurnManager.current_player)
print("Trying to play for player: ", player)
```

4. Si es carta de ataque, verificar que hay atacantes válidos:
```gdscript
print("Has valid attacker: ", GameManager.has_valid_attacker(TurnManager.current_player))
```

---

### Problema: "Pawn no se mueve"

**Síntomas**: Usuario toca pawn y celda destino, pero no se mueve.

**Debug steps**:

1. Verificar puntos de movimiento:
```gdscript
print("Movement points: ", TurnManager.movement_points)
```

2. Verificar que la celda destino es válida:
```gdscript
var moves = GameManager.get_valid_moves(selected_pawn)
print("Valid moves from ", selected_pawn, ": ", moves)
print("Target cell ", target, " is valid: ", target in moves)
```

3. Verificar que GameManager se actualizó:
```gdscript
print("Board state before: ", GameManager.board_state)
GameManager.move_pawn(from, to)
print("Board state after: ", GameManager.board_state)
```

4. Verificar que Board recibió la señal:
```gdscript
# En board.gd
func _on_pawn_moved(from_pos: Vector2i, to_pos: Vector2i) -> void:
	print("[Board] Pawn moved from ", from_pos, " to ", to_pos)
	# ...
```

---

### Problema: "Online mode no sincroniza"

**Síntomas**: Un jugador hace acción pero el otro no la ve.

**Debug steps**:

1. Verificar conexión:
```gdscript
print("Is online: ", NetworkManager.is_online)
print("My player slot: ", NetworkManager.my_player_slot)
print("Connection state: ", NetworkManager.connection_state)
```

2. Verificar que se envió el mensaje:
```gdscript
# En main.gd
func _handle_movement_tap(cell: Vector2i) -> void:
	if NetworkManager.is_online:
		print("[Main] Sending move_pawn to network")
		NetworkManager.move_pawn(_move_selected, cell)
```

3. Verificar que se recibió:
```gdscript
# En network_manager.gd
func _on_event_received(data: Dictionary) -> void:
	print("[Network] Received event: ", data)
```

4. Verificar logs en ambos jugadores:
- Abrir consola de Godot en ambas instancias
- Comparar secuencia de eventos

---

### Herramientas de debugging

**Godot Debugger**:
- `F5` para correr con debugger attached
- Breakpoints: Click izquierda del número de línea
- Step Over: `F10`, Step Into: `F11`, Continue: `F12`

**Print debugging**:
```gdscript
print("[GameManager] Moving pawn from ", from_pos, " to ", to_pos)
print_debug("Stack trace:")  # Imprime call stack
```

**Godot Remote debugger**:
- Conecta tu PC al dispositivo móvil via IP
- Ve logs y usa el inspector en tiempo real

---

## Convenciones de código

### Naming

```gdscript
# Variables
var current_player: int  # snake_case
var _private_var: int    # prefijo _ para privado

# Constantes
const MAX_PLAYERS := 2   # SCREAMING_SNAKE_CASE

# Funciones
func get_team_at(pos: Vector2i) -> int:  # snake_case
func _on_signal_received() -> void:      # _on_ para signal handlers
func _private_function() -> void:        # prefijo _ para privado

# Clases
class_name GameManager  # PascalCase
class_name CardType     # PascalCase

# Enums
enum State { IDLE, MOVING, ATTACKING }  # PascalCase para el enum, SCREAMING para valores

# Señales
signal card_played(player: int, type: CardType.Type)  # snake_case
signal game_over(winner: int)
```

---

### Tipado estático

**Siempre usa tipado fuerte**:

✅ **BIEN**:
```gdscript
var current_player: int = 1
var board_state: Dictionary = {}
func get_team_at(pos: Vector2i) -> int:
	return board_state.get(pos, 0)
```

❌ **MAL**:
```gdscript
var current_player = 1  # No type hint
var board_state = {}    # No type hint
func get_team_at(pos):  # No parameter type, no return type
	return board_state.get(pos, 0)
```

---

### Comentarios y documentación

**Doc comments** para funciones públicas:

```gdscript
## Retorna el equipo en la posición especificada.
## Retorna 0 si la celda está vacía o fuera de límites.
func get_team_at(pos: Vector2i) -> int:
	return board_state.get(pos, 0)
```

**Comentarios inline** para lógica compleja:

```gdscript
func _build_deck() -> void:
	draw_pile.clear()
	discard_pile.clear()
	# 10 de cada tipo = 30 cartas total
	for i in 10:
		draw_pile.append(CardType.Type.MOVEMENT)
		draw_pile.append(CardType.Type.ATTACK)
		draw_pile.append(CardType.Type.DEFENSE)
```

**No comentes lo obvio**:

❌ **MAL**:
```gdscript
# Incrementa el contador
counter += 1
```

✅ **BIEN**:
```gdscript
# Reshuffle discard into draw pile before running out
if draw_pile.size() < count:
	draw_pile.append_array(discard_pile)
	discard_pile.clear()
	draw_pile.shuffle()
```

---

### Estructura de archivos

```gdscript
# 1. class_name (si aplica)
class_name GameManager

# 2. extends
extends Node

# 3. Doc comment de clase
## Gestiona el estado del tablero y las reglas del juego.

# 4. Signals
signal game_started
signal game_over(winner: int)

# 5. Enums
enum State { SETUP, PLAYING, GAME_OVER }

# 6. Constantes
const MAX_PLAYERS := 2

# 7. Variables exportadas
@export var board_size: int = 6

# 8. Variables públicas
var current_state: State = State.SETUP

# 9. Variables privadas
var _internal_counter: int = 0

# 10. @onready variables
@onready var board: Node2D = $Board

# 11. Funciones built-in (_ready, _process, etc.)
func _ready() -> void:
	pass

# 12. Funciones públicas
func get_team_at(pos: Vector2i) -> int:
	return 0

# 13. Funciones privadas
func _validate_position(pos: Vector2i) -> bool:
	return true

# 14. Signal handlers
func _on_signal_received() -> void:
	pass
```

---

### Errores comunes y cómo evitarlos

**1. Modificar estado directamente sin señales**

❌ **MAL**:
```gdscript
# En main.gd
TurnManager.current_player = 2  # ¡No emite señal!
```

✅ **BIEN**:
```gdscript
TurnManager.end_turn()  # Emite turn_ended, luego turn_started
```

---

**2. No validar antes de mutar**

❌ **MAL**:
```gdscript
GameManager.board_state[pos] = team  # ¿Y si pos está ocupado?
```

✅ **BIEN**:
```gdscript
if not GameManager.is_occupied(pos):
	GameManager.board_state[pos] = team
else:
	push_warning("Cell already occupied")
```

---

**3. Hardcodear valores en múltiples lugares**

❌ **MAL**:
```gdscript
# En board.gd
if pos.x >= 0 and pos.x < 6 and pos.y >= 0 and pos.y < 6:

# En game_manager.gd
if pos.x >= 0 and pos.x < 6 and pos.y >= 0 and pos.y < 6:
```

✅ **BIEN**:
```gdscript
# Centralizar en game_manager.gd
const BOARD_WIDTH := 6
const BOARD_HEIGHT := 6

func _in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < BOARD_WIDTH and pos.y >= 0 and pos.y < BOARD_HEIGHT

# Usar en todos lados
if GameManager._in_bounds(pos):
```

---

**4. Olvidar await en funciones async**

❌ **MAL**:
```gdscript
func _on_card_played(player: int, card_index: int) -> void:
	var roll = hud.request_roll(4)  # ¡No espera!
	print("Roll: ", roll)  # roll es null
```

✅ **BIEN**:
```gdscript
func _on_card_played(player: int, card_index: int) -> void:
	var roll: int = await hud.request_roll(4)  # Espera el resultado
	print("Roll: ", roll)  # roll tiene valor
```

---

**5. No limpiar tweens al salir de escena**

❌ **MAL**:
```gdscript
func animate_pawn() -> void:
	var tween = create_tween()
	tween.tween_property(self, "position", target, 1.0)
	# Si el nodo se libera antes de terminar → warning
```

✅ **BIEN**:
```gdscript
var _active_tween: Tween = null

func animate_pawn() -> void:
	if _active_tween and _active_tween.is_running():
		_active_tween.kill()
	_active_tween = create_tween()
	_active_tween.tween_property(self, "position", target, 1.0)

func _exit_tree() -> void:
	if _active_tween:
		_active_tween.kill()
```

---

## FAQ

### ¿Cómo añado un nuevo modo de juego (ej: 3 jugadores)?

**Respuesta**: Requiere cambios en múltiples sistemas:

1. **GameManager**: Cambiar `pawn_count` a soportar 3 jugadores:
```gdscript
var pawn_count: Array[int] = [0, 6, 6, 6]  # [unused, P1, P2, P3]
```

2. **TurnManager**: Ciclar entre 3 jugadores:
```gdscript
func end_turn() -> void:
	turn_ended.emit(current_player)
	current_player = (current_player % 3) + 1  # 1→2→3→1
	_begin_turn()
```

3. **CardSystem**: Añadir `hand_p3`:
```gdscript
var hand_p3: Array[CardType.Type] = []
```

4. **Board**: Definir zonas de placement para 3 jugadores (ej: triángulo en lugar de 2 filas).

5. **Colores de equipos**: Añadir tercer color.

**Estimación**: 2-3 días de trabajo.

---

### ¿Cómo hago que las cartas tengan efectos únicos?

**Respuesta**: Actualmente las cartas solo tienen tipos. Para efectos únicos:

**Opción 1 — Subtipos**:
```gdscript
enum Type { MOVEMENT, ATTACK, DEFENSE }
enum Subtype { NORMAL, DOUBLE_MOVE, POISON_ATTACK, SHIELD }

class Card:
	var type: Type
	var subtype: Subtype
```

**Opción 2 — Scripts de efectos**:
```gdscript
class Card:
	var type: Type
	var effect_script: GDScript  # Script que implementa apply_effect()
```

**Luego** en `TurnManager`:
```gdscript
func on_card_played(card: Card) -> void:
	if card.effect_script:
		card.effect_script.apply_effect(card, self)
```

---

### ¿Cómo añado animaciones de ataque más complejas?

**Respuesta**: Modifica `pawn.gd`:

```gdscript
func play_attack_anim(target_pos: Vector2, attack_type: String) -> void:
	match attack_type:
		"melee":
			_animate_melee_attack(target_pos)
		"ranged":
			_animate_ranged_attack(target_pos)
		"magic":
			_animate_magic_attack(target_pos)

func _animate_magic_attack(target_pos: Vector2) -> void:
	# Spawnnear partículas, projectile, etc.
	var projectile = Sprite2D.new()
	projectile.texture = load("res://assets/projectile.png")
	get_parent().add_child(projectile)
	projectile.position = position
	var tween = create_tween()
	tween.tween_property(projectile, "position", target_pos, 0.3)
	await tween.finished
	projectile.queue_free()
```

---

### ¿Cómo guardo el estado del juego para "resume game"?

**Respuesta**:

**Paso 1**: Serializar el estado

```gdscript
# res://scripts/game/game_saver.gd
class_name GameSaver

static func save_game(path: String) -> void:
	var save_data := {
		"board_state": GameManager.board_state,
		"pawn_count": GameManager.pawn_count,
		"current_player": TurnManager.current_player,
		"phase": TurnManager.phase,
		"movement_points": TurnManager.movement_points,
		"hand_p1": CardSystem.hand_p1,
		"hand_p2": CardSystem.hand_p2,
		"draw_pile": CardSystem.draw_pile,
		"discard_pile": CardSystem.discard_pile,
	}
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_var(save_data)
	file.close()

static func load_game(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	var save_data: Dictionary = file.get_var()
	file.close()
	
	GameManager.board_state = save_data["board_state"]
	GameManager.pawn_count = save_data["pawn_count"]
	TurnManager.current_player = save_data["current_player"]
	TurnManager.phase = save_data["phase"]
	TurnManager.movement_points = save_data["movement_points"]
	CardSystem.hand_p1 = save_data["hand_p1"]
	CardSystem.hand_p2 = save_data["hand_p2"]
	CardSystem.draw_pile = save_data["draw_pile"]
	CardSystem.discard_pile = save_data["discard_pile"]
```

**Paso 2**: Llamar en el momento adecuado

```gdscript
# Guardar al cambiar de escena o salir
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		GameSaver.save_game("user://save_game.dat")

# Cargar al iniciar
func _ready() -> void:
	if FileAccess.file_exists("user://save_game.dat"):
		GameSaver.load_game("user://save_game.dat")
```

---

### ¿Cómo implemento undo/redo?

**Respuesta**: Usa el patrón Command.

**Paso 1**: Define comandos

```gdscript
# res://scripts/game/commands/command.gd
class_name Command

func execute() -> void:
	pass

func undo() -> void:
	pass
```

```gdscript
# res://scripts/game/commands/move_command.gd
class_name MoveCommand extends Command

var from_pos: Vector2i
var to_pos: Vector2i

func _init(from: Vector2i, to: Vector2i):
	from_pos = from
	to_pos = to

func execute() -> void:
	GameManager.move_pawn(from_pos, to_pos)

func undo() -> void:
	GameManager.move_pawn(to_pos, from_pos)
```

**Paso 2**: Stack de comandos

```gdscript
# res://scripts/game/command_manager.gd
class_name CommandManager extends Node

var history: Array[Command] = []
var redo_stack: Array[Command] = []

func execute(cmd: Command) -> void:
	cmd.execute()
	history.append(cmd)
	redo_stack.clear()

func undo() -> void:
	if history.is_empty():
		return
	var cmd := history.pop_back()
	cmd.undo()
	redo_stack.append(cmd)

func redo() -> void:
	if redo_stack.is_empty():
		return
	var cmd := redo_stack.pop_back()
	cmd.execute()
	history.append(cmd)
```

**Paso 3**: Usar en lugar de llamadas directas

```gdscript
# En main.gd
var command_manager := CommandManager.new()

func _handle_movement_tap(cell: Vector2i) -> void:
	if cell in moves:
		var cmd := MoveCommand.new(_move_selected, cell)
		command_manager.execute(cmd)
```

---

## Recursos adicionales

- **Godot Docs**: https://docs.godotengine.org/en/stable/
- **GDScript Style Guide**: https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html
- **Signals tutorial**: https://docs.godotengine.org/en/stable/getting_started/step_by_step/signals.html
- **State machines in Godot**: https://www.gdquest.com/tutorial/godot/design-patterns/finite-state-machine/

---

## Conclusión

Esta guía cubre los aspectos fundamentales del codebase de Bataz. A medida que el proyecto evolucione:

1. **Actualiza esta guía** cuando añadas sistemas nuevos
2. **Lee `CODE_REVIEW_COMPLETE.md`** para entender issues actuales
3. **Sigue `REFACTORING_PLAN.md`** para mejorar la arquitectura

**¡Bienvenido al proyecto! 🎮**
