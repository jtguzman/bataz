# Plan de Refactorización - Bataz

**Objetivo**: Transformar el código actual en una arquitectura más mantenible, testeable y extensible.

**Estrategia**: Refactorización incremental — cada paso mantiene el juego funcional.

---

## Fase 1: Extraer componentes UI (1-2 días)

### 1.1 Extraer DiceNode de HUD

**Archivo**: `res://scripts/ui/components/dice_node.gd`

```gdscript
# res://scripts/ui/components/dice_node.gd
class_name DiceNode extends Control

## Componente visual que representa un dado con animación
## Soporta d4, d6, d8, d10, d12, d20

var _sides: int = 6
var _color: Color = Color(0.30, 0.60, 1.00, 0.90)
var _number_label: Label

## Configura el dado con el número de caras especificado
func setup(sides: int) -> void:
    _sides = sides
    _color = _get_color_for_sides(sides)
    queue_redraw()

## Anima el dado y muestra el resultado
func play_animation(result: int) -> void:
    # Lógica de animación
    pass

func _get_color_for_sides(sides: int) -> Color:
    match sides:
        4:  return Color(0.20, 0.80, 0.40, 0.90)  # Verde
        6:  return Color(0.30, 0.60, 1.00, 0.90)  # Azul
        8:  return Color(0.70, 0.30, 1.00, 0.90)  # Púrpura
        10: return Color(1.00, 0.60, 0.20, 0.90)  # Naranja
        20: return Color(1.00, 0.85, 0.10, 0.90)  # Amarillo
        _:  return Color(0.30, 0.60, 1.00, 0.90)
```

**Migración**: Buscar `class DiceNode extends Control:` en hud.gd y mover a archivo nuevo.

---

### 1.2 Extraer HandPanel de HUD

**Archivo**: `res://scripts/ui/components/hand_panel.gd`

```gdscript
class_name HandPanel extends Control

## Panel que muestra las cartas en mano de un jugador
## Agrupa cartas por tipo con efecto de apilamiento

signal card_tapped(hand_index: int)

const CARD_W := 110.0
const CARD_H := 154.0
const STACK_OFFSET := 7.0
const CARD_GROUP_GAP := 12.0

var _card_textures: Dictionary = {}

## Reconstruye la visualización de la mano con las cartas dadas
func rebuild_hand(hand: Array[CardType.Type]) -> void:
    _clear_children()
    var groups := _group_cards_by_type(hand)
    _render_card_groups(groups)

## Resalta visualmente las cartas del tipo especificado
func highlight_cards_of_type(card_type: CardType.Type) -> void:
    for stack in get_children():
        var stack_type := _get_stack_type(stack)
        var is_highlighted := (stack_type == card_type)
        stack.modulate = Color.WHITE if is_highlighted else Color(0.35, 0.35, 0.35)

## Marca cartas como seleccionadas para descarte
func set_discard_selection(indices: Array[int]) -> void:
    for card_ctrl in _get_all_card_controls():
        var card_index := _get_card_index(card_ctrl)
        card_ctrl.modulate = Color(1.0, 0.45, 0.45) if card_index in indices else Color.WHITE
```

**Beneficios**:
- Lógica de rendering de cartas aislada
- Fácil de testear visualmente
- Reutilizable en otras pantallas (ej: deck builder)

---

### 1.3 Extraer InfoPanel de HUD

**Archivo**: `res://scripts/ui/components/info_panel.gd`

```gdscript
class_name InfoPanel extends PanelContainer

## Panel de información que muestra dados, mensajes y opciones de defensa

signal defense_play_requested
signal defense_pass_requested

var _dice_label: Label
var _result_label: Label
var _defense_section: Control
var _message_gen: int = 0

## Muestra un resultado de dado con auto-fade
func show_dice_result(die_label: String, result: int, duration: float = 1.5) -> void:
    _dice_label.text = die_label
    _result_label.text = str(result)
    _auto_clear_after(duration)

## Muestra un mensaje temporal
func show_message(text: String, duration: float = 2.0) -> void:
    _dice_label.text = text
    _result_label.text = ""
    _auto_clear_after(duration)

## Muestra las opciones de defensa
func show_defense_options(attacker_die: int, has_defense_card: bool) -> void:
    _dice_label.text = ""
    _result_label.text = ""
    _defense_section.visible = true
    # Configurar botones

func _auto_clear_after(seconds: float) -> void:
    _message_gen += 1
    var gen := _message_gen
    await get_tree().create_timer(seconds).timeout
    if _message_gen == gen:
        _clear()
```

