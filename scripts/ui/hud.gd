# res://scripts/ui/hud.gd
extends CanvasLayer

## HUD principal del juego
##
## Orquesta todos los componentes de UI: cartas, dados, botones, historial.
## Este archivo será refactorizado progresivamente para usar componentes externos.

# ═══════════════════════════════════════════════════════════════════════════
# IMPORTS - Los componentes UI usan class_name y están disponibles globalmente
# (DiceNode, HandPanel, InfoPanel, HistoryPanel, ActionPanel)
# ═══════════════════════════════════════════════════════════════════════════

# ═══════════════════════════════════════════════════════════════════════════
# SEÑALES
# ═══════════════════════════════════════════════════════════════════════════

signal card_played_by_ui(player: int, card_index: int)
signal discard_pass_requested(player: int)
signal defense_chosen(played_defense: bool, card_index: int)
signal movement_done_requested
signal placement_confirmed(player: int)
signal attack_card_pending(player: int, card_index: int)
signal attack_card_cancelled

# Scene-referenced nodes (TopBar stays in .tscn)
@onready var top_hand: HBoxContainer = $TopBar/TopHand
@onready var turn_label: Label = $TopBar/TurnLabel
@onready var turn_overlay: PanelContainer = $TurnOverlay
@onready var turn_overlay_label: Label = $TurnOverlay/Label

# --- Zone 1: Action buttons (x=0, w=240, below left card panel) ---
# (Ahora manejado por ActionPanel en escena)

# --- Right column info panel (x=910, y=480, w=242, h=168) ---
# Shared by dice/messages AND defense request
var _defense_card_index: int = -1

# Double-tap state
var _last_tapped_hand_idx: int = -1
var _last_tap_time: float = -1.0
const DOUBLE_TAP_SEC := 0.4

# Card system
var _card_scene: PackedScene
var _pending_card_index: int = -1
var _discard_mode: bool = false
var _selected_discard: Array[int] = []
var _placement_player: int = 0
var _placement_label: Label
var _fullscreen_btn: Button
var _flow_guide: FlowGuide
var _phase_stepper: HBoxContainer
var _stepper_cells: Array[PanelContainer] = []

# Scene-referenced components (instanciados en hud.tscn)
@onready var _hand_panel: HandPanel = $HandPanel
@onready var _info_panel: InfoPanel = $InfoPanel
@onready var _history_panel: HistoryPanel = $HistoryPanel
@onready var _action_panel: ActionPanel = $ActionPanel

# Deck panel (removed — deck counts were moved to the board overlay)

# Waiting overlay (online)
var _waiting_overlay: PanelContainer
var _turn_indicator: Label  # online-mode "Your Turn" / "" label

# --- Dice Roll Panel ---
var _roll_panel: PanelContainer
var _roll_node: DiceNode
var _roll_btn: Button
var _roll_cancel_btn: Button
var _roll_confirm_btn: Button
var _roll_type_label: Label
var _roll_pending_value: int = -1
var _roll_in_progress: bool = false
var _roll_was_cancelled: bool = false
var _roll_discard_mode: bool = false
signal _roll_completed

# Generation counters
var _turn_overlay_gen: int = 0

# Layout constants
# Board grid: 486×486, center at (575,324), grid top-left at (332,81)
const ZONE_Y      := 552.0   # bottom of left action zone
const ZONE_H      := 96.0
const BOARD_X     := 332.0   # board grid left edge
const BOARD_Y     := 81.0    # board grid top edge
const BOARD_SIZE  := 486.0   # grid width/height
const RIGHT_X     := 910.0   # right column start
const RIGHT_W     := 242.0   # right column width
const INFO_Y      := 480.0   # where info panel starts (below history)
const INFO_H      := 168.0   # info panel height

