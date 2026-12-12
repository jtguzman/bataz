# ✅ Arquitectura UI Actualizada - Nodos Editables en Inspector

**Fecha**: 2026-04-18  
**Cambio**: Componentes UI ahora tienen estructura de nodos completa en escenas, editable desde Inspector

---

## 🎯 Cambio Realizado

Los componentes UI ya no crean su estructura interna dinámicamente en `_init()`. Ahora toda la estructura de nodos está definida en las escenas `.tscn` y es completamente editable desde el Inspector de Godot.

---

## 📦 Estructura de Componentes

### 1. InfoPanel

**Archivo**: `scenes/ui/components/info_panel.tscn`

**Jerarquía de nodos**:
```
InfoPanel (PanelContainer)
└── VBox (VBoxContainer)
    ├── DiceTypeLabel (Label)          # Tipo de dado: "1d6", "1d20"
    ├── DiceResultLabel (Label)        # Resultado: número grande
    ├── DefenseTitle (Label)           # Título: "Defense Request"
    ├── DefensePlayBtn (Button)        # "Play Defense Card"
    └── DefensePassBtn (Button)        # "Pass (take hit)"
```

**Propiedades editables en Inspector**:

| Nodo | Propiedades Clave |
|------|-------------------|
| InfoPanel | `custom_minimum_size`: (242, 168) |
| VBox | `alignment`: Center, `anchor_right/bottom`: 1 |
| DiceTypeLabel | `horizontal_alignment`: Center, `autowrap_mode`: Word Smart, `font_size`: 12 |
| DiceResultLabel | `horizontal_alignment`: Center, `font_size`: 34 |
| DefenseTitle | `horizontal_alignment`: Center, `font_size`: 13, `font_color`: #ffcc4d, `visible`: false |
| DefensePlayBtn | `text`: "Play Defense Card", `visible`: false |
| DefensePassBtn | `text`: "Pass (take hit)", `visible`: false |

**Script actualizado**:
```gdscript
# Antes (_init):
var _dice_type_label: Label
func _init():
    _dice_type_label = Label.new()
    _dice_type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(_dice_type_label)

# Ahora (_ready):
@onready var _dice_type_label: Label = $VBox/DiceTypeLabel
func _ready():
    # Solo conectar señales, no crear nodos
    _defense_play_btn.pressed.connect(func(): defense_play_requested.emit())
```

---

### 2. HistoryPanel

**Archivo**: `scenes/ui/components/history_panel.tscn`

**Jerarquía de nodos**:
```
HistoryPanel (PanelContainer)
└── VBox (VBoxContainer)
    ├── Title (Label)                  # "History"
    └── ScrollContainer (ScrollContainer)
        └── List (VBoxContainer)       # Entradas de historial se añaden aquí
```

**Propiedades editables en Inspector**:

| Nodo | Propiedades Clave |
|------|-------------------|
| HistoryPanel | `custom_minimum_size`: (242, 480) |
| Title | `text`: "History", `horizontal_alignment`: Center |
| ScrollContainer | `size_flags_vertical`: Expand Fill |
| List | `size_flags_horizontal`: Expand Fill |

**Script actualizado**:
```gdscript
# Antes (_init):
var _scroll: ScrollContainer
var _list: VBoxContainer
func _init():
    _scroll = ScrollContainer.new()
    add_child(_scroll)
    _list = VBoxContainer.new()
    _scroll.add_child(_list)

# Ahora (_ready):
@onready var _scroll: ScrollContainer = $VBox/ScrollContainer
@onready var _list: VBoxContainer = $VBox/ScrollContainer/List
# No hay _init ni _ready, los nodos ya existen
```

---

### 3. HandPanel

**Archivo**: `scenes/ui/components/hand_panel.tscn`

**Jerarquía de nodos**:
```
HandPanel (Control)
# Nodos de cartas se crean dinámicamente en rebuild_hand()
```

**Propiedades editables en Inspector**:

| Nodo | Propiedades Clave |
|------|-------------------|
| HandPanel | `custom_minimum_size`: (220, 530) |

