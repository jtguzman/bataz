# Code Review Completo - Bataz

**Fecha**: 2026-04-16  
**Revisor**: Claude Code  
**Objetivo**: Identificar mejoras de arquitectura, refactorización y oportunidades de componentización

---

## Resumen Ejecutivo

El proyecto Bataz está bien estructurado con separación clara de responsabilidades. Sin embargo, hay oportunidades significativas para:
- Reducir el acoplamiento entre sistemas
- Extraer lógica duplicada en componentes reutilizables
- Mejorar la testabilidad mediante inyección de dependencias
- Documentar mejor el flujo de datos y señales

**Nivel de calidad actual**: 7/10  
**Nivel objetivo**: 9/10

---

## 1. Arquitectura General

### ✅ Fortalezas

1. **Separación de capas clara**:
   - `GameManager`: Estado del tablero
   - `TurnManager`: Lógica de turnos y fases
   - `CardSystem`: Sistema de cartas
   - `Board`: Presentación visual

2. **Uso de señales (signals)**: Comunicación desacoplada entre sistemas

3. **Autoloads apropiados**: GameManager, TurnManager, CardSystem como singletons globales

### ⚠️ Áreas de mejora

1. **Main.gd es demasiado grande** (679 líneas):
   - Mezcla lógica de UI, red, tutorial, música, estadísticas
   - Múltiples responsabilidades en un solo archivo
   - Difícil de mantener y testear

2. **HUD.gd es excesivamente complejo** (1008 líneas):
   - Clase interna `DiceNode` debería ser archivo separado
   - Maneja placement, cards, dice, defense, history, waiting overlay
   - Demasiadas responsabilidades

3. **Acoplamiento fuerte con NetworkManager**:
   - Múltiples `if NetworkManager.is_online` en todos los archivos
   - Dificulta testing y añadir nuevos modos de juego

---

## 2. GameManager (game_manager.gd)

### ✅ Fortalezas
- Responsabilidad clara: gestión del estado del tablero
- API limpia para consultas (get_team_at, is_occupied, etc.)

### ⚠️ Issues

**1. Lógica de validación duplicada**
```gdscript
func _in_bounds(pos: Vector2i) -> bool:
    return pos.x >= 0 and pos.x < 6 and pos.y >= 0 and pos.y < 6
```
- Tamaño del tablero hardcodeado (6x6)
- Debería ser configurable

**2. Mezcla de lógica de placement y gameplay**
```gdscript
var placement_p1: Dictionary = {}
var placement_p2: Dictionary = {}
```
- El placement debería ser un sistema separado

**3. Falta validación de entrada**
```gdscript
func move_pawn(from_pos: Vector2i, to_pos: Vector2i) -> void:
    if not board_state.has(from_pos):
        push_error("[GameManager] move_pawn: No pawn at %s" % str(from_pos))
        return
```
- No valida si `to_pos` es válido o está ocupado

### 🔧 Refactorización sugerida

```gdscript
# Extraer configuración del tablero
class BoardConfig:
    var width: int = 6
    var height: int = 6
    
    func in_bounds(pos: Vector2i) -> bool:
        return pos.x >= 0 and pos.x < width and pos.y >= 0 and pos.y < height

# Extraer PlacementManager
class PlacementManager:
    var placement_p1: Dictionary = {}
    var placement_p2: Dictionary = {}
    
    func place_pawn(player: int, pos: Vector2i, zone: Array[Vector2i]) -> bool:
        # Lógica de placement aislada
```

---

## 3. TurnManager (turn_manager.gd)

### ✅ Fortalezas
- FSM (Finite State Machine) clara con enum Phase
- Separación de responsabilidades por fase

### ⚠️ Issues

**1. Lógica de dados mezclada**
```gdscript
var fixed_attack_roll: int = -1  # -1 = normal roll, else use this value
var fixed_defense_roll: int = -1
```
- Modo tutorial inyecta lógica en el manager principal
- Debería usar strategy pattern

**2. Dos métodos para resolver ataque**
```gdscript
func on_defense_resolved(...)
func on_defense_resolved_with_rolls(...)
```
- Duplicación de lógica
- Confuso para nuevos desarrolladores

**3. No valida transiciones de estado**
```gdscript
func set_phase_direct(new_phase: Phase) -> void:
    phase = new_phase
    phase_changed.emit(phase)
```
- Permite transiciones inválidas

### 🔧 Refactorización sugerida