func _ready() -> void:
	_card_scene = load("res://scenes/cards/card.tscn")
	_create_placement_label()
	# _create_hand_panel() - Ahora instanciado en escena
	# _create_cards_zone() - Ahora reemplazado por ActionPanel en escena
	# _create_info_panel() - Ahora instanciado en escena
	# _create_history_panel() - Ahora instanciado en escena
	_create_waiting_overlay()
	_create_dice_roll_panel()
	_create_fullscreen_button()
	_create_flow_guide()
	_create_phase_stepper()
	# Reposition TopBar over the board's decorative top border so the turn
	# label (and P2's face-down cards) are actually visible; it was hidden
	# because it sat underneath the HistoryPanel at (0,0).
	var top_bar := $TopBar as Control
	top_bar.visible = true
	top_bar.set_anchors_preset(Control.PRESET_TOP_LEFT)  # scene had center-top anchors
	top_bar.position = Vector2(BOARD_X, 6.0)
	top_bar.size = Vector2(BOARD_SIZE, 64.0)
	# ── Pulido: fondo semi-transparente redondeado (paleta Selva Atardecer) ──
	var bar_style := StyleBoxFlat.new()
	bar_style.bg_color = UITheme.BG_OVERLAY
	bar_style.set_corner_radius_all(int(UITheme.RADIUS_MD))
	bar_style.set_border_width_all(1)
	bar_style.border_color = Color(UITheme.PRIMARY, 0.25)
	top_bar.add_theme_stylebox_override("panel", bar_style)
	top_bar.get_node("TurnLabel").horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	turn_label.add_theme_font_override("font", UITheme.font_title)
	turn_label.add_theme_font_size_override("font_size", UITheme.FS_BODY)
	turn_label.add_theme_color_override("font_color", UITheme.TEXT)
	turn_label.add_theme_color_override("font_outline_color", UITheme.OUTLINE)
	turn_label.add_theme_constant_override("outline_size", 6)
	move_child(top_bar, get_child_count() - 1)  # draw above HistoryPanel
	_connect_signals_components()  # Conectar señales de componentes
	_connect_signals()
	_action_panel.hide_all_buttons()
	turn_overlay.visible = false
	turn_overlay.position = Vector2(415, 284)
	turn_overlay.size = Vector2(320, 80)
	# ── TurnOverlay con estilo del theme ──
	var overlay_style := StyleBoxFlat.new()
	overlay_style.bg_color = UITheme.BG_OVERLAY
	overlay_style.set_corner_radius_all(int(UITheme.RADIUS_LG))
	overlay_style.set_border_width_all(2)
	overlay_style.border_color = UITheme.PRIMARY
	turn_overlay.add_theme_stylebox_override("panel", overlay_style)
	turn_overlay_label.add_theme_font_override("font", UITheme.font_title)
	turn_overlay_label.add_theme_font_size_override("font_size", UITheme.FS_H1)
	turn_overlay_label.add_theme_color_override("font_color", UITheme.PRIMARY)
	turn_overlay_label.add_theme_color_override("font_outline_color", UITheme.OUTLINE)
	turn_overlay_label.add_theme_constant_override("outline_size", 8)
	move_child(turn_overlay, get_child_count() - 1)
	move_child(_waiting_overlay, get_child_count() - 1)

func _connect_signals_components() -> void:
	# Conectar señales de componentes UI instanciados en escena
	_hand_panel.card_tapped.connect(_on_hand_card_tapped)
	_info_panel.defense_play_requested.connect(_on_defense_play_btn_pressed)
	_info_panel.defense_pass_requested.connect(_on_defense_pass_btn_pressed)
	_action_panel.discard_pass_requested.connect(_on_discard_pass_btn_pressed)
	_action_panel.done_requested.connect(_on_done_btn_pressed)
	_action_panel.placement_confirmed.connect(_on_placement_confirm_btn_pressed)

func _connect_signals() -> void:
	TurnManager.turn_started.connect(_on_turn_started)
	TurnManager.phase_changed.connect(_on_phase_changed)
	TurnManager.defense_requested.connect(_on_defense_requested)
	TurnManager.movement_rolled.connect(_on_movement_rolled)
	TurnManager.movement_points_changed.connect(_on_movement_points_changed)
	TurnManager.attack_resolved.connect(_on_attack_resolved)
	TurnManager.turn_ended.connect(_on_turn_ended_history)
	CardSystem.hand_changed.connect(_on_hand_changed)
	CardSystem.card_played.connect(_on_card_played_history)
	GameManager.game_over.connect(_on_game_over)
	if NetworkManager.is_online:
		NetworkManager.event_logged.connect(_on_event_logged_online)

# ─── Fullscreen ────────────────────────────────────────────────

## Botón flotante en la esquina superior derecha: alterna fullscreen
## (en web requiere gesto de usuario — el click del botón lo es)
func _create_fullscreen_button() -> void:
	_fullscreen_btn = Button.new()
	_fullscreen_btn.text = "⛶"
	_fullscreen_btn.tooltip_text = "Fullscreen / Windowed"
	_fullscreen_btn.focus_mode = Control.FOCUS_NONE
	_fullscreen_btn.position = Vector2(1152.0 - 44.0, 8.0)
	_fullscreen_btn.size = Vector2(36.0, 36.0)
	_fullscreen_btn.pressed.connect(_toggle_fullscreen)
	add_child(_fullscreen_btn)

func _toggle_fullscreen() -> void:
	var is_full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_WINDOWED if is_full
		else DisplayServer.WINDOW_MODE_FULLSCREEN)

# ─── Phase stepper (AGS A2) ────────────────────────────────────

