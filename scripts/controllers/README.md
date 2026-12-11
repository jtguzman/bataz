# Controllers - Bataz

Esta carpeta contiene los **controllers** del juego, módulos que encapsulan la lógica de juego siguiendo el patrón **Single Responsibility Principle**.

---

## 📋 Controllers Disponibles

### 1. MusicController
**Archivo**: `music_controller.gd` (165 líneas)

**Responsabilidad**: Sistema de música con crossfade automático.

**Características**:
- Reproduce 4 tracks de juego con selección aleatoria sin repeticiones
- Crossfade automático entre tracks (5 segundos antes del fin)
- Track especial de victoria
- Sistema de dos AudioStreamPlayers para transiciones suaves

**API Pública**:
```gdscript
var music := MusicController.new()
add_child(music)

music.start_game_music()  # Inicia música del juego
music.play_win_track()    # Reproduce track de victoria
music.stop()              # Detiene toda la música
```

**Cuándo usar**: Siempre activo desde `Main._ready()`. No necesitas interactuar con él manualmente.

---

### 2. PlacementController
**Archivo**: `placement_controller.gd` (160 líneas)

**Responsabilidad**: Maneja la fase de placement (colocación inicial de 6 pawns por jugador).

**Características**:
- Valida zona de placement (filas 0-1 para P2, 6-7 para P1)
- Añade/quita pawns con click
- Soporte para online y hot-seat
- Confirma placement y avanza estado del juego

**API Pública**:
```gdscript
var placement := PlacementController.new()
placement.setup(board, hud)
add_child(placement)

# Conectar a señales
GameManager.placement_started.connect(placement.start_placement)
hud.placement_confirmed.connect(placement.confirm_placement)

# Usar en respuesta a board clicks
placement.handle_cell_tap(Vector2i(2, 0), 1)  # Player 1 coloca en (2,0)
```

**Cuándo usar**: Fase de placement al inicio del juego. Automático vía signals.

---

### 3. MovementController
**Archivo**: `movement_controller.gd` (130 líneas)

**Responsabilidad**: Maneja movimiento de pawns.

**Características**:
- Selección de pawn y destinos válidos
- Validación de movimientos según puntos disponibles
- Auto-termina cuando se agotan puntos
- Tracking de tutorial (opcional)
- Lógica diferente para online/hot-seat

**API Pública**:
```gdscript
var movement := MovementController.new()
movement.setup(board, tutorial_overlay)  # tutorial_overlay puede ser null
add_child(movement)

# En respuesta a board clicks durante RESOLVE_MOVEMENT
movement.handle_cell_tap(Vector2i(3, 4))

# Cuando el jugador presiona "Done"
movement.finish_movement()

# Al cambiar de fase
movement.reset()
```

**Cuándo usar**: Durante `TurnManager.Phase.RESOLVE_MOVEMENT`. Automático vía Main.

---

### 4. AttackController
**Archivo**: `attack_controller.gd` (248 líneas)

**Responsabilidad**: Maneja ataques con carta o directos.

**Características**:
- Selección de atacante y objetivo
- Validación de targets adyacentes
- Animaciones de ataque
- Coordina con NetworkManager en modo online
- Tracking de stats vía signal

**API Pública**:
```gdscript
var attack := AttackController.new()
attack.setup(board, hud, tutorial_overlay)
add_child(attack)

# Cuando el jugador selecciona carta de ataque
attack.on_attack_card_pending(1, 2)  # Player 1, card index 2

# Si cancela la selección
attack.on_attack_card_cancelled()

# Durante PLAY_CARD con carta de ataque pendiente
attack.handle_attack_card_tap(Vector2i(3, 4))

# Durante RESOLVE_ATTACK (ataque directo sin carta)
attack.handle_attack_tap(Vector2i(2, 3))

# Durante RESOLVE_DEFENSE (resaltar ataque pendiente)
attack.highlight_pending_attack(attacker_pos, defender_pos)

# Al cambiar de fase
attack.reset()

# Stats tracking
attack.attack_executed.connect(func(ap, dp):
    print("Attack from ", ap, " to ", dp)
)
```

**Cuándo usar**: 
- `TurnManager.Phase.PLAY_CARD` con carta de ataque
- `TurnManager.Phase.RESOLVE_ATTACK` para ataques directos
- `TurnManager.Phase.RESOLVE_DEFENSE` para visualización

---

### 5. DefenseController
**Archivo**: `defense_controller.gd` (153 líneas)

**Responsabilidad**: Maneja respuesta defensiva y resolución de ataques.

**Características**:
- Respuesta del defensor (jugar carta o pasar)
- Coordina rolls de dados en modo online
- Rolls locales en modo hot-seat
- Animación de defensa

**API Pública**:
```gdscript
var defense := DefenseController.new()
defense.setup(board, hud, tutorial_overlay)
add_child(defense)

# Cuando el defensor elige jugar defensa o pasar
await defense.handle_defense_choice(true, 2)  # Played defense, card index 2

# Online: callbacks de NetworkManager
# (Como atacante) Recibo respuesta del defensor
defense.handle_defense_response_received(true, 2)

# (Como defensor) Recibo roll del atacante
defense.handle_attack_roll_received(7, 8)  # atk_roll=7, die_sides=8

# (Como atacante) Recibo roll del defensor
defense.handle_defense_roll_received(5, 6)  # def_roll=5, die_sides=6
```

**Cuándo usar**: Durante `TurnManager.Phase.RESOLVE_DEFENSE`. Automático vía Main y NetworkManager.

---

## 🎯 Flujo de Uso en Main.gd

