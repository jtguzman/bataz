# res://scripts/tutorial/puzzle_select_ui.gd
extends Control

## UI for selecting tutorial puzzles (tier selection + puzzle grid)

signal puzzle_selected(puzzle_id: String)
signal back_pressed

const SCREEN_W := 1152.0
const SCREEN_H := 648.0

var _current_tier: String = ""

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_main_menu()

## Build the main tier selection menu
func _build_main_menu() -> void:
	# Clear existing children
	for child in get_children():
		child.queue_free()

	# Dark backdrop
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.02, 0.07, 0.96)
	add_child(bg)

	# Main panel
	var panel := PanelContainer.new()
	panel.position = Vector2(SCREEN_W * 0.5 - 250, SCREEN_H * 0.5 - 240)
	panel.size = Vector2(500, 480)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 20)
	panel.add_child(vbox)

	# Title
	var title := Label.new()
	title.text = "Tutorial Puzzles"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	vbox.add_child(title)

	vbox.add_child(HSeparator.new())

	# Beginner button
	var beginner_btn := Button.new()
	beginner_btn.text = "Beginner (12 puzzles)"
	beginner_btn.custom_minimum_size = Vector2(350, 64)
	beginner_btn.add_theme_font_size_override("font_size", 22)
	beginner_btn.pressed.connect(func() -> void: _show_puzzle_grid("beginner", 12))
	vbox.add_child(beginner_btn)

	var beginner_desc := Label.new()
	beginner_desc.text = "Learn the basics: movement, attack, defense"
	beginner_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	beginner_desc.add_theme_font_size_override("font_size", 14)
	beginner_desc.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	vbox.add_child(beginner_desc)

	# Intermediate button (locked for now)
	var intermediate_btn := Button.new()
	intermediate_btn.text = "Intermediate (Coming Soon)"
	intermediate_btn.custom_minimum_size = Vector2(350, 64)
	intermediate_btn.add_theme_font_size_override("font_size", 22)
	intermediate_btn.disabled = true
	vbox.add_child(intermediate_btn)

	# Advanced button (locked for now)
	var advanced_btn := Button.new()
	advanced_btn.text = "Advanced (Coming Soon)"
	advanced_btn.custom_minimum_size = Vector2(350, 64)
	advanced_btn.add_theme_font_size_override("font_size", 22)
	advanced_btn.disabled = true
	vbox.add_child(advanced_btn)

	vbox.add_child(HSeparator.new())

	# Back button
	var back_btn := Button.new()
	back_btn.text = "Back"
	back_btn.custom_minimum_size = Vector2(200, 48)
	back_btn.add_theme_font_size_override("font_size", 18)
	back_btn.pressed.connect(func() -> void: back_pressed.emit())
	vbox.add_child(back_btn)

## Show puzzle grid for a specific tier
func _show_puzzle_grid(tier: String, puzzle_count: int) -> void:
	_current_tier = tier

	# Clear existing children
	for child in get_children():
		child.queue_free()

	# Dark backdrop
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.02, 0.07, 0.96)
	add_child(bg)

	# Main panel (larger for grid)
	var panel := PanelContainer.new()
	panel.position = Vector2(SCREEN_W * 0.5 - 350, SCREEN_H * 0.5 - 280)
	panel.size = Vector2(700, 560)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 15)
	panel.add_child(vbox)

	# Title
	var title := Label.new()
	title.text = "%s Puzzles" % tier.capitalize()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	vbox.add_child(title)

	# Progress info
	if has_node("/root/PuzzleProgress"):
		var puzzle_progress := get_node("/root/PuzzleProgress")
		var completed_count := 0
		var total_stars := 0
		for i in range(1, puzzle_count + 1):
			var puzzle_id := "%s_%02d" % [tier, i]
			if puzzle_progress.get_stars(puzzle_id) > 0:
				completed_count += 1
				total_stars += puzzle_progress.get_stars(puzzle_id)

		var progress_label := Label.new()
		progress_label.text = "Progress: %d/%d completed • %d★ total" % [completed_count, puzzle_count, total_stars]
		progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		progress_label.add_theme_font_size_override("font_size", 16)
		progress_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
		vbox.add_child(progress_label)

	vbox.add_child(HSeparator.new())

	# Puzzle grid
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 360)
	vbox.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 15)
	grid.add_theme_constant_override("v_separation", 15)
	scroll.add_child(grid)

	# Create puzzle buttons
	for i in range(1, puzzle_count + 1):
		var puzzle_id := "%s_%02d" % [tier, i]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(140, 80)

		# Check unlock status
		var puzzle_progress := get_node("/root/PuzzleProgress") if has_node("/root/PuzzleProgress") else null
		var is_unlocked: bool = puzzle_progress.is_puzzle_unlocked(puzzle_id) if puzzle_progress else (i == 1)
		var stars: int = puzzle_progress.get_stars(puzzle_id) if puzzle_progress else 0

		if not is_unlocked:
			btn.text = "%d\n🔒" % i
			btn.disabled = true
		elif stars > 0:
			btn.text = "%d\n%s" % [i, "★".repeat(stars) + "☆".repeat(3 - stars)]
		else:
			btn.text = "%d" % i

		btn.add_theme_font_size_override("font_size", 24)
		btn.pressed.connect(func() -> void: _on_puzzle_clicked(puzzle_id))
		grid.add_child(btn)

	# Back button
	var back_btn := Button.new()
	back_btn.text = "Back to Tiers"
	back_btn.custom_minimum_size = Vector2(200, 48)
	back_btn.add_theme_font_size_override("font_size", 18)
	back_btn.pressed.connect(_build_main_menu)
	vbox.add_child(back_btn)

func _on_puzzle_clicked(puzzle_id: String) -> void:
	print("[PuzzleSelectUI] Selected puzzle: %s" % puzzle_id)
	puzzle_selected.emit(puzzle_id)