## Chips [1 CARTA] → [2 ACCIÓN] → [3 FIN] en el TopBar: la fase actual
## resaltada amber, completadas en verde, futuras en gris tenue.
func _create_phase_stepper() -> void:
	_phase_stepper = HBoxContainer.new()
	_phase_stepper.add_theme_constant_override("separation", 6)
	var names := ["1 CARTA", "2 ACCIÓN", "3 FIN"]
	for i in 3:
		var cell := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(6)
		style.content_margin_left = 8
		style.content_margin_right = 8
		style.content_margin_top = 3
		style.content_margin_bottom = 3
		cell.add_theme_stylebox_override("panel", style)
		var lbl := Label.new()
		lbl.text = names[i]
		lbl.add_theme_font_override("font", UITheme.font_title)
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(lbl)
		_phase_stepper.add_child(cell)
		_stepper_cells.append(cell)
	# Insertar entre TurnLabel y TopHand dentro del TopBar
	$TopBar.add_child(_phase_stepper)
	$TopBar.move_child(_phase_stepper, 1)
	_phase_stepper.visible = false  # visible cuando empieza el juego

func _update_phase_stepper(phase: TurnManager.Phase) -> void:
	if _phase_stepper == null:
		return
	_phase_stepper.visible = GameManager.state == GameManager.State.PLAYING \
		or GameManager.state == GameManager.State.GAME_OVER
	var mid_label := "DEFENSA" if phase == TurnManager.Phase.RESOLVE_DEFENSE else "2 ACCIÓN"
	var states := []  # [done, active, done, active, done, active] por chip
	match phase:
		TurnManager.Phase.PLAY_CARD:
			states = ["future", "active", "future"]
		TurnManager.Phase.RESOLVE_MOVEMENT, TurnManager.Phase.RESOLVE_ATTACK, TurnManager.Phase.RESOLVE_DEFENSE:
			states = ["done", "active", "future"]
		TurnManager.Phase.END:
			states = ["done", "done", "active"]
	for i in 3:
		var cell := _stepper_cells[i]
		var style := cell.get_theme_stylebox("panel") as StyleBoxFlat
		var lbl: Label = cell.get_child(0)
		match states[i]:
			"done":
				style.bg_color = Color(UITheme.SUCCESS, 0.25)
				lbl.text = "✓ " + lbl.text.trim_prefix("✓ ")
				lbl.add_theme_color_override("font_color", UITheme.SUCCESS)
			"active":
				style.bg_color = UITheme.PRIMARY
				lbl.text = mid_label if i == 1 else lbl.text.trim_prefix("✓ ")
				lbl.add_theme_color_override("font_color", UITheme.BG_DEEP)
			"future":
				style.bg_color = UITheme.BG_RAISED
				lbl.text = lbl.text.trim_prefix("✓ ")
				lbl.add_theme_color_override("font_color", UITheme.TEXT_DISABLED)

# ─── FlowGuide (Action Guidance System) ────────────────────────

## CTA contextual: dice al jugador su siguiente acción en ≤ 8 palabras.
## Se actualiza desde los handlers existentes — sin flags duplicados.
func _create_flow_guide() -> void:
	_flow_guide = FlowGuide.new()
	_flow_guide.position = Vector2(BOARD_X, 6.0 + 64.0 + 4.0)
	_flow_guide.size = Vector2(BOARD_SIZE, 44.0)
	add_child(_flow_guide)

## Calcula el Step actual según el estado del juego y la UI.
## Fuente única: señales y estado ya existentes — sin flags nuevos.
func _update_flow_guide() -> void:
	if _flow_guide == null or not is_instance_valid(_flow_guide):
		return
	if GameManager.state == GameManager.State.GAME_OVER:
		_flow_guide.hide_guide()
		return
	if not NetworkManager.is_online and NetworkManager.my_player_slot != TurnManager.current_player \
			and GameManager.state == GameManager.State.PLAYING:
		# hot-seat: es el turno del otro jugador
		_flow_guide.set_step(FlowGuide.Step.IDLE)
		return
	if NetworkManager.is_online and NetworkManager.my_player_slot != TurnManager.current_player:
		_flow_guide.set_step(FlowGuide.Step.IDLE)
		return

	# Placement phase
	if GameManager.state == GameManager.State.PLACEMENT_P1 \
			or GameManager.state == GameManager.State.PLACEMENT_P2:
		var count: int = GameManager.placement_p1.size() \
			if _placement_player == 1 else GameManager.placement_p2.size()
		if count < 6:
			_flow_guide.set_step(FlowGuide.Step.PLACEMENT, "%d/6" % count)
			return

	# Fases de juego
	match TurnManager.phase:
		TurnManager.Phase.PLAY_CARD:
			if _roll_in_progress:
				_flow_guide.set_step(FlowGuide.Step.ROLL)
			elif _pending_card_index >= 0:
				_flow_guide.set_step(FlowGuide.Step.ATTACK_SELECT)
			elif _hand_is_defense_only():
				_flow_guide.set_step(FlowGuide.Step.DISCARD_ONLY)
			else:
				_flow_guide.set_step(FlowGuide.Step.PLAY_CARD)
		TurnManager.Phase.RESOLVE_MOVEMENT:
			if TurnManager.movement_points > 0:
				_flow_guide.set_step(FlowGuide.Step.MOVEMENT,
					"— %d pts" % TurnManager.movement_points)
			else:
				_flow_guide.set_step(FlowGuide.Step.MOVEMENT_DONE)
		TurnManager.Phase.RESOLVE_ATTACK:
			_flow_guide.set_step(FlowGuide.Step.ATTACK_TARGET)
		TurnManager.Phase.RESOLVE_DEFENSE:
			var defender := 2 if TurnManager.current_player == 1 else 1
			if NetworkManager.my_player_slot == defender or not NetworkManager.is_online:
				_flow_guide.set_step(FlowGuide.Step.DEFENSE)
				_flow_guide.set_urgent(true)
			else:
				_flow_guide.set_step(FlowGuide.Step.IDLE)
		TurnManager.Phase.END:
			_flow_guide.set_step(FlowGuide.Step.IDLE)

