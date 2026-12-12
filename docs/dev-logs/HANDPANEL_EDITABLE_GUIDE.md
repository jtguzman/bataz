# 🎴 HandPanel - Guía de Edición Visual

**Fecha**: 2026-04-18  
**Componente**: HandPanel - Panel de cartas en mano

---

## 🎯 Cambios Realizados

HandPanel ahora tiene:
1. ✅ **Variables @export** editables en Inspector para layout y estilo
2. ✅ **CardTemplate** visible en escena como referencia visual
3. ✅ Cartas dinámicas siguen usando los valores editables

---

## 📦 Estructura en Escena

### hand_panel.tscn

```
HandPanel (Control)
└── CardTemplate (Control) [OCULTO - Solo referencia]
    ├── CardTexture (TextureRect)    # Imagen de la carta
    ├── Glow (Panel)                 # Borde de selección
    └── CountBadge (Label)           # Badge "×2", "×3", etc.
```

**Nota**: `CardTemplate` está `visible = false`. Solo sirve como referencia visual en el editor. Las cartas reales se crean dinámicamente usando este template como guía.

---

## 🎨 Variables Editables en Inspector

Cuando seleccionas `HandPanel` en el Scene tree, verás estas propiedades en el Inspector:

### Card Layout (Grupo)

| Propiedad | Valor Default | Descripción |
|-----------|---------------|-------------|
| **card_width** | 110.0 | Ancho de cada carta en píxeles |
| **card_height** | 154.0 | Alto de cada carta en píxeles |
| **stack_offset** | 7.0 | Desplazamiento entre cartas apiladas |
| **card_group_gap** | 12.0 | Espacio vertical entre grupos de tipos |

### Card Style (Grupo)

| Propiedad | Valor Default | Descripción |
|-----------|---------------|-------------|
| **glow_border_width** | 4 | Grosor del borde de selección |
| **glow_color** | #FFD91A (amarillo) | Color del borde cuando está seleccionada |
| **glow_corner_radius** | 6 | Radio de las esquinas del borde |

---

## 🎮 Cómo Editar

### 1. Cambiar Tamaño de Cartas

**Objetivo**: Hacer las cartas más grandes

1. Abrir `scenes/ui/components/hand_panel.tscn`
2. Seleccionar `HandPanel` (nodo root)
3. En Inspector → `Card Layout`:
   - `card_width`: 130 (antes: 110)
   - `card_height`: 180 (antes: 154)
4. Guardar (Ctrl+S)
5. Las cartas ahora se crearán con el nuevo tamaño

---

### 2. Ajustar Stacking (Apilamiento)

**Objetivo**: Más separación entre cartas apiladas

1. Seleccionar `HandPanel`
2. En Inspector → `Card Layout`:
   - `stack_offset`: 12 (antes: 7)
3. Guardar
4. Las cartas apiladas tendrán más separación

**Ejemplo visual**:
```
Antes (offset=7):     Después (offset=12):
[═══]                 [═══]
  [═══]                  [═══]
    [═══]                   [═══]
```

---

### 3. Cambiar Espaciado Entre Grupos

**Objetivo**: Más espacio entre Movement, Attack y Defense

1. Seleccionar `HandPanel`
2. En Inspector → `Card Layout`:
   - `card_group_gap`: 20 (antes: 12)
3. Guardar

**Ejemplo**:
```
Antes (gap=12):       Después (gap=20):

[Movement cards]      [Movement cards]
   ↓ 12px                ↓ 20px
[Attack cards]        [Attack cards]
   ↓ 12px                ↓ 20px
[Defense cards]       [Defense cards]
```

---

### 4. Personalizar Borde de Selección

**Objetivo**: Borde rojo más grueso cuando seleccionas carta

