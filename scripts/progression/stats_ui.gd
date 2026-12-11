# res://scripts/progression/stats_ui.gd
extends Control

## Player stats display UI

signal closed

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
	title.text = "Player Statistics"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	main_vbox.add_child(title)

	main_vbox.add_child(HSeparator.new())

	# Scrollable content
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(760.0, 400.0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(scroll)

	var content := VBoxContainer.new()
	content.custom_minimum_size = Vector2(740.0, 0.0)
	content.add_theme_constant_override("separation", 20)
	scroll.add_child(content)

	# Match Stats
	_add_section_header(content, "Match Record")
	_add_stat_row(content, "Matches Played", str(PlayerStats.matches_played))
	_add_stat_row(content, "Wins / Losses", "%d / %d" % [PlayerStats.matches_won, PlayerStats.matches_lost])
	_add_stat_row(content, "Win Rate", "%.1f%%" % PlayerStats.get_win_rate())
	_add_stat_row(content, "Current Streak", "%d wins" % PlayerStats.current_win_streak)
	_add_stat_row(content, "Best Streak", "%d wins" % PlayerStats.best_win_streak)

	content.add_child(HSeparator.new())

	# Card Stats
	_add_section_header(content, "Card Usage")
	_add_stat_row(content, "Movement Cards", str(PlayerStats.cards_played_movement))
	_add_stat_row(content, "Attack Cards", str(PlayerStats.cards_played_attack))
	_add_stat_row(content, "Defense Cards", str(PlayerStats.cards_played_defense))
	_add_stat_row(content, "Favorite Card", PlayerStats.get_favorite_card_type())

	content.add_child(HSeparator.new())

	# Combat Stats
	_add_section_header(content, "Combat")
	_add_stat_row(content, "Attacks Made", str(PlayerStats.attacks_made))
	_add_stat_row(content, "Attack Success Rate", _get_percentage(PlayerStats.attacks_successful, PlayerStats.attacks_made))
	_add_stat_row(content, "Defenses Played", str(PlayerStats.defenses_played))
	_add_stat_row(content, "Defense Success Rate", _get_percentage(PlayerStats.defenses_successful, PlayerStats.defenses_played))
	_add_stat_row(content, "Pawns Eliminated", str(PlayerStats.pawns_eliminated))
	_add_stat_row(content, "Pawns Lost", str(PlayerStats.pawns_lost))

	content.add_child(HSeparator.new())

	# Dice Stats
	_add_section_header(content, "Dice Rolls")
	_add_stat_row(content, "Total Dice Rolled", str(PlayerStats.total_dice_rolled))
	_add_stat_row(content, "Average Roll", "%.1f" % PlayerStats.get_average_dice_roll())
	_add_stat_row(content, "Highest d20 Roll", str(PlayerStats.highest_d20_roll) if PlayerStats.highest_d20_roll > 0 else "—")

	content.add_child(HSeparator.new())

	# Time Stats
	_add_section_header(content, "Playtime")
	_add_stat_row(content, "Total Playtime", _format_duration(PlayerStats.total_playtime))
	_add_stat_row(content, "Average Match", "%.1f min" % PlayerStats.get_average_match_duration())
	_add_stat_row(content, "Shortest Match", _format_duration(PlayerStats.shortest_match) if PlayerStats.shortest_match > 0 else "—")
	_add_stat_row(content, "Longest Match", _format_duration(PlayerStats.longest_match) if PlayerStats.longest_match > 0 else "—")

	# Bottom buttons
	main_vbox.add_child(HSeparator.new())

	var button_row := HBoxContainer.new()
	button_row.alignment = BoxContainer.ALIGNMENT_CENTER
	button_row.add_theme_constant_override("separation", 20)
	main_vbox.add_child(button_row)

	var reset_btn := Button.new()
	reset_btn.text = "Reset Stats"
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

func _add_section_header(container: VBoxContainer, text: String) -> void:
	var header := Label.new()
	header.text = text
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 24)
	header.add_theme_color_override("font_color", Color(0.3, 1.0, 0.5, 1.0))
	container.add_child(header)

func _add_stat_row(container: VBoxContainer, label_text: String, value_text: String) -> void:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 20)
	container.add_child(hbox)

	var label := Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 18)
	hbox.add_child(label)

	var value := Label.new()
	value.text = value_text
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.add_theme_font_size_override("font_size", 18)
	value.add_theme_color_override("font_color", Color(0.8, 0.8, 1.0, 1.0))
	hbox.add_child(value)

func _get_percentage(numerator: int, denominator: int) -> String:
	if denominator == 0:
		return "—"
	var pct := (float(numerator) / float(denominator)) * 100.0
	return "%.1f%%" % pct

func _format_duration(seconds: float) -> String:
	if seconds <= 0:
		return "—"
	var hours := int(seconds / 3600.0)
	var minutes := int(fmod(seconds, 3600.0) / 60.0)
	if hours > 0:
		return "%dh %dm" % [hours, minutes]
	else:
		return "%d min" % minutes

func _on_reset_pressed() -> void:
	# Show confirmation dialog
	var confirm := ConfirmationDialog.new()
	confirm.dialog_text = "Are you sure you want to reset all stats? This cannot be undone."
	confirm.ok_button_text = "Reset"
	confirm.cancel_button_text = "Cancel"
	confirm.confirmed.connect(func() -> void:
		PlayerStats.reset_stats()
		# Rebuild UI
		queue_free()
		get_parent().add_child(load("res://scripts/progression/stats_ui.gd").new())
	)
	add_child(confirm)
	confirm.popup_centered()

func _on_close_pressed() -> void:
	closed.emit()
	queue_free()
