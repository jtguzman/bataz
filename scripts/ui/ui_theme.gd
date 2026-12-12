extends Node
## UITheme — sistema de diseño global de Bataz.
## Paleta, Theme compartido, fuentes y helpers de estilo.
## Autoload: UITheme

# ═══════════════════════════════════════════════════════════════════════════
# PALETA "Selva Atardecer" — coherente con el arte del tablero
# ═══════════════════════════════════════════════════════════════════════════

const BG_DEEP := Color("1a1410")        # fondo principal
const BG_SURFACE := Color("2a2018")     # paneles/cards
const BG_RAISED := Color("3a2d20")      # elementos elevados
const BG_OVERLAY := Color(0.10, 0.08, 0.06, 0.85)

const PRIMARY := Color("e8a33d")        # amber — botones primarios, acentos
const PRIMARY_DARK := Color("b07a25")
const SECONDARY := Color("4acce0")      # teal — selección, links
const SUCCESS := Color("52c77a")
const DANGER := Color("e05252")
const WARNING := Color("e0a030")

const TEXT := Color("f5ede0")           # texto principal (crema)
const TEXT_DIM := Color("b8a890")       # texto secundario
const TEXT_DISABLED := Color("6a5d4d")
const OUTLINE := Color("0d0a07")

const P1_COLOR := Color("52c77a")       # jugador 1
const P2_COLOR := Color("e05252")       # jugador 2

# Radio de esquinas consistente
const RADIUS_SM := 6.0
const RADIUS_MD := 12.0
const RADIUS_LG := 18.0

# ═══════════════════════════════════════════════════════════════════════════
# FUENTES
# ═══════════════════════════════════════════════════════════════════════════

var font_body: FontFile
var font_title: FontFile

# Tamaños tipográficos
const FS_TITLE := 42
const FS_H1 := 28
const FS_H2 := 22
const FS_BODY := 17
const FS_SMALL := 14
const FS_TINY := 12

# ═══════════════════════════════════════════════════════════════════════════
# THEME COMPARTIDO
# ═══════════════════════════════════════════════════════════════════════════

var theme: Theme

func _ready() -> void:
	_load_fonts()
	theme = _build_theme()
	# Aplicar el theme a la raíz — toda la UI lo hereda
	get_tree().root.theme = theme

func _load_fonts() -> void:
	font_body = load("res://assets/fonts/NotoSans-Regular.ttf")
	font_title = load("res://assets/fonts/NotoSans-Bold.ttf")

func _build_theme() -> Theme:
	var t := Theme.new()

	# ── Fuentes globales ──
	t.default_font = font_body
	t.default_font_size = FS_BODY

	# ── Label ──
	t.set_font("font", "Label", font_body)
	t.set_color("font_color", "Label", TEXT)

	# ── Button ──
	var btn_normal := _button_style(BG_RAISED, PRIMARY_DARK, RADIUS_MD)
	var btn_hover := _button_style(PRIMARY_DARK, PRIMARY, RADIUS_MD)
	var btn_pressed := _button_style(BG_DEEP, PRIMARY_DARK, RADIUS_MD)
	var btn_disabled := _button_style(BG_SURFACE, TEXT_DISABLED, RADIUS_MD)
	var btn_focus := _button_style(BG_RAISED, SECONDARY, RADIUS_MD)
	btn_focus.set_border_width_all(2)

	t.set_stylebox("normal", "Button", btn_normal)
	t.set_stylebox("hover", "Button", btn_hover)
	t.set_stylebox("pressed", "Button", btn_pressed)
	t.set_stylebox("disabled", "Button", btn_disabled)
	t.set_stylebox("focus", "Button", btn_focus)
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", TEXT_DIM)
	t.set_color("font_disabled_color", "Button", TEXT_DISABLED)
	t.set_font("font", "Button", font_title)
	t.set_font_size("font_size", "Button", FS_BODY)

	# ── PanelContainer / Panel ──
	var panel := _panel_style(BG_SURFACE, RADIUS_LG)
	var panel_dark := _panel_style(BG_OVERLAY, RADIUS_MD)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel_dark)

	# ── LineEdit ──
	var le := _panel_style(BG_DEEP, RADIUS_SM)
	le.set_border_width_all(1)
	le.border_color = BG_RAISED
	var le_focus := _panel_style(BG_DEEP, RADIUS_SM)
	le_focus.set_border_width_all(2)
	le_focus.border_color = SECONDARY
	t.set_stylebox("normal", "LineEdit", le)
	t.set_stylebox("focus", "LineEdit", le_focus)
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("caret_color", "LineEdit", PRIMARY)
	t.set_color("font_placeholder_color", "LineEdit", TEXT_DISABLED)

	# ── HSlider / VSlider ──
	var slider_bg := _panel_style(BG_DEEP, 4.0)
	slider_bg.content_margin_top = 6
	slider_bg.content_margin_bottom = 6
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = PRIMARY
	grabber.set_corner_radius_all(8)
	grabber.set_content_margin_all(8)
	t.set_stylebox("slider", "HSlider", slider_bg)
	t.set_stylebox("grabber_area", "HSlider", btn_hover)
	t.set_stylebox("grabber_area_highlight", "HSlider", btn_hover)
	t.set_stylebox("slider", "VSlider", slider_bg)
	t.set_stylebox("grabber_area", "VSlider", btn_hover)

	# ── CheckBox ──
	t.set_color("font_color", "CheckBox", TEXT)

	# ── Tooltip ──
	var tip := _panel_style(BG_DEEP, RADIUS_SM)
	tip.set_border_width_all(1)
	tip.border_color = PRIMARY_DARK
	tip.content_margin_left = 10
	tip.content_margin_right = 10
	tip.content_margin_top = 6
	tip.content_margin_bottom = 6
	t.set_stylebox("panel", "TooltipPanel", tip)
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_font_size("font_size", "TooltipLabel", FS_SMALL)

	return t