---

### 1.4 Extraer HistoryPanel de HUD

**Archivo**: `res://scripts/ui/components/history_panel.gd`

```gdscript
class_name HistoryPanel extends PanelContainer

## Panel que muestra el historial de acciones del juego

var _scroll: ScrollContainer
var _entries: VBoxContainer

## Añade una entrada al historial
func add_entry(player: int, card_type: CardType.Type, detail: String) -> void:
    _entries.add_child(HSeparator.new())
    
    var label := Label.new()
    label.text = "P%d — %s\n%s" % [player, _card_type_name(card_type), detail]
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _entries.add_child(label)
    
    _scroll_to_bottom()

## Limpia todo el historial
func clear_history() -> void:
    for child in _entries.get_children():
        child.queue_free()

func _card_type_name(type: CardType.Type) -> String:
    match type:
        CardType.Type.MOVEMENT: return "Movement"
        CardType.Type.ATTACK: return "Attack"
        CardType.Type.DEFENSE: return "Defense"
        _: return "Unknown"
```

---

### 1.5 Nuevo HUD.gd simplificado

```gdscript
# res://scripts/ui/hud.gd
extends CanvasLayer

## HUD principal — orquesta los componentes UI

signal card_played_by_ui(player: int, card_index: int)
signal discard_pass_requested(player: int)
signal defense_chosen(played: bool, card_index: int)
signal movement_done_requested
signal placement_confirmed(player: int)

# Componentes UI
var hand_panel: HandPanel
var info_panel: InfoPanel
var history_panel: HistoryPanel
var roll_panel: DiceRollPanel
var placement_overlay: PlacementOverlay

func _ready() -> void:
    _init_components()
    _connect_component_signals()
    _connect_game_signals()

func _init_components() -> void:
    hand_panel = HandPanel.new()
    hand_panel.position = Vector2(12, 20)
    add_child(hand_panel)
    
    info_panel = InfoPanel.new()
    info_panel.position = Vector2(910, 480)
    add_child(info_panel)
    
    # etc...

func _connect_component_signals() -> void:
    hand_panel.card_tapped.connect(_on_hand_card_tapped)
    info_panel.defense_play_requested.connect(_on_defense_play)
    # etc...
```

**Resultado**: HUD.gd pasa de 1008 líneas a ~200 líneas.

---

## Fase 2: Extraer Controllers de Main (2-3 días)

### 2.1 MusicController

**Archivo**: `res://scripts/game/controllers/music_controller.gd`

```gdscript
class_name MusicController extends Node

## Controla la música del juego con crossfade automático

const GAME_TRACKS: Array = [
    "res://assets/audio/bataz-game-01.ogg",
    "res://assets/audio/bataz-game-02.ogg",
    "res://assets/audio/bataz-game-03.mp3",
    "res://assets/audio/bataz-game-04.mp3",
]
const WIN_TRACK := "res://assets/audio/bataz-win.ogg"
const CROSSFADE_DURATION := 5.0
const TARGET_VOLUME_DB := -6.0

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _active: AudioStreamPlayer
var _pending: AudioStreamPlayer

## Inicia la música del juego
func start_game_music() -> void:
    _music_a = AudioStreamPlayer.new()
    _music_b = AudioStreamPlayer.new()
    add_child(_music_a)
    add_child(_music_b)
    _active = _music_a
    _pending = _music_b
    _play_random_track_on(_active)

## Hace crossfade a la siguiente pista
func crossfade_to_next() -> void:
    _play_random_track_on(_pending)
    var tween := create_tween().set_parallel(true)
    tween.tween_property(_active, "volume_db", -80.0, CROSSFADE_DURATION)
    tween.tween_property(_pending, "volume_db", TARGET_VOLUME_DB, CROSSFADE_DURATION)
    await tween.finished
    _swap_players()

## Detiene la música del juego y reproduce la música de victoria
func play_win_music() -> void:
    _active.stop()
    _pending.stop()
    _active.stream = load(WIN_TRACK)
    _active.volume_db = TARGET_VOLUME_DB
    _active.play()
```