**Script actualizado**:
```gdscript
# Antes (_init):
func _init() -> void:
    custom_minimum_size = Vector2(220.0, 530.0)
    _load_card_textures()

# Ahora (_ready):
func _ready() -> void:
    _load_card_textures()
    # custom_minimum_size ya está configurado en la escena
```

**Nota**: HandPanel crea dinámicamente los nodos de cartas en `rebuild_hand()` porque la cantidad y tipo de cartas cambia durante el juego. La estructura base se define en la escena.

---

## 🎨 Cómo Editar Ahora

### 1. Editar Textos

**InfoPanel - Cambiar texto de botones**:
1. Abrir `scenes/ui/components/info_panel.tscn`
2. Seleccionar `VBox/DefensePlayBtn`
3. En Inspector → `Button` → `text`: cambiar a "Defender"
4. Guardar (Ctrl+S)

### 2. Editar Tamaños de Fuente

**InfoPanel - Cambiar tamaño del resultado**:
1. Abrir `scenes/ui/components/info_panel.tscn`
2. Seleccionar `VBox/DiceResultLabel`
3. En Inspector → `Theme Overrides` → `Font Sizes` → `font_size`: cambiar de 34 a 48
4. Guardar

### 3. Editar Colores

**InfoPanel - Cambiar color del título de defensa**:
1. Abrir `scenes/ui/components/info_panel.tscn`
2. Seleccionar `VBox/DefenseTitle`
3. En Inspector → `Theme Overrides` → `Colors` → `font_color`: cambiar color
4. Guardar

### 4. Editar Layout

**HistoryPanel - Cambiar tamaño mínimo**:
1. Abrir `scenes/ui/components/history_panel.tscn`
2. Seleccionar `HistoryPanel` (root)
3. En Inspector → `Control` → `Layout` → `Custom Minimum Size`: (242, 600)
4. Guardar

### 5. Añadir Nuevos Elementos

**InfoPanel - Añadir un nuevo label**:
1. Abrir `scenes/ui/components/info_panel.tscn`
2. Click derecho en `VBox` → `Add Child Node`
3. Seleccionar `Label`
4. Configurar propiedades en Inspector
5. Guardar
6. En script, añadir: `@onready var _nuevo_label: Label = $VBox/NuevoLabel`

---

## 🔧 Cambios en Scripts

### InfoPanel (info_panel.gd)

**Cambios**:
- ✅ `_init()` → `_ready()`
- ✅ Variables cambiadas a `@onready` con referencias
- ✅ Eliminada creación dinámica de nodos
- ✅ Solo conecta señales en `_ready()`
- ✅ Estilo del panel aún se configura en código

**Código eliminado**: ~60 líneas de creación de UI

### HistoryPanel (history_panel.gd)

**Cambios**:
- ✅ `_init()` eliminado completamente
- ✅ Variables cambiadas a `@onready` con referencias
- ✅ Toda la estructura en escena

**Código eliminado**: ~20 líneas de creación de UI

### HandPanel (hand_panel.gd)

**Cambios**:
- ✅ `_init()` → `_ready()`
- ✅ `custom_minimum_size` configurado en escena
- ✅ Solo carga texturas en `_ready()`

**Código eliminado**: ~2 líneas

---

## 📐 Ventajas de la Nueva Arquitectura

### 1. **Edición Visual Completa**
✅ Todos los nodos editables en Inspector  
✅ Cambios visuales sin tocar código  
✅ Preview inmediato en editor  

### 2. **Mejor Organización**
✅ Estructura de UI visible en Scene tree  
✅ Jerarquía clara de nodos  
✅ Fácil encontrar elementos  

### 3. **Diseño Rápido**
✅ Arrastrar y soltar nodos  
✅ Ajustar propiedades con sliders/pickers  
✅ Probar layouts sin ejecutar  

### 4. **Colaboración**
✅ Diseñadores no necesitan código  
✅ Cambios de UI separados de lógica  
✅ Menos conflictos en git  