```gdscript
# Strategy para dice rolling
class DiceStrategy:
    func roll_attack(die_sides: int) -> int:
        return DiceRoller.roll(die_sides)
    
    func roll_defense(die_sides: int) -> int:
        return DiceRoller.roll(die_sides)

class TutorialDiceStrategy extends DiceStrategy:
    var fixed_attack: int = -1
    var fixed_defense: int = -1
    
    func roll_attack(die_sides: int) -> int:
        return fixed_attack if fixed_attack >= 0 else super.roll_attack(die_sides)

# State machine con validación
var valid_transitions: Dictionary = {
    Phase.PLAY_CARD: [Phase.RESOLVE_MOVEMENT, Phase.RESOLVE_ATTACK, Phase.END],
    Phase.RESOLVE_MOVEMENT: [Phase.END],
    # etc...
}
```

---

## 4. Board (board.gd)

### ✅ Fortalezas
- Separación clara entre datos (GameManager) y vista (Board)
- Animaciones suaves de pawns

### ⚠️ Issues

**1. Constantes hardcodeadas**
```gdscript
const CELL_SIZE := 81
const COLOR_LIGHT := Color("#F0D9B5")
```
- Dificulta cambiar el tema visual
- Deberían estar en un Theme resource

**2. Lógica de input mezclada con rendering**
```gdscript
func _input(event: InputEvent) -> void:
    # 20 líneas de lógica de tap
```
- Debería estar en un InputHandler separado

**3. Método render_placement duplica lógica**
```gdscript
func render_placement(placement_dict: Dictionary, team: int) -> void:
    # Lógica similar a _on_game_started pero para placement
```

### 🔧 Refactorización sugerida

```gdscript
# Extraer configuración visual
class BoardTheme extends Resource:
    @export var cell_size: int = 81
    @export var color_light: Color = Color("#F0D9B5")
    @export var color_dark: Color = Color("#B58863")
    @export var color_move_highlight: Color = Color(1.0, 1.0, 0.0, 0.35)

# Extraer input handling
class BoardInputHandler:
    signal cell_tapped(cell: Vector2i)
    
    func process_input(event: InputEvent, board_transform: Transform2D) -> void:
        # Lógica de detección de tap
```

---

## 5. CardSystem (card_system.gd)

### ✅ Fortalezas
- Lógica de deck bien encapsulada
- Auto-reshuffle cuando el draw pile se agota

### ⚠️ Issues

**1. Métodos _get_hand y get_hand confusos**
```gdscript
func _get_hand(player: int) -> Array[CardType.Type]:
    var source: Array[CardType.Type] = hand_p1 if player == 1 else hand_p2
    return source.duplicate()

func get_hand(player: int) -> Array:
    return _get_hand(player).duplicate()  # Duplicate twice!
```
- Duplicación innecesaria

**2. No usa clases para representar cartas**
```gdscript
var hand_p1: Array[CardType.Type] = []
```
- Solo guarda el tipo, sin instancias
- Dificulta añadir propiedades a cartas (ej: cartas únicas, upgrades)

**3. Falta encapsulación de manos**
```gdscript
func _set_hand(player: int, hand: Array[CardType.Type]) -> void:
    if player == 1:
        hand_p1 = hand
    else:
        hand_p2 = hand
```
- Código duplicado, debería usar Dictionary

### 🔧 Refactorización sugerida

```gdscript
# Clase Card para futuras extensiones
class Card:
    var type: CardType.Type
    var id: int  # Único para tracking
    var is_upgraded: bool = false

# Encapsular manos
var hands: Dictionary = {1: [], 2: []}

func get_hand(player: int) -> Array[Card]:
    return hands.get(player, []).duplicate()

func _set_hand(player: int, hand: Array[Card]) -> void:
    hands[player] = hand
```

---

## 6. Main.gd - El problema más grande

### ⚠️ Issues críticos

**1. God Object** - 679 líneas con múltiples responsabilidades:
- Música (100 líneas)
- Tutorial (40 líneas)
- Placement (30 líneas)
- Movement (30 líneas)
- Attack (70 líneas)
- Defense (40 líneas)
- Online sync (100 líneas)
- Estadísticas (40 líneas)

**2. Callbacks profundamente anidados**
```gdscript
func _on_card_played_by_ui(player: int, card_index: int) -> void:
    if type == CardType.Type.MOVEMENT:
        var roll: int = await hud.request_roll(4, true)
        if roll == -1:
            return
        # Más lógica aquí
```
- Difícil de seguir el flujo
- Difícil de testear