---

### 2.2 PlacementController

**Archivo**: `res://scripts/game/controllers/placement_controller.gd`

```gdscript
class_name PlacementController extends Node

## Controla la fase de colocación de piezas

signal placement_complete

var current_player: int = 0
var board: Node2D
var hud: CanvasLayer

## Inicia la fase de colocación para el jugador especificado
func start_placement(player: int) -> void:
    current_player = player
    var zone := GameManager.get_placement_zone(player)
    board.highlight_placement_zone(zone)
    hud.show_placement_ui(player)

## Maneja el tap en una celda durante placement
func handle_cell_tap(cell: Vector2i) -> void:
    var zone := GameManager.get_placement_zone(current_player)
    if cell not in zone:
        return
    
    var placement := _get_current_placement()
    if placement.has(cell):
        _remove_pawn(cell)
    elif placement.size() < 6:
        _place_pawn(cell)
    
    _update_ui()

## Confirma la colocación del jugador actual
func confirm_placement() -> void:
    var placement := _get_current_placement()
    if placement.size() != 6:
        push_warning("Placement incomplete: %d/6 pawns" % placement.size())
        return
    
    GameManager.confirm_placement(current_player)
    board.clear_placement_zone()
    hud.hide_placement_ui()
    
    placement_complete.emit()
```

---

### 2.3 MovementController

**Archivo**: `res://scripts/game/controllers/movement_controller.gd`

```gdscript
class_name MovementController extends Node

## Controla la fase de movimiento de piezas

signal movement_complete

var board: Node2D
var selected_pawn: Vector2i = Vector2i(-1, -1)
var movement_points: int = 0

## Inicia la fase de movimiento con los puntos dados
func start_movement(points: int) -> void:
    movement_points = points
    selected_pawn = Vector2i(-1, -1)
    board.clear_highlights()

## Maneja el tap en una celda durante movimiento
func handle_cell_tap(cell: Vector2i) -> void:
    var team := TurnManager.current_player
    
    if selected_pawn == Vector2i(-1, -1):
        # Seleccionar pieza
        if GameManager.get_team_at(cell) == team:
            _select_pawn(cell)
    else:
        # Intentar mover
        var moves := GameManager.get_valid_moves(selected_pawn)
        if cell in moves and movement_points > 0:
            _move_pawn_to(cell)
        elif GameManager.get_team_at(cell) == team:
            _select_pawn(cell)
        else:
            _deselect_pawn()

## Finaliza la fase de movimiento
func end_movement() -> void:
    movement_points = 0
    selected_pawn = Vector2i(-1, -1)
    board.clear_highlights()
    movement_complete.emit()

func _move_pawn_to(target: Vector2i) -> void:
    GameManager.move_pawn(selected_pawn, target)
    movement_points -= 1
    selected_pawn = target
    
    if movement_points > 0:
        board.set_selected(target)
        board.highlight_moves(GameManager.get_valid_moves(target))
    else:
        end_movement()
```

---

### 2.4 AttackController

**Archivo**: `res://scripts/game/controllers/attack_controller.gd`

```gdscript
class_name AttackController extends Node

## Controla la fase de ataque

signal attack_declared(attacker: Vector2i, defender: Vector2i)

var board: Node2D
var selected_attacker: Vector2i = Vector2i(-1, -1)
var pending_card_index: int = -1

## Inicia la selección de atacante (se llamó carta de ataque)
func start_attack_selection(card_index: int) -> void:
    pending_card_index = card_index
    selected_attacker = Vector2i(-1, -1)
    board.clear_highlights()

## Cancela la selección de ataque
func cancel_attack() -> void:
    pending_card_index = -1
    selected_attacker = Vector2i(-1, -1)
    board.clear_highlights()

## Maneja el tap durante la fase de ataque
func handle_cell_tap(cell: Vector2i) -> void:
    var team := TurnManager.current_player
    
    if selected_attacker == Vector2i(-1, -1):
        # Seleccionar atacante
        if GameManager.get_team_at(cell) == team:
            var targets := GameManager.get_valid_attack_targets(cell)
            if not targets.is_empty():
                _select_attacker(cell, targets)
    else:
        # Seleccionar objetivo
        var targets := GameManager.get_valid_attack_targets(selected_attacker)
        if cell in targets:
            _execute_attack(cell)
        elif GameManager.get_team_at(cell) == team:
            var new_targets := GameManager.get_valid_attack_targets(cell)
            if not new_targets.is_empty():
                _select_attacker(cell, new_targets)
        else:
            _deselect_attacker()

func _execute_attack(target: Vector2i) -> void:
    var attacker := selected_attacker
    var card_idx := pending_card_index
    
    # Limpiar estado
    pending_card_index = -1
    selected_attacker = Vector2i(-1, -1)
    board.clear_highlights()
    
    # Ejecutar
    CardSystem.play_card(TurnManager.current_player, card_idx)
    var adjacent := GameManager.get_adjacent_allies(attacker, TurnManager.current_player)
    
    # Animación
    if board.pawn_nodes.has(attacker):
        board.pawn_nodes[attacker].play_attack_anim(board.get_cell_center(target))
    
    attack_declared.emit(attacker, target)
    TurnManager.on_attack_declared(attacker, target, adjacent)
```

