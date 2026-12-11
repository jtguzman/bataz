# res://scripts/ui/components/hand_panel.gd
class_name HandPanel extends Control

## Panel que muestra las cartas en mano del jugador
##
## Características:
## - Agrupa cartas por tipo (Movement, Attack, Defense)
## - Stacking visual con offset
## - Badge de conteo para múltiples cartas del mismo tipo
## - Modos: normal, selección (glow), descarte (tint rojo)
##
## Uso:
## ```gdscript
## var hand_panel := HandPanel.new()
## hand_panel.position = Vector2(12, 20)
## add_child(hand_panel)
## hand_panel.rebuild_hand([CardType.Type.MOVEMENT, CardType.Type.ATTACK])
## hand_panel.card_tapped.connect(_on_card_tapped)
## ```

# ═══════════════════════════════════════════════════════════════════════════
# SEÑALES
# ═══════════════════════════════════════════════════════════════════════════

## Se emite cuando el usuario toca/hace click en una carta
## @param hand_index: Índice de la carta en la mano (0-3)
## @param card_type: Tipo de la carta (CardType.Type)
signal card_tapped(hand_index: int, card_type: CardType.Type)

# ═══════════════════════════════════════════════════════════════════════════
# CONSTANTES EDITABLES (ahora @export para editar en Inspector)
# ═══════════════════════════════════════════════════════════════════════════

@export_group("Card Layout")
@export var card_width: float = 110.0  ## Ancho de cada carta
@export var card_height: float = 154.0  ## Alto de cada carta
@export var stack_offset: float = 7.0  ## Offset entre cartas apiladas
@export var card_group_gap: float = 12.0  ## Espacio entre grupos de cartas

@export_group("Card Style")
@export var glow_border_width: int = 4  ## Grosor del borde de selección
@export var glow_color: Color = Color(1.0, 0.85, 0.1, 1.0)  ## Color del glow (amarillo)
@export var glow_corner_radius: int = 6  ## Radio de esquinas del glow

# Constantes legacy (mantener compatibilidad)
const CARD_W := 110.0
const CARD_H := 154.0
const STACK_OFFSET := 7.0
const CARD_GROUP_GAP := 12.0

# ═══════════════════════════════════════════════════════════════════════════
# VARIABLES
# ═══════════════════════════════════════════════════════════════════════════

## Texturas de cartas cargadas desde assets
var _card_textures: Dictionary = {}

## Índice de carta seleccionada (-1 si ninguna)
var _selected_index: int = -1

## Índices de cartas marcadas para descarte
var _discard_indices: Array[int] = []

## Template de carta (oculto, solo para referencia visual en editor)
@onready var _card_template: Control = $CardTemplate

# ═══════════════════════════════════════════════════════════════════════════
# FUNCIONES PÚBLICAS
# ═══════════════════════════════════════════════════════════════════════════

func _ready() -> void:
	_load_card_textures()
	# Actualizar tamaño del template con valores editables
	if _card_template:
		_card_template.size = Vector2(card_width, card_height)

## Reconstruye la visualización de la mano con las cartas dadas
##
## Las cartas se agrupan por tipo en orden: Movement, Attack, Defense.
## Cada grupo muestra las cartas apiladas con offset visual.
##
## @param hand: Array de tipos de carta (CardType.Type)
func rebuild_hand(hand: Array) -> void:
	# Limpiar hijos existentes
	for child in get_children():
		child.queue_free()

	# Agrupar cartas por tipo
	var type_order: Array[int] = [CardType.Type.MOVEMENT, CardType.Type.ATTACK, CardType.Type.DEFENSE]
	var groups: Dictionary = {}

	for i in hand.size():
		var t: int = hand[i]
		if not groups.has(t):
			groups[t] = []
		groups[t].append(i)

	# Renderizar cada grupo
	var y := 0.0
	for type in type_order:
		if not groups.has(type):
			continue

		var indices: Array = groups[type]
		y += _render_card_group(type, indices, y)

## Resalta visualmente las cartas del tipo especificado
##
## Cartas del tipo seleccionado muestran glow amarillo.
## Otras cartas se atenúan (modulate 0.35).
##
## @param card_type: Tipo a resaltar (-1 para limpiar selección)
func highlight_cards_of_type(card_type: int) -> void:
	for stack in get_children():
		var sname := stack.name as String
		if not sname.begins_with("Stack_"):
			continue

		var stack_type := int(sname.split("_")[1])
		var is_selected := card_type != -1 and stack_type == card_type

		# Modular opacidad del stack
		stack.modulate = Color.WHITE if card_type == -1 or is_selected \
			else Color(0.35, 0.35, 0.35, 1.0)

		# Mostrar/ocultar glow
		for card_ctrl in stack.get_children():
			if not (card_ctrl.name as String).begins_with("Card_"):
				continue
			var glow := card_ctrl.get_node_or_null("Glow")
			if glow:
				glow.visible = is_selected

