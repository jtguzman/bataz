# res://scripts/tutorial/tutorial_overlay.gd
extends CanvasLayer

## Visual overlay for tutorial instructions

var _instruction_panel: PanelContainer
var _instruction_label: RichTextLabel
var _skip_button: Button
var _continue_button: Button

func _ready() -> void:
	layer = 100  # On top of everything
	_build_ui()
	visible = false

	TutorialManager.tutorial_completed.connect(_on_tutorial_completed)
	TutorialManager.tutorial_skipped.connect(_on_tutorial_skipped)

func _build_ui() -> void:
	# Semi-transparent backdrop — purely decorative, must not eat clicks on the
	# HUD underneath (it sits on layer 100, above everything)
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.0, 0.0, 0.0, 0.3)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	# Instruction panel at top-center
	_instruction_panel = PanelContainer.new()
	_instruction_panel.position = Vector2(576.0 - 340.0, 20.0)
	_instruction_panel.size = Vector2(680.0, 140.0)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.08, 0.08, 0.13, 0.96)
	panel_style.corner_radius_top_left = 12
	panel_style.corner_radius_top_right = 12
	panel_style.corner_radius_bottom_left = 12
	panel_style.corner_radius_bottom_right = 12
	panel_style.border_width_left = 2
	panel_style.border_width_right = 2
	panel_style.border_width_top = 2
	panel_style.border_width_bottom = 2
	panel_style.border_color = Color(0.3, 1.0, 0.5, 0.8)
	_instruction_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(_instruction_panel)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 10)
	_instruction_panel.add_child(vbox)

	# Title
	var title := Label.new()
	title.text = "Tutorial"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.3, 1.0, 0.5, 1.0))
	vbox.add_child(title)

	# Instruction text (RichTextLabel for BBCode colors)
	_instruction_label = RichTextLabel.new()
	_instruction_label.bbcode_enabled = true
	_instruction_label.fit_content = true
	_instruction_label.scroll_active = false
	_instruction_label.custom_minimum_size = Vector2(640.0, 60.0)
	_instruction_label.add_theme_font_size_override("normal_font_size", 16)
	vbox.add_child(_instruction_label)

	# Buttons
	var button_row := HBoxContainer.new()
	button_row.alignment = BoxContainer.ALIGNMENT_CENTER
	button_row.add_theme_constant_override("separation", 20)
	vbox.add_child(button_row)

	_skip_button = Button.new()
	_skip_button.text = "Skip Tutorial"
	_skip_button.custom_minimum_size = Vector2(140, 40)
	_skip_button.add_theme_font_size_override("font_size", 16)
	_skip_button.pressed.connect(_on_skip_pressed)
	button_row.add_child(_skip_button)

	_continue_button = Button.new()
	_continue_button.text = "Continue"
	_continue_button.custom_minimum_size = Vector2(140, 40)
	_continue_button.add_theme_font_size_override("font_size", 16)
	_continue_button.visible = false  # Only shown on informational steps
	_continue_button.pressed.connect(_on_continue_pressed)
	button_row.add_child(_continue_button)

func show_tutorial() -> void:
	visible = true
	_update_instruction()

func hide_tutorial() -> void:
	visible = false

func _update_instruction() -> void:
	if not TutorialManager.is_active:
		return

	var instruction := TutorialManager.get_current_instruction()
	_instruction_label.text = "[center]" + instruction + "[/center]"

	# Show continue button on informational steps
	match TutorialManager.current_step:
		TutorialManager.Step.EXPLAIN_ADJACENCY, TutorialManager.Step.EXPLAIN_WIN_CONDITION:
			_continue_button.visible = true
		_:
			_continue_button.visible = false

func _on_skip_pressed() -> void:
	TutorialManager.skip_tutorial()

func _on_continue_pressed() -> void:
	TutorialManager.complete_step()
	if TutorialManager.is_active:
		_update_instruction()
	else:
		hide_tutorial()

func _on_tutorial_completed() -> void:
	hide_tutorial()

func _on_tutorial_skipped() -> void:
	hide_tutorial()

## Called by Main when a tutorial action is performed
func on_action_performed(action: String) -> void:
	TutorialManager.on_action_performed(action)
	if TutorialManager.is_active:
		_update_instruction()