## true si la mano activa solo tiene DEFENSE (no jugable proactivamente)
func _hand_is_defense_only() -> bool:
	var slot: int = NetworkManager.my_player_slot if NetworkManager.is_online \
		else TurnManager.current_player
	var hand := CardSystem.get_hand(slot)
	if hand.is_empty():
		return false
	for type in hand:
		if type != CardType.Type.DEFENSE:
			return false
	return true

# ─── Zone helpers ──────────────────────────────────────────────

func _make_zone_panel(x: float, w: float, bg: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.position = Vector2(x, ZONE_Y)
	panel.size = Vector2(w, ZONE_H)
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	if x > 0.0:
		style.border_width_left = 1
		style.border_color = Color(0.35, 0.35, 0.35)
	panel.add_theme_stylebox_override("panel", style)
	return panel

# ─── Zone 1: Action buttons ────────────────────────────────────

# _create_cards_zone() - Eliminada, ahora se usa ActionPanel en escena

# ─── Right info panel: dice/messages + defense ─────────────────

# Funciones _create_* comentadas porque ahora los componentes están en la escena
# func _create_info_panel() - Ya no se usa
# func _create_hand_panel() - Ya no se usa
# func _create_history_panel() - Ya no se usa

# ─── Hand panel (card sprites on left) ─────────────────────────

func _on_hand_card_tapped(hand_idx: int, _card_type: CardType.Type) -> void:
	if _discard_mode:
		if hand_idx in _selected_discard:
			_selected_discard.erase(hand_idx)
		else:
			_selected_discard.append(hand_idx)
		_hand_panel.set_discard_selection(_selected_discard)
		if _selected_discard.size() > 0:
			show_discard_confirm(_selected_discard.size())
		else:
			hide_discard_confirm()
		return
	if TurnManager.phase != TurnManager.Phase.PLAY_CARD:
		return
	if NetworkManager.is_online and NetworkManager.my_player_slot != TurnManager.current_player:
		return
	var hand := CardSystem.get_hand(TurnManager.current_player)
	if hand_idx >= hand.size():
		return
	var actual_card_type: int = hand[hand_idx]
	if actual_card_type == CardType.Type.DEFENSE:
		_info_panel.show_message("Defense cards are reactive only")
		return
	if actual_card_type == CardType.Type.ATTACK and not _has_valid_attacker():
		_info_panel.show_message("No pawns adjacent to enemies")
		return
	if actual_card_type == CardType.Type.ATTACK:
		if _pending_card_index == hand_idx:
			# Toggle off: cancel attack card selection
			_pending_card_index = -1
			_last_tapped_hand_idx = -1
			_hand_panel.highlight_cards_of_type(-1)
			_action_panel.show_discard_pass()
			attack_card_cancelled.emit()
			return
		_pending_card_index = hand_idx
		_last_tapped_hand_idx = -1
		_hand_panel.highlight_cards_of_type(actual_card_type)
		attack_card_pending.emit(TurnManager.current_player, hand_idx)
		return
	if actual_card_type == CardType.Type.MOVEMENT:
		card_played_by_ui.emit(TurnManager.current_player, hand_idx)
		return
	var now := Time.get_ticks_msec() / 1000.0
	var is_double := hand_idx == _last_tapped_hand_idx \
		and _pending_card_index == hand_idx \
		and (now - _last_tap_time) < DOUBLE_TAP_SEC
	_last_tapped_hand_idx = hand_idx
	_last_tap_time = now
	if is_double:
		_pending_card_index = -1
		_last_tapped_hand_idx = -1
		_hand_panel.highlight_cards_of_type(-1)
		card_played_by_ui.emit(TurnManager.current_player, hand_idx)
	else:
		_pending_card_index = hand_idx
		_hand_panel.highlight_cards_of_type(actual_card_type)
		_info_panel.show_message("Tap again to play")

# ─── History panel (right column, top section) ─────────────────
# Ya no se crea dinámicamente, está instanciado en hud.tscn

# ─── Deck display (guard only — panel not shown) ───────────────

func _update_deck_display() -> void:
	pass

# ─── Waiting overlay (online multiplayer) ──────────────────────

func _create_waiting_overlay() -> void:
	_waiting_overlay = PanelContainer.new()
	_waiting_overlay.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_waiting_overlay.position = Vector2(BOARD_X, BOARD_Y)
	_waiting_overlay.size = Vector2(BOARD_SIZE, BOARD_SIZE)
	_waiting_overlay.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.12)
	_waiting_overlay.add_theme_stylebox_override("panel", style)
	_waiting_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_waiting_overlay)
	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_waiting_overlay.add_child(vbox)
	var lbl := Label.new()
	lbl.text = "Waiting for opponent…"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.75))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(lbl)

	# "Your Turn" indicator — shown at top-left when it IS my turn
	_turn_indicator = Label.new()
	_turn_indicator.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_turn_indicator.position = Vector2(BOARD_X + 8.0, BOARD_Y + 4.0)
	_turn_indicator.size = Vector2(200.0, 32.0)
	_turn_indicator.text = "Your Turn"
	_turn_indicator.add_theme_font_override("font", UITheme.font_title)
	_turn_indicator.add_theme_font_size_override("font_size", UITheme.FS_BODY)
	_turn_indicator.add_theme_color_override("font_color", UITheme.SUCCESS)
	_turn_indicator.add_theme_color_override("font_outline_color", UITheme.OUTLINE)
	_turn_indicator.add_theme_constant_override("outline_size", 6)
	_turn_indicator.visible = false
	add_child(_turn_indicator)

