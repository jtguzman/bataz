# UI Components - Bataz

Esta carpeta contiene los **componentes UI** del juego, módulos visuales reutilizables que siguen el patrón **Component Pattern**.

---

## 📋 Componentes Disponibles

### 1. DiceNode
**Archivo**: `dice_node.gd` (176 líneas)  
**Tipo**: `Control`

**Responsabilidad**: Componente visual de dado con animación.

**Características**:
- Soporta d4, d6, d8, d10, d12, d20
- Formas geométricas distintas para cada tipo
- Colores distintivos (d4=verde, d6=azul, d8=púrpura, d10=naranja, d20=amarillo)
- Animación de roll: rotación 360° + escala con bounce elástico
- 3 fases de animación: rotación, pop, bounce

**API Pública**:
```gdscript
var dice := DiceNode.new()
dice.custom_minimum_size = Vector2(80, 80)
add_child(dice)

dice.setup(6)  # Configurar como d6 (azul, cuadrado)
await dice.play_animation(4)  # Animar y mostrar resultado 4
```

**Cuándo usar**: 
- En HUD para el panel de roll modal
- En cualquier UI que necesite mostrar dados (ej: tutorials, visualización de historia)

**Configuración de dados**:
| Lados | Color | Forma |
|-------|-------|-------|
| d4 | Verde | Triángulo |
| d6 | Azul | Cuadrado |
| d8 | Púrpura | Rombo |
| d10 | Naranja | Pentágono |
| d20 | Amarillo | Hexágono |

---

### 2. HandPanel
**Archivo**: `hand_panel.gd` (251 líneas)  
**Tipo**: `Control`

**Responsabilidad**: Panel de cartas en mano con agrupación por tipo.

**Características**:
- Agrupa cartas por tipo (Movement, Attack, Defense)
- Stacking visual con offset de 7px
- Badge de conteo para múltiples cartas del mismo tipo
- 3 modos visuales:
  - **Normal**: Todas las cartas con opacidad 100%
  - **Selección**: Cartas del tipo seleccionado con glow amarillo, otras al 35%
  - **Descarte**: Cartas seleccionadas con tint rojo

**API Pública**:
```gdscript
var hand := HandPanel.new()
hand.position = Vector2(12, 20)
add_child(hand)

# Reconstruir mano (ej: 2 Movement, 1 Attack, 1 Defense)
var cards := [CardType.Type.MOVEMENT, CardType.Type.MOVEMENT, 
              CardType.Type.ATTACK, CardType.Type.DEFENSE]
hand.rebuild_hand(cards)

# Resaltar cartas de un tipo (para selección de carta de ataque)
hand.highlight_cards_of_type(CardType.Type.ATTACK)

# Marcar cartas para descarte (indices en la mano)
hand.set_discard_selection([0, 2])  # Descartar cartas 0 y 2

# Limpiar selección
hand.clear_selection()

# Conectar señal de tap
hand.card_tapped.connect(func(hand_idx: int, card_type: CardType.Type):
    print("Tapped card ", hand_idx, " of type ", card_type)
)
```

**Señales**:
```gdscript
signal card_tapped(hand_index: int, card_type: CardType.Type)
```

**Cuándo usar**: En HUD para mostrar la mano del jugador activo (izquierda del board).

**Constantes**:
- `CARD_W = 110.0` - Ancho de carta
- `CARD_H = 154.0` - Alto de carta
- `STACK_OFFSET = 7.0` - Offset entre cartas apiladas
- `CARD_GROUP_GAP = 12.0` - Gap entre grupos de tipos

---

### 3. InfoPanel
**Archivo**: `info_panel.gd` (181 líneas)  
**Tipo**: `PanelContainer`

**Responsabilidad**: Panel de información (derecha inferior) para dados, mensajes y UI de defensa.

**Características**:
- Muestra resultados de dados con auto-limpieza (1.5-2.0s)
- Muestra mensajes temporales al jugador
- UI de solicitud de defensa (botones Play Defense / Pass)
- Auto-limpieza con sistema de generaciones (evita conflictos)

**API Pública**:
```gdscript
var info := InfoPanel.new()
info.position = Vector2(910, 480)
info.size = Vector2(242, 168)
add_child(info)

# Mostrar resultado de dado (auto-limpia en 1.5s)
info.show_dice("1d6", 4)

# Mostrar mensaje temporal (auto-limpia en 2.0s)
info.show_message("No pawns adjacent to enemies")

# Mostrar resultado de ataque completo
info.show_attack_result(
    7,      # attack_roll
    5,      # defense_roll
    true,   # pawn_survives
    8,      # attack_die_sides
    6       # defense_die_sides
)

# Mostrar UI de defensa
info.show_defense_request(
    2,      # defender player
    8,      # attack die sides
    true    # has defense card
)

# Ocultar UI de defensa
info.hide_defense_request()

# Limpiar todo
info.clear()

# Conectar señales
info.defense_play_requested.connect(_on_defense_play)
info.defense_pass_requested.connect(_on_defense_pass)
```

