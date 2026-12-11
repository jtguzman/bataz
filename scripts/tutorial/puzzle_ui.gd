# res://scripts/tutorial/puzzle_ui.gd
extends CanvasLayer

## UI overlay for tutorial puzzles showing objective, hints, and restart option

signal hint_requested
signal restart_requested
signal back_to_menu_requested

var objective_panel: PanelContainer
var title_label: Label
var objective_label: Label
var turn_label: Label
var hint_button: Button
var restart_button: Button
var back_button: Button

var _current_puzzle: TutorialPuzzle = null

func _ready() -> void:
	# UI will be built by build_ui_fallback()
	pass

## Set the current puzzle and update UI
func set_puzzle(puzzle: TutorialPuzzle) -> void:
	_current_puzzle = puzzle
	if title_label:
		title_label.text = "Puzzle: %s" % puzzle.title
	if objective_label:
		objective_label.text = puzzle.objective
	if turn_label:
		turn_label.visible = puzzle.max_turns > 0
		if puzzle.max_turns > 0:
			turn_label.text = "Turn: 1 / %d" % puzzle.max_turns

## Update turn counter
func update_turn_count(current: int, max_turns: int) -> void:
	if not turn_label:
		return
	if max_turns > 0:
		turn_label.text = "Turn: %d / %d" % [current, max_turns]
		turn_label.visible = true
	else:
		turn_label.visible = false

## Show a hint in a popup
func show_hint(hint_text: String) -> void:
	var popup := AcceptDialog.new()
	popup.dialog_text = hint_text
	popup.title = "Hint"
	popup.min_size = Vector2(400, 200)
	add_child(popup)
	popup.popup_centered()
	await popup.confirmed
	popup.queue_free()

## Show victory screen with stars
func show_victory_screen(stars: int, puzzle_title: String) -> void:
	var overlay := Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.0, 0.0, 0.0, 0.7)
	overlay.add_child(bg)

	var panel := PanelContainer.new()
	panel.position = Vector2(400, 200)
	panel.size = Vector2(352, 248)
	overlay.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 20)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "Puzzle Complete!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	vbox.add_child(title)

	var star_label := Label.new()
	star_label.text = "★".repeat(stars) + "☆".repeat(3 - stars)
	star_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	star_label.add_theme_font_size_override("font_size", 48)
	star_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.0))
	vbox.add_child(star_label)

	var subtitle := Label.new()
	subtitle.text = puzzle_title
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	vbox.add_child(subtitle)

	# Auto-close after 2 seconds
	await get_tree().create_timer(2.0).timeout
	overlay.queue_free()

## Show failure message
func show_failure_message() -> void:
	var popup := AcceptDialog.new()
	popup.dialog_text = "Turn limit exceeded!\n\nTry a different approach."
	popup.title = "Puzzle Failed"
	popup.ok_button_text = "Try Again"
	popup.min_size = Vector2(350, 150)
	add_child(popup)
	popup.popup_centered()
	await popup.confirmed
	popup.queue_free()

func _on_hint_pressed() -> void:
	hint_requested.emit()

func _on_restart_pressed() -> void:
	restart_requested.emit()

func _on_back_pressed() -> void:
	back_to_menu_requested.emit()

## Build UI dynamically if scene doesn't exist (fallback)
func build_ui_fallback() -> void:
	# Objective panel (top-left)
	objective_panel = PanelContainer.new()
	objective_panel.position = Vector2(20, 20)
	objective_panel.custom_minimum_size = Vector2(400, 160)
	add_child(objective_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	objective_panel.add_child(vbox)

	title_label = Label.new()
	title_label.text = "Puzzle: Loading..."
	title_label.add_theme_font_size_override("font_size", 20)
	vbox.add_child(title_label)

	objective_label = Label.new()
	objective_label.text = "Objective: ..."
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(objective_label)

	turn_label = Label.new()
	turn_label.text = "Turn: 1 / 1"
	turn_label.visible = false
	vbox.add_child(turn_label)

	hint_button = Button.new()
	hint_button.text = "Show Hint"
	hint_button.pressed.connect(_on_hint_pressed)
	vbox.add_child(hint_button)

	# Restart button (top-right)
	restart_button = Button.new()
	restart_button.text = "Restart"
	restart_button.position = Vector2(1000, 20)
	restart_button.size = Vector2(120, 40)
	restart_button.pressed.connect(_on_restart_pressed)
	add_child(restart_button)

	# Back button (top-right, next to restart)
	back_button = Button.new()
	back_button.text = "Back to Menu"
	back_button.position = Vector2(850, 20)
	back_button.size = Vector2(140, 40)
	back_button.pressed.connect(_on_back_pressed)
	add_child(back_button)