## Marca cartas como seleccionadas para descarte (tint rojo)
##
## @param indices: Array de índices de cartas a marcar
func set_discard_selection(indices: Array[int]) -> void:
	_discard_indices = indices.duplicate()

	for stack in get_children():
		if not (stack.name as String).begins_with("Stack_"):
			continue

		for card_ctrl in stack.get_children():
			if not (card_ctrl.name as String).begins_with("Card_"):
				continue

			var hi := int((card_ctrl.name as String).split("_")[1])
			var is_discarding := hi in _discard_indices

			# Tint rojo para cartas seleccionadas para descarte
			card_ctrl.modulate = Color(1.0, 0.45, 0.45, 1.0) if is_discarding \
				else Color.WHITE

## Limpia todas las selecciones (glow y descarte)
func clear_selection() -> void:
	_selected_index = -1
	_discard_indices.clear()
	highlight_cards_of_type(-1)
	set_discard_selection([])

# ═══════════════════════════════════════════════════════════════════════════
# FUNCIONES PRIVADAS
# ═══════════════════════════════════════════════════════════════════════════

## Carga las texturas de cartas desde assets
func _load_card_textures() -> void:
	_card_textures[CardType.Type.MOVEMENT] = load("res://assets/sprites/cards/card-move.png")
	_card_textures[CardType.Type.ATTACK]   = load("res://assets/sprites/cards/card-attack.png")
	_card_textures[CardType.Type.DEFENSE]  = load("res://assets/sprites/cards/card-defense.png")

## Retorna la textura correspondiente al tipo de carta
func _get_card_texture(type: int) -> Texture2D:
	return _card_textures.get(type, null)

## Renderiza un grupo de cartas del mismo tipo con stacking
##
## @param card_type: Tipo de carta del grupo
## @param indices: Array de índices de cartas en la mano
## @param y_offset: Posición Y donde dibujar el grupo
## @return: Altura ocupada por el grupo
func _render_card_group(card_type: int, indices: Array, y_offset: float) -> float:
	var count := indices.size()

	# Crear contenedor del grupo
	var group := Control.new()
	group.name = "Stack_%d" % card_type
	group.position = Vector2(0.0, y_offset)
	group.size = Vector2(
		card_width + (count - 1) * stack_offset,
		card_height + (count - 1) * stack_offset
	)
	add_child(group)

	# Renderizar cartas en el grupo (de atrás hacia adelante)
	for vi in range(count - 1, -1, -1):
		var hand_idx: int = indices[vi]
		_create_card_visual(group, hand_idx, card_type, vi)

	# Badge de conteo si hay múltiples cartas
	if count > 1:
		_create_count_badge(group, count)

	# Retornar altura ocupada por este grupo
	return card_height + (count - 1) * stack_offset + card_group_gap

## Crea el visual de una carta individual
func _create_card_visual(parent: Control, hand_idx: int, card_type: int, visual_index: int) -> void:
	var offset := float(visual_index) * stack_offset

	# Contenedor de la carta
	var card_ctrl := Control.new()
	card_ctrl.name = "Card_%d" % hand_idx
	card_ctrl.position = Vector2(offset, offset)
	card_ctrl.size = Vector2(card_width, card_height)
	parent.add_child(card_ctrl)

	# Textura de la carta
	var tex_rect := TextureRect.new()
	tex_rect.texture = _get_card_texture(card_type)
	tex_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_ctrl.add_child(tex_rect)

	# Glow de selección (inicialmente oculto)
	var glow := Panel.new()
	glow.name = "Glow"
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.visible = false
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var gs := StyleBoxFlat.new()
	gs.bg_color = Color(0, 0, 0, 0)
	gs.border_width_left = glow_border_width
	gs.border_width_right = glow_border_width
	gs.border_width_top = glow_border_width
	gs.border_width_bottom = glow_border_width
	gs.border_color = glow_color
	gs.corner_radius_top_left = glow_corner_radius
	gs.corner_radius_top_right = glow_corner_radius
	gs.corner_radius_bottom_left = glow_corner_radius
	gs.corner_radius_bottom_right = glow_corner_radius
	glow.add_theme_stylebox_override("panel", gs)
	card_ctrl.add_child(glow)

	# Botón transparente para detectar clicks
	var btn := Button.new()
	btn.flat = true
	btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	btn.pressed.connect(func(): _on_card_pressed(hand_idx, card_type))
	card_ctrl.add_child(btn)

## Crea el badge de conteo para stacks de múltiples cartas
func _create_count_badge(parent: Control, count: int) -> void:
	var badge := Label.new()
	badge.text = "x%d" % count
	badge.position = Vector2(CARD_W - 28.0, 4.0)
	badge.size = Vector2(28.0, 20.0)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	badge.add_theme_font_size_override("font_size", 14)
	parent.add_child(badge)

## Handler cuando se presiona una carta
func _on_card_pressed(hand_idx: int, card_type: int) -> void:
	card_tapped.emit(hand_idx, card_type)
