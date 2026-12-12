# 🚀 Cómo Empezar a Desarrollar - Bataz

**Actualizado**: 2026-04-17 (Post-Refactoring)

---

## ✅ El refactoring está completo

El código ha sido completamente reorganizado:
- Main.gd: 679 → 375 líneas (-44.8%)
- HUD.gd: 1008 → 666 líneas (-34.0%)
- 9 módulos nuevos (5 Controllers + 4 Componentes UI)
- Arquitectura modular, limpia y bien documentada

**Puedes empezar a desarrollar con confianza.**

---

## 📖 Paso 1: Lee la Documentación Esencial (30 minutos)

### Lectura obligatoria

1. **`docs/INDEX.md`** (5 min)
   - Índice completo de la documentación
   - Te dice dónde encontrar cada cosa

2. **`docs/development/DEVELOPER_GUIDE.md` - Secciones 1-2** (15 min)
   - Arquitectura general del proyecto
   - Flujo de datos y señales
   - Entender cómo se comunican los sistemas

3. **`docs/development/REFACTORING_SUMMARY.md`** (10 min)
   - Resumen del refactoring completado
   - Nueva arquitectura modular
   - Cómo usar controllers y componentes

### Lectura opcional (pero recomendada)

- **`scripts/controllers/README.md`** (10 min)
  - Documentación de todos los controllers
  - Ejemplos de uso

- **`scripts/ui/components/README.md`** (10 min)
  - Documentación de componentes UI
  - Ejemplos de uso

---

## 🎯 Paso 2: Familiarízate con la Estructura

### Archivos principales

```
scripts/
├── game/
│   ├── main.gd              ← Orquestador (375 líneas)
│   ├── game_manager.gd      ← Estado del tablero (autoload)
│   └── turn_manager.gd      ← Fases y turnos (autoload)
│
├── controllers/             ← 🆕 Lógica de juego modular
│   ├── music_controller.gd
│   ├── placement_controller.gd
│   ├── movement_controller.gd
│   ├── attack_controller.gd
│   └── defense_controller.gd
│
├── ui/
│   ├── hud.gd               ← Layout manager (666 líneas)
│   └── components/          ← 🆕 UI reutilizable
│       ├── dice_node.gd
│       ├── hand_panel.gd
│       ├── info_panel.gd
│       └── history_panel.gd
│
├── cards/
│   └── card_system.gd       ← Deck y manos (autoload)
│
└── board/
    └── board.gd             ← Renderizado del tablero
```

### Autoloads (singletons globales)

Disponibles desde cualquier script:

```gdscript
GameManager     # Estado del tablero
TurnManager     # Fases del turno
CardSystem      # Cartas (deck, hands)
NetworkManager  # Multiplayer online
PlayerStats     # Estadísticas
TutorialManager # Tutorial y puzzles
SettingsManager # Configuración
```

---

## 💡 Paso 3: Casos de Uso Comunes

### Caso 1: Quiero añadir una nueva carta

**Archivo**: `docs/development/DEVELOPER_GUIDE.md` - Sección §4.1

**Pasos**:
1. Añadir tipo en `scripts/global/card_type.gd`
2. Añadir cartas al deck en `CardSystem._build_deck()`
3. Manejar la carta en `TurnManager.on_card_played()`
4. Actualizar textura en `HUD._card_textures`

**Tiempo**: ~30 minutos

---

### Caso 2: Quiero añadir un nuevo controller

**Ejemplo**: Crear "PowerUpController" para manejar power-ups

**Pasos**:

1. Crear archivo `scripts/controllers/powerup_controller.gd`:
```gdscript
class_name PowerUpController extends Node

## Maneja power-ups del tablero

func setup(board: Node2D, hud: CanvasLayer) -> void:
    pass  # Guardar referencias

func activate_powerup(cell: Vector2i) -> void:
    pass  # Lógica de activación

func reset() -> void:
    pass  # Limpiar estado
```

2. En `Main.gd`:
```gdscript
const PowerUpController = preload("res://scripts/controllers/powerup_controller.gd")
var _powerup_controller: PowerUpController

func _ready():
    _powerup_controller = PowerUpController.new()
    _powerup_controller.setup(board, hud)
    add_child(_powerup_controller)
```

3. Conectar signals según necesites

**Tiempo**: ~1 hora

---

### Caso 3: Quiero añadir un nuevo componente UI

**Ejemplo**: Crear "ScorePanel" para mostrar puntuación

**Pasos**:

1. Crear archivo `scripts/ui/components/score_panel.gd`:
```gdscript
class_name ScorePanel extends PanelContainer

## Panel que muestra la puntuación de los jugadores

var _p1_label: Label
var _p2_label: Label

func _init():
    custom_minimum_size = Vector2(200, 80)
    
    var vbox := VBoxContainer.new()
    add_child(vbox)
    
    _p1_label = Label.new()
    _p1_label.text = "P1: 0"
    vbox.add_child(_p1_label)
    
    _p2_label = Label.new()
    _p2_label.text = "P2: 0"
    vbox.add_child(_p2_label)

func update_scores(p1_score: int, p2_score: int) -> void:
    _p1_label.text = "P1: %d" % p1_score
    _p2_label.text = "P2: %d" % p2_score
```