func _create_dice_roll_panel() -> void:
	_roll_panel = PanelContainer.new()
	_roll_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_roll_panel.position = Vector2(486.0, 190.0)
	_roll_panel.size = Vector2(180.0, 260.0)
	_roll_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.14, 0.97)
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.55, 0.55, 0.85, 1.0)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	_roll_panel.add_theme_stylebox_override("panel", style)
	add_child(_roll_panel)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 8)
	_roll_panel.add_child(vbox)

	_roll_type_label = Label.new()
	_roll_type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_roll_type_label.add_theme_font_size_override("font_size", 16)
	_roll_type_label.add_theme_color_override("font_color", Color(0.8, 0.8, 1.0, 1.0))
	vbox.add_child(_roll_type_label)

	_roll_node = DiceNode.new()
	_roll_node.custom_minimum_size = Vector2(80.0, 80.0)
	_roll_node.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(_roll_node)

	_roll_btn = Button.new()
	_roll_btn.text = "Roll!"
	_roll_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roll_btn.pressed.connect(_on_roll_btn_pressed)
	vbox.add_child(_roll_btn)

	_roll_confirm_btn = Button.new()
	_roll_confirm_btn.text = "Confirm Discard"
	_roll_confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roll_confirm_btn.visible = false
	_roll_confirm_btn.pressed.connect(_on_roll_confirm_btn_pressed)
	vbox.add_child(_roll_confirm_btn)

	_roll_cancel_btn = Button.new()
	_roll_cancel_btn.text = "Cancel"
	_roll_cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roll_cancel_btn.visible = false
	_roll_cancel_btn.pressed.connect(_on_roll_cancel_btn_pressed)
	vbox.add_child(_roll_cancel_btn)

func request_roll(die_sides: int, cancellable: bool = false) -> int:
	if _roll_in_progress:
		# Never assert here: a hard stop corrupts the roll pipeline. Report and
		# reject the new request instead so the caller can bail out cleanly.
		push_warning("[HUD] request_roll ignored: a roll is already in progress")
		return -1
	_roll_in_progress = true
	_roll_was_cancelled = false
	_roll_discard_mode = false
	_roll_pending_value = DiceRoller.roll(die_sides)
	_roll_type_label.text = "Roll 1d%d" % die_sides
	_roll_node.setup(die_sides)
	_roll_node.clear_result()
	_roll_node.visible = true
	_roll_btn.visible = true
	_roll_btn.disabled = false
	_roll_confirm_btn.visible = false
	_roll_cancel_btn.visible = cancellable
	_roll_panel.visible = true
	move_child(_roll_panel, get_child_count() - 1)
	await _roll_completed
	_roll_panel.visible = false
	_roll_in_progress = false
	if _roll_was_cancelled:
		return -1
	return _roll_pending_value

func _on_roll_btn_pressed() -> void:
	_roll_btn.disabled = true
	await _roll_node.play_animation(_roll_pending_value)
	_roll_completed.emit()

func _on_roll_cancel_btn_pressed() -> void:
	if _roll_discard_mode or _discard_mode:
		# Cancel discard: exit discard selection mode
		_roll_discard_mode = false
		_roll_panel.visible = false
		_discard_mode = false
		_selected_discard.clear()
		var active_player := NetworkManager.my_player_slot if NetworkManager.is_online \
			else TurnManager.current_player
		_rebuild_hand(active_player, CardSystem.get_hand(active_player))
		_action_panel.show_discard_pass()
	else:
		# Cancel dice roll
		_roll_was_cancelled = true
		_roll_panel.visible = false
		_roll_in_progress = false
		_roll_completed.emit()

