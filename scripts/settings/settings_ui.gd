# res://scripts/settings/settings_ui.gd
extends Control

## Full-featured settings menu UI

signal closed

var _current_tab: int = 0  # 0 = Audio, 1 = Graphics, 2 = Gameplay, 3 = Accessibility
var _content_container: VBoxContainer = null
var _tab_buttons: Array[Button] = []

func _ready() -> void:
	_build_ui()

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	# Dark backdrop
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.0, 0.0, 0.05, 0.92)
	add_child(bg)

	# Main panel
	var panel := PanelContainer.new()
	panel.position = Vector2(576.0 - 400.0, 324.0 - 280.0)
	panel.size = Vector2(800.0, 560.0)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.06, 0.06, 0.10, 0.98)
	panel_style.corner_radius_top_left = 16
	panel_style.corner_radius_top_right = 16
	panel_style.corner_radius_bottom_left = 16
	panel_style.corner_radius_bottom_right = 16
	panel.add_theme_stylebox_override("panel", panel_style)
	add_child(panel)

	var main_vbox := VBoxContainer.new()
	main_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	main_vbox.add_theme_constant_override("separation", 16)
	panel.add_child(main_vbox)

	# Title
	var title := Label.new()
	title.text = "Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	main_vbox.add_child(title)

	main_vbox.add_child(HSeparator.new())

	# Tab buttons
	var tab_row := HBoxContainer.new()
	tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tab_row.add_theme_constant_override("separation", 12)
	main_vbox.add_child(tab_row)

	var tabs: Array[String] = ["Audio", "Graphics", "Gameplay", "Accessibility"]
	_tab_buttons.clear()
	for i in tabs.size():
		var tab_btn := Button.new()
		tab_btn.text = tabs[i]
		tab_btn.custom_minimum_size = Vector2(160, 44)
		tab_btn.toggle_mode = true
		tab_btn.button_pressed = (i == _current_tab)
		var tab_index := i
		tab_btn.pressed.connect(func() -> void: _switch_tab(tab_index))
		tab_row.add_child(tab_btn)
		_tab_buttons.append(tab_btn)

	# Content area (scrollable)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(760.0, 340.0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(scroll)

	_content_container = VBoxContainer.new()
	_content_container.custom_minimum_size = Vector2(740.0, 0.0)
	_content_container.add_theme_constant_override("separation", 20)
	scroll.add_child(_content_container)

	_build_tab_content(_content_container)

	# Bottom buttons
	main_vbox.add_child(HSeparator.new())

	var button_row := HBoxContainer.new()
	button_row.alignment = BoxContainer.ALIGNMENT_CENTER
	button_row.add_theme_constant_override("separation", 20)
	main_vbox.add_child(button_row)

	var reset_btn := Button.new()
	reset_btn.text = "Reset to Defaults"
	reset_btn.custom_minimum_size = Vector2(180, 52)
	reset_btn.add_theme_font_size_override("font_size", 16)
	reset_btn.pressed.connect(_on_reset_pressed)
	button_row.add_child(reset_btn)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.custom_minimum_size = Vector2(180, 52)
	close_btn.add_theme_font_size_override("font_size", 18)
	close_btn.pressed.connect(_on_close_pressed)
	button_row.add_child(close_btn)

	bg.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			_on_close_pressed()
	)

func _switch_tab(tab_index: int) -> void:
	_current_tab = tab_index

	# Update tab button states
	for i in _tab_buttons.size():
		_tab_buttons[i].button_pressed = (i == tab_index)

	# Clear and rebuild content
	for child in _content_container.get_children():
		child.queue_free()

	_build_tab_content(_content_container)

func _build_tab_content(container: VBoxContainer) -> void:
	match _current_tab:
		0:
			_build_audio_tab(container)
		1:
			_build_graphics_tab(container)
		2:
			_build_gameplay_tab(container)
		3:
			_build_accessibility_tab(container)

# ── Audio Tab ──────────────────────────────────────────────────────────────

func _build_audio_tab(container: VBoxContainer) -> void:
	_add_slider(container, "Master Volume", SettingsManager.master_volume, func(v: float) -> void:
		SettingsManager.master_volume = v
		SettingsManager._apply_audio()
	)

	_add_slider(container, "Music Volume", SettingsManager.music_volume, func(v: float) -> void:
		SettingsManager.music_volume = v
		SettingsManager._apply_audio()
	)

	_add_slider(container, "SFX Volume", SettingsManager.sfx_volume, func(v: float) -> void:
		SettingsManager.sfx_volume = v
		SettingsManager._apply_audio()
	)

# ── Graphics Tab ───────────────────────────────────────────────────────────