**Señales**:
```gdscript
signal defense_play_requested()
signal defense_pass_requested()
```

**Cuándo usar**: En HUD como panel de información principal (derecha inferior).

---

### 4. HistoryPanel
**Archivo**: `history_panel.gd` (160 líneas)  
**Tipo**: `PanelContainer`

**Responsabilidad**: Panel de historial (columna derecha superior) con log de acciones.

**Características**:
- Muestra historial de cartas jugadas y resultados
- Auto-scroll al final cuando se añaden entradas
- Tracking de historia pendiente (se completa al final del turno)
- Soporte para modo hot-seat y online

**API Pública**:
```gdscript
var history := HistoryPanel.new()
history.position = Vector2(910, 0)
history.size = Vector2(242, 480)
add_child(history)

# Modo online: añadir evento instantáneo
history.add_event("Player 1 played Movement card\n  Rolled 3 pts")

# Modo hot-seat: tracking de turno
history.start_turn_entry(1, CardType.Type.MOVEMENT)
history.add_detail("  Rolled 3 pts")
history.finish_turn_entry()  # Escribe al historial

# Marcar pase con descarte
history.mark_discard_pass(1, 2)  # Player 1 descartó 2 cartas
history.finish_turn_entry()

# Limpiar historial
history.clear()
```

**Cuándo usar**: En HUD como panel de historial (columna derecha superior).

**Flujo típico (hot-seat)**:
1. CardSystem emite `card_played` → `start_turn_entry(player, card_type)`
2. Durante el turno se añaden detalles: `add_detail("Rolled 4 pts")`, `add_detail("1d8=7 → Hit!")`
3. Al final del turno: `finish_turn_entry()` escribe todo al log

**Flujo típico (online)**:
- NetworkManager emite `event_logged` → `add_event(text)` (inmediato)

---

## 🎯 Flujo de Uso en HUD.gd

```gdscript
# En _init() o _ready()
_hand_panel = HandPanel.new()
_hand_panel.position = Vector2(12.0, 20.0)
add_child(_hand_panel)
_hand_panel.card_tapped.connect(_on_hand_card_tapped)

_info_panel = InfoPanel.new()
_info_panel.position = Vector2(RIGHT_X, INFO_Y)
_info_panel.size = Vector2(RIGHT_W, INFO_H)
add_child(_info_panel)
_info_panel.defense_play_requested.connect(_on_defense_play)
_info_panel.defense_pass_requested.connect(_on_defense_pass)

_history_panel = HistoryPanel.new()
_history_panel.position = Vector2(RIGHT_X, 0)
_history_panel.size = Vector2(RIGHT_W, INFO_Y)
add_child(_history_panel)

# Uso durante el juego
func _on_hand_changed(player: int, hand: Array):
    _hand_panel.rebuild_hand(hand)

func _on_movement_rolled(points: int):
    _info_panel.show_dice("1d4", points)
    _history_panel.add_detail("  Rolled %d pts" % points)

func _on_attack_resolved(dp, survives, atk, def, atk_die, def_die):
    _info_panel.show_attack_result(atk, def, survives, atk_die, def_die)
    if def_die > 0:
        var outcome := "Blocked!" if survives else "Hit!"
        _history_panel.add_detail("  1d%d=%d vs 1d%d=%d → %s" % 
            [atk_die, atk, def_die, def, outcome])
```

---

## 📐 Patrones de Diseño

### 1. Component Pattern
Cada componente es independiente y reutilizable:
- No dependen de otros componentes
- Pueden instanciarse múltiples veces
- Se comunican vía signals (no referencias directas)

### 2. Encapsulation
Componentes manejan su propio estado interno:
```gdscript
# HandPanel
var _card_textures: Dictionary  # privado
var _selected_index: int         # privado

func rebuild_hand(hand: Array):  # público
    # Implementación oculta
```

### 3. Signal-based Communication
Componentes emiten signals para interacción:
```gdscript
# HandPanel
signal card_tapped(hand_index: int, card_type: CardType.Type)

# HUD conecta
_hand_panel.card_tapped.connect(func(idx, type):
    # Manejar tap
)
```

### 4. Self-contained Rendering
Cada componente renderiza completamente su contenido:
- DiceNode dibuja su polígono y label
- HandPanel crea sus propios nodos de carta
- InfoPanel crea sus propios labels y botones
- HistoryPanel crea su propio scroll y entradas

---

## 🎨 Estilo Visual

### DiceNode
- **Tamaño**: 80×80px (configurable vía custom_minimum_size)
- **Colores**: Según tipo de dado
- **Animación**: 0.55s rotación + 0.12s pop + 0.20s bounce = ~0.87s total