# ═══════════════════════════════════════════════════════════════════════════
# HELPERS DE ESTILO
# ═══════════════════════════════════════════════════════════════════════════

func _button_style(bg: Color, border: Color, radius: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(int(radius))
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s

func _panel_style(bg: Color, radius: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(int(radius))
	s.shadow_color = Color(0, 0, 0, 0.4)
	s.shadow_size = 8
	s.shadow_offset = Vector2(0, 4)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s

## Panel elevado con estilo del sistema — helper de una línea
func styled_panel(radius: float = RADIUS_LG) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _panel_style(BG_SURFACE, radius))
	return p

## Botón primario con acento amber
func primary_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_stylebox_override("normal", _button_style(PRIMARY, BG_DEEP, RADIUS_MD))
	b.add_theme_stylebox_override("hover", _button_style(PRIMARY_DARK, PRIMARY, RADIUS_MD))
	b.add_theme_color_override("font_color", BG_DEEP)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_font_override("font", font_title)
	return b

## Título con outline y fuente bold
func title_label(text: String, size: int = FS_TITLE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font_title)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", TEXT)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", OUTLINE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

# ═══════════════════════════════════════════════════════════════════════════
# TRANSICIONES DE ESCENA — fade global
# ═══════════════════════════════════════════════════════════════════════════

var _fade_rect: ColorRect

func _ensure_fade_layer() -> void:
	if _fade_rect and is_instance_valid(_fade_rect):
		return
	_fade_rect = ColorRect.new()
	_fade_rect.color = BG_DEEP
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.z_index = 100
	get_tree().root.add_child.call_deferred(_fade_rect)

## Cambia de escena con fade out → load → fade in
func change_scene_faded(path: String, duration: float = 0.35) -> void:
	print("[UITHEME-DBG] change_scene_faded inicio: %s" % path)
	_ensure_fade_layer()
	_fade_rect.visible = true
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(_fade_rect, "modulate:a", 1.0, duration * 0.5)
	await tw.finished
	print("[UITHEME-DBG] fade_out completo, change_scene")
	get_tree().change_scene_to_file(path)
	var tw2 := create_tween()
	tw2.tween_property(_fade_rect, "modulate:a", 0.0, duration * 0.5)
	await tw2.finished
	_fade_rect.visible = false
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	print("[UITHEME-DBG] change_scene_faded fin, scene=%s" % [
		get_tree().current_scene.name if get_tree().current_scene else "NULL"])

## Pulso de entrada para nodes (escala 0.8 → 1.0 con bounce)
func pop_in(node: Control, duration: float = 0.35) -> void:
	node.pivot_offset = node.size / 2.0
	node.scale = Vector2(0.8, 0.8)
	node.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "scale", Vector2.ONE, duration)
	tw.tween_property(node, "modulate:a", 1.0, duration * 0.6)

## Micro-interacción: botón late suavemente al hover
func hover_pulse(btn: Button) -> void:
	btn.pivot_offset = btn.size / 2.0
	btn.mouse_entered.connect(func():
		var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2(1.05, 1.05), 0.15)
	)
	btn.mouse_exited.connect(func():
		var tw := create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.15)
	)