**3. Estados implícitos**
```gdscript
var _move_selected: Vector2i = Vector2i(-1, -1)
var _attack_selected: Vector2i = Vector2i(-1, -1)
var _pending_attack_card_index: int = -1
```
- Estado distribuido en múltiples variables
- No hay validación de transiciones

### 🔧 Refactorización sugerida - Sistema de Controllers

```gdscript
# Crear controllers especializados

class MusicController:
    func start_game_music() -> void
    func crossfade_to_next() -> void
    func play_win_music() -> void

class PlacementController:
    func start_placement(player: int) -> void
    func handle_cell_tap(cell: Vector2i) -> void
    func confirm_placement() -> void

class MovementController:
    var selected_pawn: Vector2i = Vector2i(-1, -1)
    var remaining_points: int = 0
    
    func start_movement(points: int) -> void
    func handle_cell_tap(cell: Vector2i) -> void
    func end_movement() -> void

class AttackController:
    var selected_attacker: Vector2i = Vector2i(-1, -1)
    var pending_card_index: int = -1
    
    func start_attack_selection(card_index: int) -> void
    func handle_cell_tap(cell: Vector2i) -> void
    func execute_attack(target: Vector2i) -> void

class DefenseController:
    func request_defense(attacker: Vector2i, defender: Vector2i) -> void
    func handle_defense_choice(played: bool, card_index: int) -> void

# Main.gd se reduce a:
class Main:
    var music_ctrl: MusicController
    var placement_ctrl: PlacementController
    var movement_ctrl: MovementController
    var attack_ctrl: AttackController
    var defense_ctrl: DefenseController
    
    func _ready() -> void:
        _init_controllers()
        _connect_signals()
```

---

## 7. HUD.gd - Segundo problema más grande

### ⚠️ Issues

**1. Clase interna DiceNode (104 líneas)**
- Debería ser archivo separado `dice_node.gd`

**2. Múltiples paneles sin estructura clara**
```gdscript
var _cards_panel: PanelContainer
var _info_panel: PanelContainer
var _history_scroll: ScrollContainer
var _waiting_overlay: PanelContainer
var _roll_panel: PanelContainer
```
- Cada panel debería ser su propio script

**3. Lógica de double-tap mezclada con UI**
```gdscript
var _last_tapped_hand_idx: int = -1
var _last_tap_time: float = -1.0
const DOUBLE_TAP_SEC := 0.4
```
- Debería estar en un InputGesture handler

### 🔧 Refactorización sugerida

```gdscript
# Extraer componentes UI

# res://scripts/ui/dice_node.gd
class_name DiceNode extends Control
    # Todo el código actual

# res://scripts/ui/panels/info_panel.gd
class_name InfoPanel extends PanelContainer
    func show_dice(die_label: String, result: int) -> void
    func show_message(msg: String) -> void

# res://scripts/ui/panels/history_panel.gd
class_name HistoryPanel extends PanelContainer
    func add_entry(player: int, card: int, detail: String) -> void

# res://scripts/ui/panels/hand_panel.gd
class_name HandPanel extends Control
    signal card_selected(index: int)
    
    func rebuild_hand(hand: Array) -> void
    func highlight_card(index: int) -> void

# res://scripts/ui/input/gesture_detector.gd
class GestureDetector:
    signal double_tap(index: int)
    
    func process_tap(index: int) -> void:
        # Lógica de detección de double tap
```

---

## 8. Pawn.gd

### ✅ Fortalezas
- Animaciones suaves y polish
- Estado claro (idle, moving, attacking, defending)

### ⚠️ Mejoras menores

**1. Hardcoded asset paths**
```gdscript
_tex_idle = load("res://assets/sprites/pawns/capybara_idle.png")
```
- Debería usar @export var para facilitar variantes

**2. Idle dance se reinicia en cada animación**
- Podría mejorarse el sistema de estados

### 🔧 Refactorización sugerida

```gdscript
# Usar state machine
enum State { IDLE, MOVING, ATTACKING, DEFENDING, DYING }

var current_state: State = State.IDLE

func change_state(new_state: State) -> void:
    _exit_state(current_state)
    current_state = new_state
    _enter_state(current_state)
```

---

## 9. NetworkManager - Acoplamiento global

### ⚠️ Problema principal

Todos los archivos tienen código como:
```gdscript
if NetworkManager.is_online:
    # código online
else:
    # código local
```

Esto aparece en:
- main.gd (15+ veces)
- hud.gd (10+ veces)
- board.gd (indirectamente)