### HandPanel
- **Tamaño**: 220×530px (custom_minimum_size)
- **Carta**: 110×154px
- **Stacking**: 7px offset por carta
- **Gap entre grupos**: 12px
- **Glow selección**: Borde amarillo 4px
- **Tint descarte**: Color(1.0, 0.45, 0.45)

### InfoPanel
- **Tamaño**: 242×168px
- **Background**: Color(0.08, 0.08, 0.15)
- **Borde top**: 1px, Color(0.35, 0.35, 0.35)
- **Font size mensaje**: 12px
- **Font size resultado**: 34px
- **Defense title**: Color(1.0, 0.8, 0.3) amarillo-naranja

### HistoryPanel
- **Tamaño**: 242×480px
- **Scroll**: Vertical, auto al final
- **Separador**: HSeparator entre entradas
- **Autowrap**: Activado para texto largo

---

## 🧪 Testing

Los componentes facilitan testing visual y unitario:

```gdscript
# test_hand_panel.gd
extends GutTest

func test_rebuild_hand_creates_correct_stacks():
    var panel := HandPanel.new()
    add_child_autofree(panel)
    
    var hand := [
        CardType.Type.MOVEMENT,
        CardType.Type.MOVEMENT,
        CardType.Type.ATTACK
    ]
    
    panel.rebuild_hand(hand)
    
    # Verificar que hay 2 stacks (2 Movement, 1 Attack)
    var stacks := 0
    for child in panel.get_children():
        if (child.name as String).begins_with("Stack_"):
            stacks += 1
    
    assert_eq(stacks, 2, "Should have 2 stacks")

func test_highlight_cards_of_type():
    var panel := HandPanel.new()
    add_child_autofree(panel)
    
    var hand := [CardType.Type.MOVEMENT, CardType.Type.ATTACK]
    panel.rebuild_hand(hand)
    
    # Resaltar Movement
    panel.highlight_cards_of_type(CardType.Type.MOVEMENT)
    
    # Verificar que Movement stack tiene glow visible
    var movement_stack := panel.get_node("Stack_%d" % CardType.Type.MOVEMENT)
    var card := movement_stack.get_child(0)
    var glow := card.get_node("Glow")
    assert_true(glow.visible, "Movement card should have visible glow")
```

---

## 🔄 Lifecycle de Componentes

```
HUD._ready()
    ├── Instanciar componentes
    │   var _hand_panel = HandPanel.new()
    ├── Configurar posición/tamaño
    │   _hand_panel.position = Vector2(12, 20)
    ├── add_child()
    └── Conectar señales
        _hand_panel.card_tapped.connect(...)

Durante el juego:
    ├── Llamar a funciones públicas
    │   _hand_panel.rebuild_hand(hand)
    │   _info_panel.show_dice("1d6", 4)
    ├── Componente actualiza su UI interna
    └── Componente emite signals si hay interacción

HUD._exit_tree()
    └── Cleanup automático (Node lifecycle)
```

---

## ✅ Checklist para Añadir Nuevo Componente

Si necesitas añadir un nuevo componente UI:

1. **Crear archivo** en `scripts/ui/components/nuevo_componente.gd`
2. **Extender Control o PanelContainer**: `class_name NuevoComponente extends Control`
3. **Documentar**: Añadir doc comments al inicio con ejemplo de uso
4. **Constructor `_init()`**: Crear UI interna (labels, buttons, etc.)
5. **API pública**: Funciones para actualizar contenido
6. **Signals**: Para comunicar interacción del usuario
7. **Custom minimum size**: Si el componente necesita tamaño específico
8. **Importar en HUD.gd**: `const NuevoComponente = preload(...)`
9. **Instanciar en HUD**: `_nuevo = NuevoComponente.new()`
10. **Posicionar**: `_nuevo.position = Vector2(...)`
11. **Conectar señales** según necesites
12. **Actualizar README.md** (este archivo)

---

## 📦 Reutilización

Los componentes pueden reutilizarse fuera de HUD:

```gdscript
# Ejemplo: Mostrar dado en tutorial overlay
class_name TutorialOverlay extends CanvasLayer

func show_dice_explanation():
    var dice := DiceNode.new()
    dice.position = Vector2(100, 100)
    dice.setup(6)
    add_child(dice)
    await dice.play_animation(4)
    # El usuario ve la animación del dado

# Ejemplo: Panel de historia en replay viewer
class_name ReplayViewer extends Control

func _ready():
    var history := HistoryPanel.new()
    history.position = Vector2(800, 0)
    add_child(history)
    
    for event in replay_events:
        history.add_event(event.text)
```

---

## 📚 Recursos Adicionales

- **Arquitectura**: `docs/development/architecture.md`
- **Resumen de Refactoring**: `docs/development/REFACTORING_SUMMARY.md`
- **Controllers README**: `scripts/controllers/README.md`
- **Código Original**: HUD.gd antes tenía 1008 líneas, ahora 666 (-34%)

---

**Todos los componentes están documentados, testeables y listos para reutilizar.**
