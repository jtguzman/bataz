# ✅ Componentes UI Convertidos a Escenas

**Fecha**: 2026-04-18  
**Cambio**: Componentes UI ahora son escenas editables visualmente en el editor 2D de Godot

---

## 🎯 Objetivo Completado

Los componentes UI (HandPanel, InfoPanel, HistoryPanel) que antes se creaban dinámicamente en código ahora son escenas `.tscn` instanciadas en `hud.tscn`, permitiendo edición visual completa desde el editor de Godot.

---

## 📦 Escenas Creadas

### 1. HandPanel
**Archivo**: `scenes/ui/components/hand_panel.tscn`  
**Script**: `scripts/ui/components/hand_panel.gd`  
**Posición en HUD**: (12, 20)  
**Tamaño**: 220×530

### 2. InfoPanel
**Archivo**: `scenes/ui/components/info_panel.tscn`  
**Script**: `scripts/ui/components/info_panel.gd`  
**Posición en HUD**: (910, 480)  
**Tamaño**: 242×168

### 3. HistoryPanel
**Archivo**: `scenes/ui/components/history_panel.tscn`  
**Script**: `scripts/ui/components/history_panel.gd`  
**Posición en HUD**: (910, 0)  
**Tamaño**: 242×480

---

## 🔧 Cambios en `hud.gd`

### Antes (Creación Dinámica)
```gdscript
var _hand_panel: HandPanel
var _info_panel: InfoPanel
var _history_panel: HistoryPanel

func _ready():
    _hand_panel = HandPanel.new()
    _hand_panel.position = Vector2(12, 20)
    add_child(_hand_panel)
    _hand_panel.card_tapped.connect(_on_hand_card_tapped)
    
    _info_panel = InfoPanel.new()
    _info_panel.position = Vector2(910, 480)
    _info_panel.size = Vector2(242, 168)
    add_child(_info_panel)
    # ... etc
```

### Después (Referencias a Escena)
```gdscript
# Scene-referenced components (instanciados en hud.tscn)
@onready var _hand_panel: HandPanel = $HandPanel
@onready var _info_panel: InfoPanel = $InfoPanel
@onready var _history_panel: HistoryPanel = $HistoryPanel

func _ready():
    # Ya no se crean aquí, solo se conectan señales
    _connect_signals_components()
    # ... resto del código

func _connect_signals_components() -> void:
    _hand_panel.card_tapped.connect(_on_hand_card_tapped)
    _info_panel.defense_play_requested.connect(_on_defense_play_btn_pressed)
    _info_panel.defense_pass_requested.connect(_on_defense_pass_btn_pressed)
```

### Funciones Eliminadas
- ✅ `_create_hand_panel()` - Ya no necesaria
- ✅ `_create_info_panel()` - Ya no necesaria
- ✅ `_create_history_panel()` - Ya no necesaria

---

## 🎨 Cómo Editar Ahora

### Desde el Editor de Godot

1. **Abrir escena principal**:
   - `scenes/ui/hud.tscn`

2. **Ver componentes instanciados**:
   - HandPanel (izquierda)
   - HistoryPanel (derecha arriba)
   - InfoPanel (derecha abajo)

3. **Editar posición/tamaño**:
   - Seleccionar el nodo en la escena
   - Arrastrar en el viewport 2D
   - Ajustar propiedades en el inspector:
     - `position`
     - `size` (para PanelContainer)
     - `custom_minimum_size` (para Control)

4. **Intercambiar posiciones** (ej: cartas ↔ historial):
   ```
   HandPanel:
     position: (910, 0)  # Mover a derecha
     custom_minimum_size: (242, 480)
   
   HistoryPanel:
     position: (12, 20)  # Mover a izquierda
     size: (220, 530)
   ```

### Desde Código (si es necesario)

También puedes ajustar en código:
```gdscript
func _ready():
    # Ajustar posición después de instanciar
    _hand_panel.position = Vector2(910, 0)  # Ejemplo: mover a derecha
    _history_panel.position = Vector2(12, 20)  # Ejemplo: mover a izquierda
```

---

## ✅ Ventajas del Cambio

### 1. **Edición Visual**
✅ Arrastrar y soltar componentes en el editor 2D  
✅ Ver layout en tiempo real sin ejecutar el juego  
✅ Ajustar tamaños y posiciones visualmente  

### 2. **Mejor Organización**
✅ Separación clara entre escenas de componentes  
✅ Cada componente tiene su archivo `.tscn`  
✅ Fácil reutilizar componentes en otras escenas  

### 3. **Menos Código**
✅ No necesitas crear/posicionar en `_ready()`  
✅ Código más limpio y legible  
✅ Solo conectas señales, no creas nodos  