```gdscript
# En _ready()
_music_controller = MusicController.new()
add_child(_music_controller)
_music_controller.start_game_music()

_placement_controller = PlacementController.new()
_placement_controller.setup(board, hud)
add_child(_placement_controller)

_movement_controller = MovementController.new()
_movement_controller.setup(board, _tutorial_overlay)
add_child(_movement_controller)

_attack_controller = AttackController.new()
_attack_controller.setup(board, hud, _tutorial_overlay)
add_child(_attack_controller)

_defense_controller = DefenseController.new()
_defense_controller.setup(board, hud, _tutorial_overlay)
add_child(_defense_controller)

# Conectar señales
hud.movement_done_requested.connect(func(): _movement_controller.finish_movement())
hud.attack_card_pending.connect(_attack_controller.on_attack_card_pending)
hud.defense_chosen.connect(_defense_controller.handle_defense_choice)
GameManager.placement_started.connect(_placement_controller.start_placement)

# En _on_board_cell_tapped()
match GameManager.state:
    GameManager.State.PLACEMENT_P1:
        _placement_controller.handle_cell_tap(cell, 1)
    GameManager.State.PLAYING:
        match TurnManager.phase:
            TurnManager.Phase.RESOLVE_MOVEMENT:
                _movement_controller.handle_cell_tap(cell)
            TurnManager.Phase.RESOLVE_ATTACK:
                _attack_controller.handle_attack_tap(cell)

# En _on_phase_changed()
_movement_controller.reset()
_attack_controller.reset()
```

---

## 📐 Patrones de Diseño

### 1. Single Responsibility Principle
Cada controller tiene una única responsabilidad:
- MusicController: solo música
- PlacementController: solo placement
- MovementController: solo movimiento
- AttackController: solo ataques
- DefenseController: solo defensa

### 2. Dependency Injection
Controllers reciben referencias vía `setup()`:
```gdscript
func setup(board: Node2D, hud: CanvasLayer, tutorial: CanvasLayer = null)
```

Esto facilita:
- Testing (puedes pasar mocks)
- Reutilización (no dependen de autoloads específicos)
- Configuración flexible

### 3. Command Pattern (implícito)
Cada controller expone una API clara con comandos:
```gdscript
# Comandos
handle_cell_tap(cell)
finish_movement()
reset()

# Queries
has_pending_attack_card() -> bool
get_active_attacker_pos() -> Vector2i
```

### 4. Signal-based Communication
Controllers emiten signals para eventos importantes:
```gdscript
signal attack_executed(attacker_pos, defender_pos)

# Main.gd puede suscribirse
_attack_controller.attack_executed.connect(_on_attack_for_stats)
```

---

## 🧪 Testing

La arquitectura facilita testing unitario:

```gdscript
# test_movement_controller.gd
extends GutTest

func test_movement_selects_pawn():
    var controller := MovementController.new()
    var mock_board := MockBoard.new()
    controller.setup(mock_board, null)
    
    # Simular que hay un pawn del equipo en (2,3)
    GameManager.board_state[Vector2i(2,3)] = 1
    TurnManager.current_player = 1
    
    # Click en la celda
    controller.handle_cell_tap(Vector2i(2, 3))
    
    # Verificar que se seleccionó
    assert_called(mock_board, "set_selected", [Vector2i(2, 3)])
    assert_called(mock_board, "highlight_moves")

func test_movement_validates_team():
    var controller := MovementController.new()
    var mock_board := MockBoard.new()
    controller.setup(mock_board, null)
    
    # Simular que hay un pawn del equipo enemigo en (2,3)
    GameManager.board_state[Vector2i(2,3)] = 2
    TurnManager.current_player = 1
    
    # Click en la celda
    controller.handle_cell_tap(Vector2i(2, 3))
    
    # Verificar que NO se seleccionó
    assert_not_called(mock_board, "set_selected")
```

---

## 📚 Recursos Adicionales

- **Arquitectura**: `docs/development/architecture.md`
- **Resumen de Refactoring**: `docs/development/REFACTORING_SUMMARY.md`
- **Developer Guide**: `docs/development/DEVELOPER_GUIDE.md`
- **Código Original**: Main.gd antes tenía 679 líneas, ahora 375 (-44.8%)

---

## 🔄 Lifecycle de Controllers

```
Main._ready()
    ├── Instanciar controllers
    ├── Llamar a setup()
    ├── Conectar señales
    └── add_child()

Durante el juego:
    ├── Recibir eventos vía funciones públicas
    ├── Validar input (_can_player_input)
    ├── Ejecutar lógica
    ├── Llamar a Board/HUD
    ├── Emitir signals (opcional)
    └── Retornar

Al cambiar fase:
    └── reset() para limpiar estado

Main._exit_tree()
    └── Cleanup automático (Node lifecycle)
```

---

## ✅ Checklist para Añadir Nuevo Controller

Si necesitas añadir un nuevo controller:

1. **Crear archivo** en `scripts/controllers/nuevo_controller.gd`
2. **Extender Node**: `class_name NuevoController extends Node`
3. **Documentar**: Añadir doc comments al inicio
4. **Setup**: Función `setup()` para recibir dependencias
5. **API pública**: Funciones que Main.gd llamará
6. **Reset**: Función `reset()` para limpiar estado
7. **Signals**: Emitir signals para eventos importantes
8. **Importar en Main.gd**: `const NuevoController = preload(...)`
9. **Instanciar en Main._ready()**: `_nuevo = NuevoController.new()`
10. **Conectar señales** según necesites
11. **Documentar en architecture.md**

---

**Todos los controllers están documentados, testeables y listos para usar.**