2. En `HUD.gd`:
```gdscript
const ScorePanel = preload("res://scripts/ui/components/score_panel.gd")
var _score_panel: ScorePanel

func _ready():
    _score_panel = ScorePanel.new()
    _score_panel.position = Vector2(100, 100)
    add_child(_score_panel)

func update_scores(p1: int, p2: int):
    _score_panel.update_scores(p1, p2)
```

**Tiempo**: ~1 hora

---

### Caso 4: Quiero cambiar cómo funcionan los ataques

**Archivo modificar**: `scripts/controllers/attack_controller.gd`

**Beneficio**: Solo modificas 248 líneas, no las 679 de Main.gd

**Pasos**:
1. Abre `attack_controller.gd`
2. Modifica `handle_attack_tap()` o `_execute_attack()`
3. No necesitas tocar Main.gd ni HUD.gd

**Tiempo**: ~30 minutos

---

## 🛠️ Paso 4: Setup del Entorno

### Verificar que todo funciona

1. **Abrir Godot**:
```bash
cd /home/jtguzman/Documents/games/bataz
godot project.godot
```

2. **Ejecutar el juego** (F5)
   - Debe cargar sin errores
   - El juego debe funcionar normalmente

3. **Verificar MCP** (si usas Claude Code con MCP):
   - Plugin activo en `Project > Project Settings > Plugins`
   - Conexión WebSocket funcionando

### Si encuentras errores

**Error de tipo**:
```
SCRIPT ERROR: Parse Error: Could not find type "HandPanel" in the current scope.
```

**Solución**: Verificar que los imports están correctos en `Main.gd` o `HUD.gd`

**Ver**: `docs/development/DEVELOPER_GUIDE.md` - Sección §5 (Debugging)

---

## 📝 Paso 5: Workflow de Desarrollo

### Flujo recomendado

1. **Identifica qué quieres hacer**
   - Nueva carta → §4.1 de DEVELOPER_GUIDE
   - Nueva fase → §4.2 de DEVELOPER_GUIDE
   - Power-ups → §4.3 de DEVELOPER_GUIDE

2. **Lee la documentación relevante**
   - DEVELOPER_GUIDE para ejemplos
   - README de controllers/componentes para API

3. **Haz los cambios**
   - Usa la estructura modular
   - No añadas lógica en Main.gd directamente
   - Crea un controller si es lógica nueva
   - Crea un componente si es UI nueva

4. **Prueba**
   - Ejecuta el juego (F5)
   - Testea la feature
   - Verifica que no rompiste nada

5. **Documenta** (opcional pero recomendado)
   - Añade doc comments si creaste código nuevo
   - Actualiza progress.md si completaste un milestone

---

## 🎓 Paso 6: Recursos de Aprendizaje

### Documentación del proyecto

| Documento | Cuándo leer |
|-----------|-------------|
| `docs/INDEX.md` | Primera vez, o cuando no sabes dónde buscar algo |
| `docs/development/DEVELOPER_GUIDE.md` | Antes de añadir features |
| `docs/development/architecture.md` | Cuando necesites entender la arquitectura en detalle |
| `scripts/controllers/README.md` | Cuando trabajes con lógica de juego |
| `scripts/ui/components/README.md` | Cuando trabajes con UI |

### Godot 4.6.1 Resources

- [Godot Docs](https://docs.godotengine.org/en/4.6/)
- [GDScript Reference](https://docs.godotengine.org/en/4.6/tutorials/scripting/gdscript/index.html)

---

## ✅ Checklist de "Estoy Listo"

Marca estos items antes de empezar a desarrollar:

- [ ] Leí `docs/INDEX.md`
- [ ] Leí `docs/development/DEVELOPER_GUIDE.md` §1-2
- [ ] Entiendo la estructura de archivos (`scripts/controllers/`, `scripts/ui/components/`)
- [ ] Sé qué son los autoloads (GameManager, TurnManager, CardSystem)
- [ ] Ejecuté el juego y funciona sin errores
- [ ] Sé dónde buscar ejemplos de código (DEVELOPER_GUIDE §4)
- [ ] Sé cómo añadir un controller nuevo
- [ ] Sé cómo añadir un componente UI nuevo

---

## 🚀 ¡A Desarrollar!

El código está limpio, modular y bien documentado.

**Siguiente paso**: Decide qué feature quieres implementar y consulta la documentación relevante.

**¿Dudas?** Revisa el FAQ en `docs/development/DEVELOPER_GUIDE.md` §7

---

**¡Buena suerte! 🎮**