func _on_roll_confirm_btn_pressed() -> void:
	if not _roll_discard_mode or not _discard_mode or not _is_my_action():
		return
	_roll_panel.visible = false
	_roll_discard_mode = false
	var indices: Array[int] = []
	indices.assign(_selected_discard)
	_discard_mode = false
	_selected_discard.clear()
	var active_player := NetworkManager.my_player_slot if NetworkManager.is_online \
		else TurnManager.current_player
	CardSystem.selective_discard(active_player, indices)
	_history_panel.mark_discard_pass(active_player, indices.size())
	discard_pass_requested.emit(active_player)

func show_discard_confirm(count: int) -> void:
	if _roll_in_progress:
		return
	_roll_discard_mode = true
	_roll_type_label.text = "Discard %d card(s)" % count
	_roll_node.visible = false
	_roll_btn.visible = false
	_roll_confirm_btn.text = "Confirm Discard (%d)" % count
	_roll_confirm_btn.visible = true
	_roll_cancel_btn.visible = true
	_roll_panel.visible = true
	move_child(_roll_panel, get_child_count() - 1)

func hide_discard_confirm() -> void:
	if _roll_discard_mode:
		_roll_panel.visible = false
		_roll_discard_mode = false

func show_opponent_roll(title: String, die_sides: int, value: int) -> void:
	_roll_type_label.text = title
	_roll_node.setup(die_sides)
	_roll_node.visible = true
	_roll_btn.visible = false
	_roll_confirm_btn.visible = false
	_roll_cancel_btn.visible = false
	_roll_panel.visible = true
	move_child(_roll_panel, get_child_count() - 1)
	await _roll_node.play_animation(value)
	_roll_panel.visible = false

func _update_waiting_overlay() -> void:
	if not NetworkManager.is_online:
		_waiting_overlay.visible = false
		if is_instance_valid(_turn_indicator):
			_turn_indicator.visible = false
		return
	var my_slot := NetworkManager.my_player_slot
	var is_my_turn := (my_slot == TurnManager.current_player)
	if TurnManager.phase == TurnManager.Phase.RESOLVE_DEFENSE:
		var defender := 2 if TurnManager.current_player == 1 else 1
		if my_slot == defender:
			_waiting_overlay.visible = false
			if is_instance_valid(_turn_indicator):
				_turn_indicator.text = "Defend!"
				_turn_indicator.visible = true
			return
	_waiting_overlay.visible = not is_my_turn
	if is_instance_valid(_turn_indicator):
		_turn_indicator.text = "Your Turn" if is_my_turn else ""
		_turn_indicator.visible = is_my_turn
		if is_my_turn:
			_pulse_in(_turn_indicator)

## Pop-in animado con bounce — feedback visual de cambio de estado
func _pulse_in(node: Control, duration: float = 0.35) -> void:
	node.pivot_offset = node.size / 2.0
	node.scale = Vector2(0.6, 0.6)
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "scale", Vector2.ONE, duration)

# ─── Placement label ───────────────────────────────────────────

func _create_placement_label() -> void:
	_placement_label = Label.new()
	_placement_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_placement_label.position = Vector2(BOARD_X, BOARD_Y + 8.0)
	_placement_label.size = Vector2(BOARD_SIZE, 40)
	_placement_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_placement_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_placement_label.visible = false
	add_child(_placement_label)

# ─── Turn / phase handlers ─────────────────────────────────────

func _on_turn_started(player: int) -> void:
	print("[HUD-DBG] turn_started player=%d my_slot=%d" % [player, NetworkManager.my_player_slot])
	# Defensive cleanup: never carry a dice popup into the next turn
	_roll_panel.visible = false
	_roll_in_progress = false
	turn_label.text = "Player %d's Turn" % player
	_rebuild_both_hands()
	_set_all_action_buttons_hidden()
	var is_my_turn := not NetworkManager.is_online or NetworkManager.my_player_slot == player
	if is_my_turn:
		_action_panel.show_discard_pass()
	_update_waiting_overlay()
	_update_flow_guide()