1. Seleccionar `HandPanel`
2. En Inspector → `Card Style`:
   - `glow_border_width`: 6 (antes: 4)
   - `glow_color`: Rojo (#FF0000)
   - `glow_corner_radius`: 8 (antes: 6)
3. Guardar

**Resultado**: Cuando selecciones una carta de ataque, tendrá borde rojo grueso.

---

### 5. Ver el Template Visualmente

**Para diseñar cómo se ve una carta**:

1. Abrir `hand_panel.tscn`
2. Seleccionar `CardTemplate`
3. En Inspector → `Visibility`:
   - `visible`: true (temporalmente)
4. Ahora puedes ver y editar:
   - `CardTemplate/CardTexture` - Asignar textura de prueba
   - `CardTemplate/Glow` - Hacer visible para ver el borde
   - `CardTemplate/CountBadge` - Editar texto, fuente, color
5. Cuando termines, volver a `visible`: false

---

## 📐 Casos de Uso Comunes

### Adaptación a Móvil (Cartas más grandes)

```
card_width: 140
card_height: 196
stack_offset: 10
card_group_gap: 16
```

### Modo Compacto (Más cartas visibles)

```
card_width: 90
card_height: 126
stack_offset: 5
card_group_gap: 8
```

### Estilo Vibrante (Bordes gruesos)

```
glow_border_width: 8
glow_color: #00FF00 (verde neón)
glow_corner_radius: 12
```

---

## 🔍 Cómo Funciona

### Flujo de Creación de Cartas

1. **Juego llama**: `hand_panel.rebuild_hand([MOVEMENT, ATTACK, ATTACK])`
2. **HandPanel agrupa**: {MOVEMENT: [0], ATTACK: [1, 2]}
3. **Para cada grupo**:
   - Crear `Control` contenedor
   - Tamaño = `card_width + (count-1) * stack_offset` × `card_height + (count-1) * stack_offset`
4. **Para cada carta en grupo**:
   - Crear visual usando `_create_card_visual()`
   - Posición = `offset * stack_offset`
   - Tamaño = `card_width × card_height` ← **Usa valores editables**
   - Glow con color/grosor editables
5. **Si múltiples cartas**: Crear badge "×2", "×3", etc.

### Código Relevante

```gdscript
# Antes (hardcoded):
card_ctrl.size = Vector2(110.0, 154.0)

# Ahora (editable):
card_ctrl.size = Vector2(card_width, card_height)
```

---

## 🎨 Editar CardTemplate (Referencia Visual)

El `CardTemplate` es un nodo oculto que puedes usar como guía visual:

### Añadir Textura de Prueba

1. Seleccionar `CardTemplate/CardTexture`
2. En Inspector → `Texture` → `TextureRect`:
   - Arrastrar `res://assets/sprites/cards/card-move.png`
3. Ahora ves cómo se verá una carta Movement
4. Ajustar `expand_mode` y `stretch_mode` si es necesario

### Estilizar el Glow

1. Seleccionar `CardTemplate/Glow`
2. Hacer `visible = true` temporalmente
3. En Inspector → `Theme Overrides` → `Styles` → `panel`:
   - Crear `StyleBoxFlat`
   - Configurar bordes, colores, radio
4. Ver preview inmediato

### Diseñar Badge

1. Seleccionar `CardTemplate/CountBadge`
2. En Inspector:
   - `text`: "×3"
   - `position`: Esquina superior derecha
   - `size`: (30, 30)
   - Theme overrides:
     - `font_size`: 16
     - `font_color`: White
     - `font_outline_color`: Black
     - `font_outline_size`: 2
3. Añadir Panel de fondo si quieres

**Nota**: Los cambios visuales al template son solo referencia. El código usa las variables @export para crear las cartas reales.

---

## ⚙️ Variables @export en Detalle

### Por Qué @export

```gdscript
# Antes:
const CARD_W := 110.0  # No editable

# Ahora:
@export var card_width: float = 110.0  # Editable en Inspector
```

**Ventaja**: No necesitas recompilar ni tocar código para ajustar layout.

### Grupos de Exportación

```gdscript
@export_group("Card Layout")  # Sección en Inspector
@export var card_width: float = 110.0
@export var card_height: float = 154.0

@export_group("Card Style")  # Otra sección
@export var glow_color: Color = Color(1.0, 0.85, 0.1, 1.0)
```

**Resultado en Inspector**:
```
Card Layout
  ├─ card_width: 110
  ├─ card_height: 154
  ├─ stack_offset: 7
  └─ card_group_gap: 12

Card Style
  ├─ glow_border_width: 4
  ├─ glow_color: [color picker]
  └─ glow_corner_radius: 6
```

---

## 🐛 Troubleshooting

### Las cartas no cambian de tamaño

**Causa**: Las cartas ya creadas no se actualizan automáticamente  
**Solución**: Llamar `hand_panel.rebuild_hand(hand)` para recrearlas con nuevos valores

### CardTemplate aparece en el juego

**Causa**: `visible = true`  
**Solución**: En `hand_panel.tscn`, seleccionar `CardTemplate` y poner `visible = false`

### El glow no tiene el color/grosor correcto

**Causa**: Los valores @export no se aplican si ya hay StyleBox hardcoded  
**Solución**: Verificar que el código usa las variables editables:
```gdscript
gs.border_width_left = glow_border_width  # Correcto
gs.border_width_left = 4                   # Incorrecto (hardcoded)
```

### No veo las variables @export

**Causa**: El script no está asignado o no has guardado  
**Solución**: 
1. Verificar que `hand_panel.gd` está asignado a `HandPanel`
2. Guardar script (Ctrl+S)
3. Reabrir escena

---

## 📊 Comparación: Antes vs Ahora

| Aspecto | Antes | Ahora |
|---------|-------|-------|
| **Tamaño de carta** | Cambiar en código | Slider en Inspector |
| **Stacking** | Hardcoded | Editable visualmente |
| **Color de glow** | `Color(1.0, 0.85, 0.1)` en código | Color picker |
| **Ver template** | Ejecutar juego | Visible en editor |
| **Probar valores** | Editar → Compilar → Ejecutar | Editar → Ver inmediato |
| **Diseñadores** | No pueden editar | Pueden ajustar todo |

---

## 🎯 Próximos Pasos Recomendados

### 1. Crear Presets de Tamaño

En `hand_panel.gd`:
```gdscript
@export_enum("Compact:0", "Normal:1", "Large:2") var size_preset: int = 1

func _ready():
    match size_preset:
        0:  # Compact
            card_width = 90
            card_height = 126
        1:  # Normal
            card_width = 110
            card_height = 154
        2:  # Large
            card_width = 140
            card_height = 196
```

### 2. Añadir Animaciones

Crear `AnimationPlayer` en `CardTemplate` para:
- Hover effect
- Select/deselect transition
- Draw card animation

### 3. Theme Integration

Crear `CardTheme.tres` Resource con:
```gdscript
@export var card_width: float
@export var card_height: float
@export var glow_color: Color
# etc.
```

Y asignar en HandPanel: `@export var card_theme: Resource`

---

## 📚 Archivos Relacionados

- **Script**: `scripts/ui/components/hand_panel.gd`
- **Escena**: `scenes/ui/components/hand_panel.tscn`
- **Texturas**: `assets/sprites/cards/`
- **Documentación**: `scripts/ui/components/README.md`

---

## ✅ Resumen

**Ahora puedes editar HandPanel visualmente**:

✅ Tamaño de cartas  
✅ Espaciado entre cartas  
✅ Separación entre grupos  
✅ Color y grosor del borde de selección  
✅ Radio de esquinas  
✅ Template visual de referencia  

**Todo sin tocar código, directamente desde el Inspector.**

---

**Estado**: ✅ COMPLETADO  
**Fecha**: 2026-04-18
