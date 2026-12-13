# res://scripts/ui/components/action_panel.gd
class_name ActionPanel extends PanelContainer

## Panel de botones de acción del jugador
##
## Contiene tres botones principales:
## - Discard & Pass: Descartar cartas y pasar turno
## - Done: Confirmar acción (movimiento o ataque)
## - Confirm Placement: Confirmar posición inicial de peones
##
## Uso:
## ```gdscript
## var action_panel := ActionPanel.new()
## action_panel.position = Vector2(0, 552)
## add_child(action_panel)
## action_panel.discard_pass_requested.connect(_on_discard_pass)
## action_panel.done_requested.connect(_on_done)
## action_panel.placement_confirmed.connect(_on_placement_confirmed)
## ```

# ═══════════════════════════════════════════════════════════════════════════
# SEÑALES
# ═══════════════════════════════════════════════════════════════════════════

## Se emite cuando el jugador presiona "Discard & Pass"
signal discard_pass_requested

## Se emite cuando el jugador presiona "Done"
signal done_requested

## Se emite cuando el jugador presiona "Confirm Placement"
signal placement_confirmed

# ═══════════════════════════════════════════════════════════════════════════
# NODOS
# ═══════════════════════════════════════════════════════════════════════════

@onready var discard_pass_btn: Button = $VBox/DiscardPassBtn
@onready var done_btn: Button = $VBox/DoneBtn
@onready var placement_confirm_btn: Button = $VBox/PlacementConfirmBtn

# ═══════════════════════════════════════════════════════════════════════════
# FUNCIONES PÚBLICAS
# ═══════════════════════════════════════════════════════════════════════════

func _ready() -> void:
	# Configurar estilo del panel
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.10, 0.10)
	add_theme_stylebox_override("panel", style)

	# Conectar señales de botones
	discard_pass_btn.pressed.connect(func(): discard_pass_requested.emit())
	done_btn.pressed.connect(func(): done_requested.emit())
	placement_confirm_btn.pressed.connect(func(): placement_confirmed.emit())

## Oculta todos los botones de acción
func hide_all_buttons() -> void:
	discard_pass_btn.visible = false
	done_btn.visible = false
	placement_confirm_btn.visible = false

## Muestra solo el botón "Discard & Pass"
func show_discard_pass() -> void:
	hide_all_buttons()
	discard_pass_btn.visible = true

## Muestra solo el botón "Done"
func show_done() -> void:
	hide_all_buttons()
	done_btn.visible = true

## Muestra "Done" y "Discard & Pass"
func show_done_and_discard() -> void:
	discard_pass_btn.visible = true
	done_btn.visible = true
	placement_confirm_btn.visible = false

## Muestra solo el botón "Confirm Placement"
func show_placement_confirm() -> void:
	hide_all_buttons()
	placement_confirm_btn.visible = true

# ═══════════════════════════════════════════════════════════════════════════
# WIZARD — jerarquía visual del botón activo (AGS A4)
# ═══════════════════════════════════════════════════════════════════════════

## Resalta el botón de la acción esperada (borde amber + tamaño) y atenúa
## los demás. El jugador distingue a simple vista dónde hacer clic.
func set_wizard_focus(active: String) -> void:
	var buttons := {
		"discard": discard_pass_btn,
		"done": done_btn,
		"placement": placement_confirm_btn,
	}
	for key in buttons:
		var btn: Button = buttons[key]
		if not btn.visible:
			continue
		if key == active:
			_apply_wizard_style(btn, true)
			btn.pivot_offset = btn.size / 2.0
			btn.scale = Vector2(1.08, 1.08)
		else:
			_apply_wizard_style(btn, false)
			btn.modulate.a = 0.55
			btn.scale = Vector2.ONE

## Borde amber 3px para el botón activo; tenue para el resto
func _apply_wizard_style(btn: Button, active: bool) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = UITheme.PRIMARY if active else UITheme.BG_RAISED
	style.set_corner_radius_all(int(UITheme.RADIUS_MD))
	style.set_border_width_all(3 if active else 1)
	style.border_color = UITheme.BG_DEEP if active else UITheme.PRIMARY_DARK
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)
	btn.add_theme_color_override("font_color",
		UITheme.BG_DEEP if active else UITheme.TEXT_DIM)
	btn.modulate.a = 1.0 if active else 0.55
	btn.scale = Vector2.ONE