func _on_phase_changed(phase: TurnManager.Phase) -> void:
	_set_all_action_buttons_hidden()
	_action_panel.visible = true  # may have been hidden for the defense prompt
	_info_panel.hide_defense_request()
	# Clear stale info when entering phases that own the info panel; leave it
	# alone on END/RESOLVE_DEFENSE so attack results can fade naturally.
	if phase == TurnManager.Phase.PLAY_CARD or phase == TurnManager.Phase.RESOLVE_MOVEMENT:
		_info_panel.clear()
	_update_phase_stepper(phase)
	var is_my_turn := not NetworkManager.is_online \
		or NetworkManager.my_player_slot == TurnManager.current_player
	# DEBUG P2-buttons: confirmar is_my_turn y phase en cada phase_changed
	print("[HUD-DBG] phase_changed phase=%s current=%d my_slot=%d online=%s → is_my_turn=%s" % [
		phase, TurnManager.current_player, NetworkManager.my_player_slot,
		NetworkManager.is_online, is_my_turn])
	if is_my_turn:
		match phase:
			TurnManager.Phase.PLAY_CARD:
				_action_panel.show_discard_pass()
			TurnManager.Phase.RESOLVE_MOVEMENT:
				# "Done" cierra el movimiento; "Discard & Pass" renuncia al
				# resto del turno — siempre disponible como opción legal.
				_action_panel.show_done_and_discard()
			TurnManager.Phase.RESOLVE_ATTACK:
				# Renunciar al ataque (sin declarar objetivo) y pasar es
				# legal — Discard & Pass SIEMPRE está disponible.
				_action_panel.show_discard_pass()
			TurnManager.Phase.END:
				pass
		# Wizard (AGS A4): jerarquía visual del botón esperado por fase
		if phase == TurnManager.Phase.RESOLVE_MOVEMENT:
			_action_panel.set_wizard_focus("done")
		elif phase == TurnManager.Phase.PLAY_CARD 				or phase == TurnManager.Phase.RESOLVE_ATTACK:
			_action_panel.set_wizard_focus("discard")
	_update_waiting_overlay()
	_update_flow_guide()

func _on_movement_rolled(points: int) -> void:
	_info_panel.show_points(points)
	_update_flow_guide()
	_history_panel.add_detail("  Rolled %d pts" % points)

func _on_movement_points_changed(points_left: int) -> void:
	if TurnManager.phase == TurnManager.Phase.RESOLVE_MOVEMENT:
		_info_panel.show_points(points_left)
	_update_flow_guide()

func _on_defense_requested(_ap: Vector2i, _dp: Vector2i, die_sides: int) -> void:
	var defender := 2 if TurnManager.current_player == 1 else 1
	if NetworkManager.is_online and NetworkManager.my_player_slot != defender:
		return
	# AI handles its own defense - don't show UI
	if GameConfig.is_ai(defender):
		return
	var hand := CardSystem.get_hand(defender)
	_defense_card_index = -1
	for i in hand.size():
		if hand[i] == CardType.Type.DEFENSE:
			_defense_card_index = i
			break
	# The defense widgets render in the lower part of InfoPanel, which is
	# covered by the opaque ActionPanel — hide it and raise InfoPanel so the
	# defender can actually see and click "Play Defense Card" / "Pass".
	_action_panel.visible = false
	move_child(_info_panel, get_child_count() - 1)
	_info_panel.show_defense_request(defender, die_sides, _defense_card_index >= 0)
	_waiting_overlay.visible = false
	_update_flow_guide()

func _on_defense_play_btn_pressed() -> void:
	_info_panel.hide_defense_request()
	_action_panel.visible = true
	defense_chosen.emit(true, _defense_card_index)

func _on_defense_pass_btn_pressed() -> void:
	_info_panel.hide_defense_request()
	_action_panel.visible = true
	defense_chosen.emit(false, -1)

func _on_attack_resolved(_dp: Vector2i, pawn_survives: bool, attack_roll: int, defense_roll: int, attack_die_sides: int, defense_die_sides: int) -> void:
	_info_panel.show_attack_result(attack_roll, defense_roll, pawn_survives, attack_die_sides, defense_die_sides)
	if defense_die_sides > 0:
		var outcome := "Blocked!" if pawn_survives else "Hit!"
		_history_panel.add_detail("  1d%d=%d vs 1d%d=%d → %s" % [attack_die_sides, attack_roll, defense_die_sides, defense_roll, outcome])
	else:
		_history_panel.add_detail("  1d%d=%d → Hit! (undefended)" % [attack_die_sides, attack_roll])

# ─── Turn overlay ──────────────────────────────────────────────

func show_turn_overlay(player: int) -> void:
	turn_overlay_label.text = "Player %d's Turn" % player
	turn_overlay.visible = true
	_turn_overlay_gen += 1
	var gen := _turn_overlay_gen
	get_tree().create_timer(0.8).timeout.connect(func():
		if _turn_overlay_gen == gen:
			turn_overlay.visible = false
	)

# ─── Hand management ───────────────────────────────────────────

func _on_hand_changed(player: int, hand: Array) -> void:
	if NetworkManager.is_online:
		# Only refresh display when MY hand changes
		if player == NetworkManager.my_player_slot:
			_hand_panel.rebuild_hand(hand)
	else:
		_rebuild_hand(player, hand)
	_update_deck_display()