---

### 2.5 DefenseController

**Archivo**: `res://scripts/game/controllers/defense_controller.gd`

```gdscript
class_name DefenseController extends Node

## Controla la fase de defensa

signal defense_resolved(played: bool, attack_roll: int, defense_roll: int)

var board: Node2D
var hud: CanvasLayer

## Solicita al jugador defensor que elija si defiende
func request_defense(attacker: Vector2i, defender: Vector2i, attack_die: int) -> void:
    board.set_selected(attacker)
    board.highlight_attack_targets([defender])
    
    var defender_player := 3 - TurnManager.current_player
    var hand := CardSystem.get_hand(defender_player)
    
    # Buscar carta de defensa
    var defense_card_index := -1
    for i in hand.size():
        if hand[i] == CardType.Type.DEFENSE:
            defense_card_index = i
            break
    
    hud.show_defense_options(attack_die, defense_card_index >= 0)

## Maneja la elección del defensor
func handle_defense_choice(played: bool, card_index: int) -> void:
    hud.hide_defense_options()
    
    var defender_player := 3 - TurnManager.current_player
    var attack_die := TurnManager.pending_attack["die_sides"]
    
    # Atacante tira
    var attack_roll: int = await hud.request_roll(attack_die)
    
    # Defensor tira si jugó carta
    var defense_roll := 0
    var defense_die := 0
    if played:
        var defender_pos: Vector2i = TurnManager.pending_attack["defender_pos"]
        CardSystem.play_card(defender_player, card_index)
        
        defense_die = DiceRoller.get_die_sides(
            GameManager.get_adjacent_allies(defender_pos, defender_player)
        )
        defense_roll = await hud.request_roll(defense_die)
    
    # Resolver
    TurnManager.on_defense_resolved_with_rolls(played, attack_roll, defense_roll, defense_die)
    defense_resolved.emit(played, attack_roll, defense_roll)
```

---

### 2.6 Main.gd refactorizado

