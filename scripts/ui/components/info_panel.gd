# res://scripts/ui/components/info_panel.gd
class_name InfoPanel extends PanelContainer

## Panel de información (derecha inferior) que muestra dados y mensajes
##
## Características:
## - Muestra resultados de dados (tipo y valor)
## - Muestra mensajes temporales al jugador
## - UI de solicitud de defensa (cuando un pawn es atacado)
## - Auto-limpieza de mensajes con timer
##
## Uso:
## ```gdscript
## var info_panel := InfoPanel.new()
## info_panel.position = Vector2(910, 480)
## info_panel.size = Vector2(242, 168)
## add_child(info_panel)
## info_panel.show_dice("1d6", 4)
## info_panel.defense_play_requested.connect(_on_defense_play)
## ```

# ═══════════════════════════════════════════════════════════════════════════
# SEÑALES
# ═══════════════════════════════════════════════════════════════════════════

## Se emite cuando el jugador elige jugar una carta de defensa
signal defense_play_requested()

## Se emite cuando el jugador elige pasar (no defender)
signal defense_pass_requested()

# ═══════════════════════════════════════════════════════════════════════════
# VARIABLES
# ═══════════════════════════════════════════════════════════════════════════

## Referencias a nodos de la escena (editables en Inspector)
@onready var _dice_type_label: Label = $VBox/DiceTypeLabel
@onready var _dice_result_label: Label = $VBox/DiceResultLabel
@onready var _defense_title: Label = $VBox/DefenseTitle
@onready var _defense_play_btn: Button = $VBox/DefensePlayBtn
@onready var _defense_pass_btn: Button = $VBox/DefensePassBtn

## Generación para limpiar mensajes obsoletos
var _message_gen: int = 0

# ═══════════════════════════════════════════════════════════════════════════
# FUNCIONES PÚBLICAS
# ═══════════════════════════════════════════════════════════════════════════

func _ready() -> void:
	# Estilo del panel
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.15)
	style.border_width_top = 1
	style.border_color = Color(0.35, 0.35, 0.35)
	add_theme_stylebox_override("panel", style)

	# Conectar señales de botones
	_defense_play_btn.pressed.connect(func(): defense_play_requested.emit())
	_defense_pass_btn.pressed.connect(func(): defense_pass_requested.emit())

## Muestra el resultado de un dado con auto-limpieza después de 1.5s
##
## @param die_label: Descripción del dado (ej: "1d6", "1d20")
## @param result: Valor tirado
func show_dice(die_label: String, result: int) -> void:
	_dice_type_label.text = die_label
	_dice_result_label.text = str(result)
	_message_gen += 1
	var gen := _message_gen
	get_tree().create_timer(1.5).timeout.connect(func():
		if _message_gen == gen:
			_dice_type_label.text = ""
			_dice_result_label.text = ""
	)

## Muestra un mensaje temporal con auto-limpieza después de 2.0s
##
## @param msg: Mensaje a mostrar
func show_message(msg: String) -> void:
	_dice_type_label.text = msg
	_dice_result_label.text = ""
	_message_gen += 1
	var gen := _message_gen
	get_tree().create_timer(2.0).timeout.connect(func():
		if _message_gen == gen:
			_dice_type_label.text = ""
			_dice_result_label.text = ""
	)

## Shows the movement points budget persistently (does not auto-fade).
## Cleared by clear() when the phase changes.
func show_points(points: int) -> void:
	_dice_type_label.text = "Movement points"
	_dice_result_label.text = str(points)
	_message_gen += 1  # invalidate any pending fade timer

## Shows the result of an attack (ataque vs defensa)
##
## @param attack_roll: Valor del dado de ataque
## @param defense_roll: Valor del dado de defensa (0 si no se defendió)
## @param pawn_survives: true si el pawn sobrevivió
## @param attack_die_sides: Lados del dado de ataque
## @param defense_die_sides: Lados del dado de defensa (0 si no se defendió)
func show_attack_result(attack_roll: int, defense_roll: int, pawn_survives: bool, attack_die_sides: int, defense_die_sides: int) -> void:
	if defense_roll > 0:
		_dice_type_label.text = "ATK %d vs DEF %d" % [attack_roll, defense_roll]
		_dice_result_label.text = "Blocked!" if pawn_survives else "Hit!"
	else:
		_dice_type_label.text = "ATK %d" % attack_roll
		_dice_result_label.text = "Hit!"

	_message_gen += 1
	var gen := _message_gen
	get_tree().create_timer(2.0).timeout.connect(func():
		if _message_gen == gen:
			_dice_type_label.text = ""
			_dice_result_label.text = ""
	)

## Muestra la UI de solicitud de defensa
##
## @param defender: Número del jugador defensor (1 o 2)
## @param die_sides: Lados del dado de ataque
## @param has_defense_card: true si el defensor tiene carta de defensa
func show_defense_request(defender: int, die_sides: int, has_defense_card: bool) -> void:
	_defense_title.text = "P%d – Defend? (ATK: 1d%d)" % [defender, die_sides]
	_defense_title.visible = true
	_defense_play_btn.visible = has_defense_card
	_defense_pass_btn.visible = true

## Oculta la UI de solicitud de defensa
func hide_defense_request() -> void:
	_defense_title.visible = false
	_defense_play_btn.visible = false
	_defense_pass_btn.visible = false

## Limpia todos los mensajes y oculta defense UI
func clear() -> void:
	_dice_type_label.text = ""
	_dice_result_label.text = ""
	hide_defense_request()
	_message_gen += 1
