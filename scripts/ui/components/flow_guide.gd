extends PanelContainer
class_name FlowGuide

## FlowGuide — CTA contextual persistente del Action Guidance System.
## Dice al jugador su siguiente acción en ≤ 8 palabras, sincronizado con
## las señales existentes del HUD (fuente única de verdad).
##
## Uso en hud.gd:
##   _flow_guide = FlowGuide.new()  (o escena)
##   add_child(_flow_guide)
##   _flow_guide.set_step(FlowGuide.Step.PLAY_CARD, 3)  # 3 = puntos restantes
##
## El panel es semitransparente, 44px de alto, bajo el TopBar (zona muerta).

enum Step {
	IDLE,          # espera / no mi turno
	PLAY_CARD,     # juega una carta de tu mano
	DISCARD_ONLY,  # solo tienes DEFENSE — descarta y pasa
	ROLL,          # tira el dado
	MOVEMENT,      # mueve tus peones (N pts)
	MOVEMENT_DONE, # toca Done para terminar
	ATTACK_SELECT, # toca tu carta ATTACK otra vez
	ATTACK_TARGET, # elige el peón enemigo
	DEFENSE,       # ¡defiende!
	PLACEMENT,     # coloca tus peones (N/6)
}

const ICONS := {
	Step.IDLE: "⏳",
	Step.PLAY_CARD: "🎴",
	Step.DISCARD_ONLY: "🗑️",
	Step.ROLL: "🎲",
	Step.MOVEMENT: "🏃",
	Step.MOVEMENT_DONE: "✅",
	Step.ATTACK_SELECT: "⚔️",
	Step.ATTACK_TARGET: "🎯",
	Step.DEFENSE: "🛡️",
	Step.PLACEMENT: "📍",
}

const TEXTS := {
	Step.IDLE: "Turno del oponente…",
	Step.PLAY_CARD: "Juega una carta de tu mano",
	Step.DISCARD_ONLY: "Descarta y pasa el turno",
	Step.ROLL: "Tira el dado",
	Step.MOVEMENT: "Mueve tus peones",
	Step.MOVEMENT_DONE: "Toca Done para terminar",
	Step.ATTACK_SELECT: "Toca tu carta ATTACK otra vez",
	Step.ATTACK_TARGET: "Elige el peón enemigo a atacar",
	Step.DEFENSE: "¡Defiende! Juega DEFENSE o pasa",
	Step.PLACEMENT: "Coloca tus peones",
}

var _icon_label: Label
var _text_label: Label
var _current_step: Step = Step.IDLE
var _current_detail: String = ""
var _slide_tween: Tween

# ═══════════════════════════════════════════════════════════════════════════
# SETUP
# ═══════════════════════════════════════════════════════════════════════════

func _ready() -> void:
	custom_minimum_size = Vector2(486.0, 44.0)
	_build_panel()
	visible = false
	modulate.a = 0.0

func _build_panel() -> void:
	# Estilo: BG_SURFACE del theme, borde amber tenue, esquinas MD
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.16, 0.12, 0.09, 0.92)
	style.set_corner_radius_all(10)
	style.set_border_width_all(1)
	style.border_color = Color(0.91, 0.64, 0.24, 0.45)
	add_theme_stylebox_override("panel", style)

	var hbox := HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.add_theme_constant_override("separation", 12)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(hbox)

	_icon_label = Label.new()
	_icon_label.add_theme_font_size_override("font_size", 22)
	hbox.add_child(_icon_label)

	_text_label = Label.new()
	_text_label.add_theme_font_override("font", UITheme.font_title)
	_text_label.add_theme_font_size_override("font_size", 18)
	_text_label.add_theme_color_override("font_color", UITheme.TEXT)
	_text_label.add_theme_color_override("font_outline_color", UITheme.OUTLINE)
	_text_label.add_theme_constant_override("outline_size", 4)
	hbox.add_child(_text_label)

# ═══════════════════════════════════════════════════════════════════════════
# API PÚBLICA
# ═══════════════════════════════════════════════════════════════════════════

## Cambia el paso actual con animación slide. detail añade contexto
## (ej: "— 3 pts" en MOVEMENT, "2/6" en PLACEMENT).
func set_step(step: Step, detail: String = "") -> void:
	if step == _current_step and detail == _current_detail:
		return
	_current_step = step
	_current_detail = detail
	var text: String = TEXTS.get(step, "")
	if detail != "":
		text += "  " + detail
	_icon_label.text = ICONS.get(step, "")
	_text_label.text = text
	_show_with_slide()

## Oculta el panel (transición de escena o fin de partida)
func hide_guide() -> void:
	_current_step = Step.IDLE
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.2)
	await tw.finished
	visible = false

## Resalta el panel con urgencia (defense prompt, 0 puntos restantes)
func set_urgent(urgent: bool) -> void:
	var style := get_theme_stylebox("panel") as StyleBoxFlat
	if style == null:
		return
	var tw := create_tween()
	tw.tween_property(style, "border_color",
		Color(0.88, 0.32, 0.32, 0.9) if urgent else Color(0.91, 0.64, 0.24, 0.45),
		0.25)

# ═══════════════════════════════════════════════════════════════════════════
# ANIMACIÓN
# ═══════════════════════════════════════════════════════════════════════════

func _show_with_slide() -> void:
	visible = true
	if _slide_tween and _slide_tween.is_valid():
		_slide_tween.kill()
	_slide_tween = create_tween().set_parallel(true)
	_slide_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_slide_tween.tween_property(self, "modulate:a", 1.0, 0.2)
	# Slide desde arriba (viene del TopBar) — offset local
	_slide_tween.tween_property(self, "position:y", position.y, 0.25)\
		.from(position.y - 12.0)