```gdscript
# res://scripts/game/main.gd
extends Node2D

## Nodo principal del juego — orquesta los controllers

@onready var board: Node2D = $Board
@onready var hud: CanvasLayer = $HUD

# Controllers
var music_ctrl: MusicController
var placement_ctrl: PlacementController
var movement_ctrl: MovementController
var attack_ctrl: AttackController
var defense_ctrl: DefenseController
var tutorial_ctrl: TutorialController

func _ready() -> void:
    _init_controllers()
    _connect_signals()
    music_ctrl.start_game_music()
    
    # Inicio del juego
    if GameConfig.game_mode == GameConfig.GameMode.TUTORIAL:
        tutorial_ctrl.start_tutorial()
    else:
        placement_ctrl.start_placement(1)

func _init_controllers() -> void:
    music_ctrl = MusicController.new()
    add_child(music_ctrl)
    
    placement_ctrl = PlacementController.new()
    placement_ctrl.board = board
    placement_ctrl.hud = hud
    add_child(placement_ctrl)
    
    movement_ctrl = MovementController.new()
    movement_ctrl.board = board
    add_child(movement_ctrl)
    
    attack_ctrl = AttackController.new()
    attack_ctrl.board = board
    add_child(attack_ctrl)
    
    defense_ctrl = DefenseController.new()
    defense_ctrl.board = board
    defense_ctrl.hud = hud
    add_child(defense_ctrl)
    
    if GameConfig.game_mode == GameConfig.GameMode.TUTORIAL:
        tutorial_ctrl = TutorialController.new()
        add_child(tutorial_ctrl)

func _connect_signals() -> void:
    # Señales del HUD
    hud.card_played_by_ui.connect(_on_card_played)
    hud.movement_done_requested.connect(movement_ctrl.end_movement)
    hud.defense_chosen.connect(defense_ctrl.handle_defense_choice)
    
    # Señales del board
    board.board_cell_tapped.connect(_on_board_cell_tapped)
    
    # Señales de TurnManager
    TurnManager.phase_changed.connect(_on_phase_changed)
    TurnManager.turn_started.connect(_on_turn_started)
    
    # Señales de GameManager
    GameManager.game_over.connect(_on_game_over)
    
    # Señales de controllers
    placement_ctrl.placement_complete.connect(_on_placement_complete)
    movement_ctrl.movement_complete.connect(_on_movement_complete)
    attack_ctrl.attack_declared.connect(_on_attack_declared)

func _on_board_cell_tapped(cell: Vector2i) -> void:
    match GameManager.state:
        GameManager.State.PLACEMENT_P1, GameManager.State.PLACEMENT_P2:
            placement_ctrl.handle_cell_tap(cell)
        GameManager.State.PLAYING:
            match TurnManager.phase:
                TurnManager.Phase.RESOLVE_MOVEMENT:
                    movement_ctrl.handle_cell_tap(cell)
                TurnManager.Phase.RESOLVE_ATTACK:
                    attack_ctrl.handle_cell_tap(cell)

func _on_phase_changed(phase: TurnManager.Phase) -> void:
    match phase:
        TurnManager.Phase.RESOLVE_MOVEMENT:
            var points: int = TurnManager.movement_points
            movement_ctrl.start_movement(points)
        TurnManager.Phase.RESOLVE_ATTACK:
            # Atacante selecciona objetivo
            pass
        TurnManager.Phase.RESOLVE_DEFENSE:
            var pending := TurnManager.pending_attack
            defense_ctrl.request_defense(
                pending["attacker_pos"],
                pending["defender_pos"],
                pending["die_sides"]
            )

func _on_game_over(winner: int) -> void:
    music_ctrl.play_win_music()
    hud.show_win_screen(winner)
```

**Resultado**: Main.gd pasa de 679 líneas a ~150 líneas.

---

## Fase 3: Abstraer NetworkManager (1 día)

### 3.1 GameAdapter interface

**Archivo**: `res://scripts/game/adapters/game_adapter.gd`

```gdscript
class_name GameAdapter extends Node

## Interface para adaptar diferentes modos de juego

## Retorna true si el jugador puede dar input
func can_player_input(player: int) -> bool:
    return false  # Virtual

## Juega una carta
func play_card(player: int, card_index: int) -> void:
    pass  # Virtual

## Mueve una pieza
func move_pawn(from_pos: Vector2i, to_pos: Vector2i) -> void:
    pass  # Virtual

## Declara un ataque
func declare_attack(attacker: Vector2i, defender: Vector2i, die_sides: int) -> void:
    pass  # Virtual

## Finaliza el turno
func end_turn() -> void:
    pass  # Virtual
```

---

### 3.2 LocalGameAdapter

**Archivo**: `res://scripts/game/adapters/local_game_adapter.gd`

```gdscript
class_name LocalGameAdapter extends GameAdapter

## Adapter para modo local (hot-seat)

func can_player_input(player: int) -> bool:
    return true  # Ambos jugadores locales

func play_card(player: int, card_index: int) -> void:
    CardSystem.play_card(player, card_index)

func move_pawn(from_pos: Vector2i, to_pos: Vector2i) -> void:
    GameManager.move_pawn(from_pos, to_pos)
    TurnManager.consume_movement_point()

func declare_attack(attacker: Vector2i, defender: Vector2i, die_sides: int) -> void:
    var adjacent := GameManager.get_adjacent_allies(attacker, TurnManager.current_player)
    TurnManager.on_attack_declared(attacker, defender, adjacent)

func end_turn() -> void:
    TurnManager.end_turn()
```

---

### 3.3 OnlineGameAdapter