func _build_graphics_tab(container: VBoxContainer) -> void:
	_add_checkbox(container, "Fullscreen", SettingsManager.fullscreen, func(v: bool) -> void:
		SettingsManager.fullscreen = v
		SettingsManager._apply_graphics()
	)

	_add_checkbox(container, "VSync", SettingsManager.vsync_enabled, func(v: bool) -> void:
		SettingsManager.vsync_enabled = v
		SettingsManager._apply_graphics()
	)

	_add_option_list(container, "Resolution", SettingsManager.resolution_index, [
		SettingsManager.get_resolution_string(0),
		SettingsManager.get_resolution_string(1),
		SettingsManager.get_resolution_string(2),
	], func(idx: int) -> void:
		SettingsManager.resolution_index = idx
		SettingsManager._apply_graphics()
	)

# ── Gameplay Tab ───────────────────────────────────────────────────────────

func _build_gameplay_tab(container: VBoxContainer) -> void:
	_add_option_list(container, "Animation Speed", 1, ["0.5x (Slow)", "1.0x (Normal)", "2.0x (Fast)"], func(idx: int) -> void:
		match idx:
			0:
				SettingsManager.animation_speed = 0.5
			1:
				SettingsManager.animation_speed = 1.0
			2:
				SettingsManager.animation_speed = 2.0
	)

	_add_checkbox(container, "Confirm Actions", SettingsManager.confirm_actions, func(v: bool) -> void:
		SettingsManager.confirm_actions = v
	)

# ── Accessibility Tab ──────────────────────────────────────────────────────

func _build_accessibility_tab(container: VBoxContainer) -> void:
	_add_option_list(container, "Colorblind Mode", SettingsManager.colorblind_mode, [
		"None",
		"Deuteranopia (Red-Green)",
		"Protanopia (Red-Green)",
		"Tritanopia (Blue-Yellow)",
	], func(idx: int) -> void:
		SettingsManager.colorblind_mode = idx
		SettingsManager.apply_settings()
	)

	_add_checkbox(container, "High Contrast", SettingsManager.high_contrast, func(v: bool) -> void:
		SettingsManager.high_contrast = v
		SettingsManager.apply_settings()
	)

	_add_option_list(container, "Text Size", SettingsManager.text_size, ["Small", "Normal", "Large"], func(idx: int) -> void:
		SettingsManager.text_size = idx
		SettingsManager.apply_settings()
	)

# ── Helpers ────────────────────────────────────────────────────────────────

func _add_slider(container: VBoxContainer, label_text: String, initial_value: float, callback: Callable) -> void:
	var label := Label.new()
	label.text = label_text
	label.add_theme_font_size_override("font_size", 18)
	container.add_child(label)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.value = initial_value
	slider.custom_minimum_size = Vector2(600, 40)
	slider.value_changed.connect(callback)
	container.add_child(slider)

func _add_checkbox(container: VBoxContainer, label_text: String, initial_value: bool, callback: Callable) -> void:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 16)
	container.add_child(hbox)

	var checkbox := CheckBox.new()
	checkbox.button_pressed = initial_value
	checkbox.custom_minimum_size = Vector2(40, 40)
	checkbox.toggled.connect(callback)
	hbox.add_child(checkbox)

	var label := Label.new()
	label.text = label_text
	label.add_theme_font_size_override("font_size", 18)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hbox.add_child(label)

func _add_option_list(container: VBoxContainer, label_text: String, initial_index: int, options: Array, callback: Callable) -> void:
	var label := Label.new()
	label.text = label_text
	label.add_theme_font_size_override("font_size", 18)
	container.add_child(label)

	var option_btn := OptionButton.new()
	option_btn.custom_minimum_size = Vector2(400, 44)
	for option in options:
		option_btn.add_item(option)
	option_btn.selected = initial_index
	option_btn.item_selected.connect(callback)
	container.add_child(option_btn)

func _on_reset_pressed() -> void:
	# Reset to defaults
	SettingsManager.master_volume = 0.8
	SettingsManager.music_volume = 0.7
	SettingsManager.sfx_volume = 0.9
	SettingsManager.fullscreen = false
	SettingsManager.vsync_enabled = true
	SettingsManager.resolution_index = 0
	SettingsManager.animation_speed = 1.0
	SettingsManager.confirm_actions = false
	SettingsManager.colorblind_mode = 0
	SettingsManager.high_contrast = false
	SettingsManager.text_size = 1
	SettingsManager.apply_settings()
	SettingsManager.save_settings()

	# Rebuild UI to reflect changes
	for child in _content_container.get_children():
		child.queue_free()

	_build_tab_content(_content_container)

func _on_close_pressed() -> void:
	SettingsManager.save_settings()
	closed.emit()
	queue_free()