### 🔧 Solución: Interface/Adapter pattern

```gdscript
# res://scripts/game/game_adapter.gd
class_name GameAdapter

func can_player_input(player: int) -> bool:
    pass  # Virtual

func play_card(player: int, card_index: int) -> void:
    pass  # Virtual

# res://scripts/game/local_game_adapter.gd
class LocalGameAdapter extends GameAdapter:
    func can_player_input(player: int) -> bool:
        return true  # Ambos jugadores locales
    
    func play_card(player: int, card_index: int) -> void:
        CardSystem.play_card(player, card_index)

# res://scripts/game/online_game_adapter.gd
class OnlineGameAdapter extends GameAdapter:
    func can_player_input(player: int) -> bool:
        return player == NetworkManager.my_player_slot
    
    func play_card(player: int, card_index: int) -> void:
        NetworkManager.play_card(card_index)

# Uso en main.gd
var game_adapter: GameAdapter

func _ready():
    if NetworkManager.is_online:
        game_adapter = OnlineGameAdapter.new()
    else:
        game_adapter = LocalGameAdapter.new()
```

---

## 10. Falta de testing

### ⚠️ Problema

No hay tests unitarios para:
- Lógica de cartas (draw, shuffle, discard)
- Reglas del juego (validación de movimientos)
- Cálculo de dados según aliados adyacentes
- Condiciones de victoria

### 🔧 Solución

```gdscript
# res://tests/test_card_system.gd
extends GutTest

func test_deck_has_30_cards():
    CardSystem.setup()
    var total = CardSystem.draw_pile.size() + \
                CardSystem.hand_p1.size() + \
                CardSystem.hand_p2.size()
    assert_eq(total, 30)

func test_reshuffle_when_draw_pile_empty():
    CardSystem.draw_pile.clear()
    CardSystem.discard_pile = [CardType.Type.MOVEMENT]
    CardSystem.draw_card(1)
    assert_eq(CardSystem.discard_pile.size(), 0)
```

---

## 11. Resumen de prioridades

### 🔴 Crítico (hacer primero)

1. **Dividir Main.gd en controllers** - Reducir complejidad
2. **Dividir HUD.gd en componentes** - Mejorar mantenibilidad
3. **Extraer DiceNode a archivo separado** - Reutilización
4. **Crear GameAdapter para abstraer NetworkManager** - Reducir acoplamiento

### 🟡 Importante (hacer después)

5. **Extraer BoardConfig** - Configuración centralizada
6. **Crear PlacementManager** - Separar fase de placement
7. **Unificar métodos de attack resolution** - Eliminar duplicación
8. **Añadir sistema de testing** - Prevenir regresiones

### 🟢 Mejoras opcionales

9. **Convertir cartas en objetos** - Extensibilidad futura
10. **Extraer BoardTheme resource** - Personalización visual
11. **State machine para Pawn** - Animaciones más robustas
12. **Validar transiciones de TurnManager** - Prevenir bugs

---

## 12. Métricas de código

| Archivo | Líneas | Complejidad | Responsabilidades | Objetivo |
|---------|--------|-------------|-------------------|----------|
| main.gd | 679 | ALTA | 8+ | <200 (dividir) |
| hud.gd | 1008 | MUY ALTA | 10+ | <300 (dividir) |
| board.gd | 195 | MEDIA | 3 | <150 (extraer input) |
| game_manager.gd | 176 | MEDIA | 3 | <100 (extraer placement) |
| turn_manager.gd | 137 | MEDIA | 2 | OK (unificar métodos) |
| card_system.gd | 115 | BAJA | 1 | OK (pequeñas mejoras) |
| pawn.gd | 130 | BAJA | 1 | OK |

---

## 13. Conclusiones

El código de Bataz es funcional y bien estructurado para un proyecto en desarrollo temprano, pero ha alcanzado un punto donde la refactorización aportará beneficios significativos:

✅ **Lo que está bien**:
- Separación de sistemas (GameManager, TurnManager, CardSystem)
- Uso de señales para desacoplamiento
- Animaciones pulidas
- Código funcional sin bugs críticos

⚠️ **Lo que necesita mejora**:
- Main.gd y HUD.gd son god objects
- Acoplamiento fuerte con NetworkManager
- Falta de testing
- Lógica duplicada en varios lugares
- Falta documentación inline

🎯 **Siguiente paso**: Crear plan de refactorización incremental que permita mejorar el código sin romper funcionalidad existente.