**Archivo**: `res://scripts/game/adapters/online_game_adapter.gd`

```gdscript
class_name OnlineGameAdapter extends GameAdapter

## Adapter para modo online (multiplayer con relay)

func can_player_input(player: int) -> bool:
    return player == NetworkManager.my_player_slot

func play_card(player: int, card_index: int) -> void:
    if player != NetworkManager.my_player_slot:
        push_error("Cannot play card for remote player")
        return
    
    NetworkManager.play_card(card_index)

func move_pawn(from_pos: Vector2i, to_pos: Vector2i) -> void:
    NetworkManager.move_pawn(from_pos, to_pos)

func declare_attack(attacker: Vector2i, defender: Vector2i, die_sides: int) -> void:
    NetworkManager.declare_attack(attacker, defender, die_sides)

func end_turn() -> void:
    NetworkManager.end_turn()
```

---

### 3.4 Uso en Main.gd

```gdscript
var game_adapter: GameAdapter

func _init_controllers() -> void:
    # Crear adapter según modo de juego
    if NetworkManager.is_online:
        game_adapter = OnlineGameAdapter.new()
    else:
        game_adapter = LocalGameAdapter.new()
    add_child(game_adapter)
    
    # Pasar adapter a controllers que lo necesiten
    movement_ctrl.game_adapter = game_adapter
    attack_ctrl.game_adapter = game_adapter
    # etc...
```

**Beneficio**: Elimina todos los `if NetworkManager.is_online` del código.

---

## Fase 4: Extraer configuración (medio día)

### 4.1 BoardConfig

**Archivo**: `res://scripts/config/board_config.gd`

```gdscript
class_name BoardConfig extends Resource

## Configuración del tablero

@export var width: int = 6
@export var height: int = 6
@export var cell_size: int = 81

## Retorna true si la posición está dentro de los límites
func in_bounds(pos: Vector2i) -> bool:
    return pos.x >= 0 and pos.x < width and pos.y >= 0 and pos.y < height

## Retorna el centro de una celda en coordenadas de mundo
func get_cell_center(pos: Vector2i) -> Vector2:
    return Vector2(
        pos.x * cell_size + cell_size * 0.5,
        pos.y * cell_size + cell_size * 0.5
    )
```

---

### 4.2 BoardTheme

**Archivo**: `res://scripts/config/board_theme.gd`

```gdscript
class_name BoardTheme extends Resource

## Tema visual del tablero

@export var color_light: Color = Color("#F0D9B5")
@export var color_dark: Color = Color("#B58863")
@export var color_move_highlight: Color = Color(1.0, 1.0, 0.0, 0.35)
@export var color_attack_highlight: Color = Color(1.0, 0.2, 0.2, 0.45)
@export var color_selected: Color = Color(1.0, 1.0, 1.0, 0.35)
@export var color_placement_zone: Color = Color(1.0, 1.0, 0.0, 0.25)

@export var board_texture: Texture2D
```

Uso:

```gdscript
# board.gd
@export var config: BoardConfig
@export var theme: BoardTheme

func _draw() -> void:
    for row in config.height:
        for col in config.width:
            var rect := Rect2(col * config.cell_size, row * config.cell_size, 
                             config.cell_size, config.cell_size)
            var color := theme.color_light if (col + row) % 2 == 0 else theme.color_dark
            draw_rect(rect, color)
```

---

## Fase 5: Testing (2 días)

### 5.1 Setup GUT (Godot Unit Test)

```bash
# Instalar GUT desde AssetLib o manual
# https://github.com/bitwes/Gut
```

### 5.2 Tests básicos

**Archivo**: `res://tests/unit/test_card_system.gd`

```gdscript
extends GutTest

func before_each():
    CardSystem.setup()

func test_deck_has_30_cards():
    var total = CardSystem.draw_pile.size() + \
                CardSystem.hand_p1.size() + \
                CardSystem.hand_p2.size()
    assert_eq(total, 30, "Deck should have 30 cards total")

func test_each_player_starts_with_4_cards():
    assert_eq(CardSystem.hand_p1.size(), 4)
    assert_eq(CardSystem.hand_p2.size(), 4)

func test_draw_card_increases_hand_size():
    var initial_size = CardSystem.hand_p1.size()
    CardSystem.draw_card(1)
    assert_eq(CardSystem.hand_p1.size(), initial_size + 1)

func test_reshuffle_when_draw_pile_empty():
    # Forzar draw pile vacío
    CardSystem.draw_pile.clear()
    CardSystem.discard_pile = [CardType.Type.MOVEMENT, CardType.Type.ATTACK]
    
    CardSystem.draw_card(1)
    
    # Discard pile debe estar vacío después de reshuffle
    assert_eq(CardSystem.discard_pile.size(), 0)
    # Draw pile debe tener cartas
    assert_gt(CardSystem.draw_pile.size(), 0)
```