### 4. **Facilita Colaboración**
✅ Diseñadores pueden trabajar sin tocar código  
✅ Cambios de layout no requieren programación  
✅ Preview inmediato de cambios  

### 5. **Mejor Testing**
✅ Puedes abrir y probar cada componente individualmente  
✅ Test visual directo en editor  
✅ Depuración más fácil  

---

## 🔄 Flujo de Trabajo Actualizado

### Añadir Nuevo Componente UI

**Antes** (todo en código):
1. Crear script del componente
2. En `hud.gd` crear con `new()`
3. Configurar posición/tamaño en código
4. `add_child()`
5. Conectar señales

**Ahora** (híbrido visual + código):
1. Crear script del componente
2. Crear escena `.tscn` del componente
3. Asignar script a la escena
4. Abrir `hud.tscn` en editor
5. Instanciar la escena en HUD
6. Posicionar visualmente
7. En `hud.gd` añadir `@onready var _nuevo = $Nuevo`
8. Conectar señales en `_connect_signals_components()`

---

## 📋 Estructura de Archivos

```
scenes/ui/
├── hud.tscn                    # Escena principal
└── components/                 # 🆕 Escenas de componentes
    ├── hand_panel.tscn         # ✅ Panel de cartas
    ├── info_panel.tscn         # ✅ Panel de info/defensa
    └── history_panel.tscn      # ✅ Panel de historial

scripts/ui/
├── hud.gd                      # Layout manager (actualizado)
└── components/
    ├── hand_panel.gd           # Lógica del panel de cartas
    ├── info_panel.gd           # Lógica del panel de info
    ├── history_panel.gd        # Lógica del historial
    └── README.md               # Documentación de componentes
```

---

## 🎮 Para Intercambiar Cartas ↔ Historial

Ahora es muy fácil intercambiar posiciones visualmente:

### Opción 1: Desde Editor (Recomendado)

1. Abrir `scenes/ui/hud.tscn` en Godot
2. Seleccionar `HandPanel` en Scene tree
3. En Inspector, cambiar `position` a `(910, 0)`
4. Cambiar `custom_minimum_size` a `(242, 480)`
5. Seleccionar `HistoryPanel`
6. En Inspector, cambiar `position` a `(12, 20)`
7. Cambiar `size` a `(220, 530)`
8. Guardar escena (Ctrl+S)

### Opción 2: Desde Código

En `hud.gd`, añadir en `_ready()`:
```gdscript
func _ready():
    # Intercambiar posiciones
    _hand_panel.position = Vector2(910, 0)
    _hand_panel.custom_minimum_size = Vector2(242, 480)
    
    _history_panel.position = Vector2(12, 20)
    _history_panel.size = Vector2(220, 530)
    
    # ... resto del código
```

---

## 🐛 Troubleshooting

### Error: "Invalid get index '$HandPanel'"
**Causa**: La escena no está instanciada en `hud.tscn`  
**Solución**: Abrir `hud.tscn` y verificar que HandPanel existe como hijo

### Error: "Trying to assign value of type 'Nil' to variable of type 'HandPanel'"
**Causa**: El nodo en escena no tiene el script asignado  
**Solución**: 
1. Abrir `scenes/ui/components/hand_panel.tscn`
2. Seleccionar el nodo root
3. En Inspector, asignar `res://scripts/ui/components/hand_panel.gd`

### Componente no se ve
**Causa**: Posición fuera del viewport o tamaño 0  
**Solución**: 
1. Verificar `position` en Inspector
2. Verificar `size` o `custom_minimum_size` > 0

---

## 📚 Documentación Relacionada

- **Componentes UI**: `scripts/ui/components/README.md`
- **Arquitectura**: `docs/development/architecture.md`
- **Developer Guide**: `docs/development/DEVELOPER_GUIDE.md`
- **Refactoring Summary**: `docs/development/REFACTORING_SUMMARY.md`

---

## ✅ Verificación

- [x] Escenas creadas: `hand_panel.tscn`, `info_panel.tscn`, `history_panel.tscn`
- [x] Scripts asignados correctamente
- [x] Componentes instanciados en `hud.tscn`
- [x] Posiciones configuradas correctamente
- [x] `hud.gd` actualizado con `@onready`
- [x] Funciones `_create_*` eliminadas
- [x] Señales conectadas en `_connect_signals_components()`
- [x] Juego ejecuta sin errores

---

**Estado**: ✅ COMPLETADO  
**Fecha**: 2026-04-18  

**Ahora puedes editar el layout del HUD visualmente desde el editor de Godot.**