### 5. **Debugging**
✅ Inspeccionar nodos en escena  
✅ Ver jerarquía completa  
✅ Modificar en runtime (Remote Inspector)  

### 6. **Temas y Estilos**
✅ Aplicar temas de Godot  
✅ Heredar estilos de parent  
✅ Theme overrides por nodo  

---

## 🎯 Casos de Uso

### Cambiar idioma

**Antes** (modificar código):
```gdscript
# En info_panel.gd
_defense_play_btn.text = "Play Defense Card"
```

**Ahora** (modificar escena):
1. Abrir `info_panel.tscn`
2. Seleccionar `DefensePlayBtn`
3. Cambiar `text` en Inspector
4. Guardar

O usar sistema de localización de Godot directamente en la propiedad `text`.

---

### Ajustar espaciado

**Antes** (modificar código):
```gdscript
vbox.add_theme_constant_override("separation", 4)
```

**Ahora** (modificar escena):
1. Seleccionar `VBox`
2. En Inspector → `Theme Overrides` → `Constants` → `separation`: cambiar valor
3. Ver cambio inmediato en editor

---

### Cambiar orden de elementos

**Antes** (reordenar código):
```gdscript
vbox.add_child(_dice_type_label)
vbox.add_child(_dice_result_label)
vbox.add_child(_defense_title)
```

**Ahora** (arrastrar en Scene tree):
1. Arrastrar `DiceResultLabel` arriba de `DiceTypeLabel`
2. Guardar
3. Listo

---

## 📊 Comparación: Antes vs Ahora

| Aspecto | Antes (Código) | Ahora (Escena) |
|---------|---------------|----------------|
| **Crear nodo** | Escribir código | Añadir en Scene tree |
| **Posicionar** | Calcular coordenadas | Arrastrar visualmente |
| **Ajustar texto** | Modificar string en código | Editar en Inspector |
| **Cambiar color** | `Color(r, g, b, a)` | Color picker |
| **Ver resultado** | Ejecutar juego | Preview en editor |
| **Revertir cambio** | Git revert | Ctrl+Z |
| **Testing visual** | Play → observar → editar → repeat | Ver cambio inmediato |

---

## 🐛 Troubleshooting

### Error: "Node not found: $VBox/DiceTypeLabel"

**Causa**: El nodo no existe en la escena o tiene nombre diferente  
**Solución**: 
1. Abrir `info_panel.tscn`
2. Verificar que existe `VBox/DiceTypeLabel`
3. Verificar nombres exactos (case-sensitive)

### Los cambios en Inspector no se guardan

**Causa**: Olvidaste guardar la escena  
**Solución**: Ctrl+S después de editar

### El componente aparece vacío

**Causa**: Referencias `@onready` no inicializadas  
**Solución**: 
1. Verificar que los nodos existen en escena
2. Verificar paths en `@onready`
3. Asegurarse que la escena está guardada

---

## 📚 Documentación Relacionada

- **Componentes UI**: `scripts/ui/components/README.md`
- **Conversión a escenas**: `UI_COMPONENTS_TO_SCENES.md`
- **Arquitectura**: `docs/development/architecture.md`

---

## ✅ Estado Actual

- [x] InfoPanel - Estructura completa en escena
- [x] HistoryPanel - Estructura completa en escena
- [x] HandPanel - Base en escena (cartas dinámicas)
- [x] Scripts actualizados a `@onready`
- [x] `_init()` → `_ready()` donde corresponde
- [x] Todo editable desde Inspector

---

## 🎮 Próximos Pasos Recomendados

### 1. Crear Theme Personalizado
Crear `res://assets/themes/bataz_theme.tres` y aplicarlo a HUD para estilos consistentes.

### 2. Añadir Localización
Usar sistema de localización de Godot para textos de botones y labels.

### 3. Anchors y Containers
Configurar anchors en componentes para responsive layout.

### 4. Animaciones en Escena
Añadir AnimationPlayer a componentes para transiciones suaves.

---

**Estado**: ✅ COMPLETADO  
**Fecha**: 2026-04-18  

**Toda la UI ahora es editable visualmente desde el Inspector de Godot.**