---

**Archivo**: `res://tests/unit/test_game_manager.gd`

```gdscript
extends GutTest

func before_each():
    GameManager.reset()

func test_adjacent_allies_counts_correctly():
    GameManager.board_state[Vector2i(2, 2)] = 1
    GameManager.board_state[Vector2i(2, 3)] = 1
    GameManager.board_state[Vector2i(3, 2)] = 1
    
    var count = GameManager.get_adjacent_allies(Vector2i(2, 2), 1)
    assert_eq(count, 2, "Should count 2 adjacent allies")

func test_valid_moves_excludes_occupied_cells():
    GameManager.board_state[Vector2i(2, 2)] = 1
    GameManager.board_state[Vector2i(2, 3)] = 2
    
    var moves = GameManager.get_valid_moves(Vector2i(2, 2))
    assert_does_not_have(moves, Vector2i(2, 3), "Occupied cell should not be valid move")

func test_pawn_removal_triggers_signal():
    GameManager.board_state[Vector2i(3, 3)] = 2
    GameManager.pawn_count[2] = 1
    
    watch_signals(GameManager)
    GameManager.remove_pawn_at(Vector2i(3, 3))
    
    assert_signal_emitted(GameManager, "pawn_removed")
```

---

## Resumen de la refactorización

| Fase | Tiempo estimado | Archivos afectados | Beneficio principal |
|------|-----------------|-------------------|---------------------|
| 1. Componentes UI | 1-2 días | hud.gd → 5 archivos | HUD más mantenible |
| 2. Controllers | 2-3 días | main.gd → 6 archivos | Main más simple |
| 3. GameAdapter | 1 día | main.gd, hud.gd | Desacoplamiento de red |
| 4. Config resources | 0.5 días | board.gd, game_manager.gd | Configurabilidad |
| 5. Testing | 2 días | Nuevos archivos | Prevenir regresiones |

**Total**: 6-8 días de trabajo

---

## Checklist de migración

### Fase 1: UI Components
- [ ] Extraer DiceNode a archivo separado
- [ ] Extraer HandPanel
- [ ] Extraer InfoPanel
- [ ] Extraer HistoryPanel
- [ ] Refactorizar HUD.gd para usar componentes
- [ ] Verificar que UI funciona igual que antes

### Fase 2: Controllers
- [ ] Crear MusicController
- [ ] Crear PlacementController
- [ ] Crear MovementController
- [ ] Crear AttackController
- [ ] Crear DefenseController
- [ ] Refactorizar Main.gd para usar controllers
- [ ] Verificar que gameplay funciona igual

### Fase 3: Network Abstraction
- [ ] Crear GameAdapter interface
- [ ] Crear LocalGameAdapter
- [ ] Crear OnlineGameAdapter
- [ ] Reemplazar checks de NetworkManager.is_online
- [ ] Verificar modo local y online

### Fase 4: Configuration
- [ ] Crear BoardConfig resource
- [ ] Crear BoardTheme resource
- [ ] Migrar constantes hardcodeadas
- [ ] Crear archivos .tres con configuración

### Fase 5: Testing
- [ ] Instalar GUT
- [ ] Escribir tests para CardSystem
- [ ] Escribir tests para GameManager
- [ ] Escribir tests para DiceRoller
- [ ] Configurar CI para auto-tests

---

## Próximos pasos

1. **Empezar con Fase 1**: Es la más aislada y de menor riesgo
2. **Hacer commits pequeños**: Cada componente extraído = 1 commit
3. **Testear después de cada cambio**: Asegurar que nada se rompe
4. **Documentar durante la refactorización**: Añadir doc comments a cada clase nueva

El resultado final será un codebase mucho más mantenible, testeable y fácil de extender para futuras features.