func _rebuild_both_hands() -> void:
	if NetworkManager.is_online:
		# In online mode always show only MY hand
		_hand_panel.rebuild_hand(CardSystem.get_hand(NetworkManager.my_player_slot))
	else:
		_rebuild_hand(1, CardSystem.get_hand(1))
		_rebuild_hand(2, CardSystem.get_hand(2))

func _rebuild_hand(player: int, hand: Array) -> void:
	var is_active := player == TurnManager.current_player
	if NetworkManager.is_online:
		is_active = (player == NetworkManager.my_player_slot)
	if is_active:
		_hand_panel.rebuild_hand(hand)

func _has_valid_attacker() -> bool:
	return GameManager.has_valid_attacker(TurnManager.current_player)

# ─── Button handlers ───────────────────────────────────────────

func _set_all_action_buttons_hidden() -> void:
	_action_panel.hide_all_buttons()
	_placement_label.visible = false
	_pending_card_index = -1
	_last_tapped_hand_idx = -1
	_discard_mode = false
	_selected_discard.clear()
	hide_discard_confirm()

func _is_my_action() -> bool:
	return not NetworkManager.is_online \
		or NetworkManager.my_player_slot == TurnManager.current_player

func _on_done_btn_pressed() -> void:
	if not _is_my_action():
		return
	movement_done_requested.emit()

func _on_discard_pass_btn_pressed() -> void:
	if not _is_my_action():
		return
	_discard_mode = true
	_selected_discard.clear()
	_action_panel.hide_all_buttons()
	_hand_panel.set_discard_selection(_selected_discard)
	# Show instructions + a Cancel escape hatch; the same panel hosts the
	# Confirm button that appears once cards are selected.
	if not _roll_in_progress:
		_roll_discard_mode = false
		_roll_type_label.text = "Tap cards to discard"
		_roll_node.visible = false
		_roll_btn.visible = false
		_roll_confirm_btn.visible = false
		_roll_cancel_btn.visible = true
		_roll_panel.visible = true
		move_child(_roll_panel, get_child_count() - 1)

# ─── Placement UI ──────────────────────────────────────────────

func show_placement_ui(player: int) -> void:
	_placement_player = player
	_set_all_action_buttons_hidden()
	turn_label.text = "Player %d" % player
	_placement_label.text = "Player %d — Place your pieces (0/6)" % player
	_placement_label.visible = true
	_action_panel.hide_all_buttons()

func update_placement_count(n: int) -> void:
	_placement_label.text = "Player %d — Place your pieces (%d/6)" % [_placement_player, n]
	if n == 6:
		_action_panel.show_placement_confirm()
		_action_panel.set_wizard_focus("placement")
	else:
		_action_panel.hide_all_buttons()

func hide_placement_ui() -> void:
	_placement_label.visible = false
	_action_panel.hide_all_buttons()

func _on_placement_confirm_btn_pressed() -> void:
	placement_confirmed.emit(_placement_player)

# ─── History ───────────────────────────────────────────────────

func _on_event_logged_online(text: String) -> void:
	_history_panel.add_event(text)

func _on_card_played_history(player: int, type: CardType.Type) -> void:
	_history_panel.start_turn_entry(player, type)

func _on_turn_ended_history(_player: int) -> void:
	_history_panel.finish_turn_entry()


# ─── Game over ─────────────────────────────────────────────────

func _on_game_over(winner: int) -> void:
	turn_overlay_label.text = "Player %d Wins!" % winner
	turn_overlay.visible = true
	_turn_overlay_gen += 1
	_set_all_action_buttons_hidden()
	_waiting_overlay.visible = false
	_show_game_over_panel(winner)

## Victory screen with exits — without it the player is stranded on the board
func _show_game_over_panel(winner: int) -> void:
	# Clear leftover popups (roll panel, tutorial) so only the victory shows
	_roll_panel.visible = false
	var panel := PanelContainer.new()
	panel.name = "GameOverPanel"
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.12, 0.95)
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = Color(1.0, 0.85, 0.3, 1.0)
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", style)
	panel.position = Vector2(416, 214)
	panel.size = Vector2(320, 220)
	add_child(panel)
	move_child(panel, get_child_count() - 1)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "🏆 Player %d Wins!" % winner
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4))
	vbox.add_child(title)

	var stats := Label.new()
	stats.text = "Pawns — P1: %d · P2: %d" % [GameManager.pawn_count[1], GameManager.pawn_count[2]]
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.add_theme_font_size_override("font_size", 14)
	stats.add_theme_color_override("font_color", Color(0.75, 0.75, 0.85))
	vbox.add_child(stats)

	var again_btn := Button.new()
	again_btn.text = "Play Again"
	again_btn.pressed.connect(func():
		panel.queue_free()
		turn_overlay.visible = false
		get_tree().reload_current_scene())
	vbox.add_child(again_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Main Menu"
	menu_btn.pressed.connect(func():
		panel.queue_free()
		UITheme.change_scene_faded("res://scenes/ui/lobby.tscn"))
	vbox.add_child(menu_btn)
