# res://scripts/settings/settings_manager.gd
extends Node

## Global settings manager - handles save/load and application of settings

signal settings_changed

const SAVE_PATH := "user://settings.save"

# Audio settings
var master_volume: float = 0.8
var music_volume: float = 0.7
var sfx_volume: float = 0.9

# Graphics settings
var fullscreen: bool = false
var vsync_enabled: bool = true
var resolution_index: int = 0  # 0 = 1152×648, 1 = 1920×1080, 2 = 2560×1440

# Gameplay settings
var animation_speed: float = 1.0  # 0.5x, 1.0x, 2.0x
var confirm_actions: bool = false  # Show confirmation dialog for discard/pass

# Accessibility
var colorblind_mode: int = 0  # 0 = None, 1 = Deuteranopia, 2 = Protanopia, 3 = Tritanopia
var high_contrast: bool = false
var text_size: int = 1  # 0 = Small, 1 = Normal, 2 = Large

# Available resolutions
const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1152, 648),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]

func _ready() -> void:
	load_settings()
	apply_settings()

## Load settings from disk
func load_settings() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return  # Use defaults

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		push_warning("[Settings] Failed to open settings file")
		return

	var json_string := file.get_as_text()
	file.close()

	var json := JSON.new()
	var error := json.parse(json_string)
	if error != OK:
		push_warning("[Settings] Failed to parse settings JSON")
		return

	var data: Dictionary = json.data
	if data.is_empty():
		return

	# Audio
	master_volume = data.get("master_volume", master_volume)
	music_volume = data.get("music_volume", music_volume)
	sfx_volume = data.get("sfx_volume", sfx_volume)

	# Graphics
	fullscreen = data.get("fullscreen", fullscreen)
	vsync_enabled = data.get("vsync_enabled", vsync_enabled)
	resolution_index = data.get("resolution_index", resolution_index)

	# Gameplay
	animation_speed = data.get("animation_speed", animation_speed)
	confirm_actions = data.get("confirm_actions", confirm_actions)

	# Accessibility
	colorblind_mode = data.get("colorblind_mode", colorblind_mode)
	high_contrast = data.get("high_contrast", high_contrast)
	text_size = data.get("text_size", text_size)

	print("[Settings] Loaded settings from disk")

## Save settings to disk
func save_settings() -> void:
	var data := {
		"master_volume": master_volume,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"fullscreen": fullscreen,
		"vsync_enabled": vsync_enabled,
		"resolution_index": resolution_index,
		"animation_speed": animation_speed,
		"confirm_actions": confirm_actions,
		"colorblind_mode": colorblind_mode,
		"high_contrast": high_contrast,
		"text_size": text_size,
	}

	var json_string := JSON.stringify(data, "\t")
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if not file:
		push_warning("[Settings] Failed to save settings")
		return

	file.store_string(json_string)
	file.close()
	print("[Settings] Saved settings to disk")

## Apply all settings to engine
func apply_settings() -> void:
	_apply_audio()
	_apply_graphics()
	settings_changed.emit()

func _apply_audio() -> void:
	var master_bus := AudioServer.get_bus_index("Master")
	var music_bus := AudioServer.get_bus_index("Music")
	var sfx_bus := AudioServer.get_bus_index("SFX")

	AudioServer.set_bus_volume_db(master_bus, linear_to_db(master_volume))

	if music_bus >= 0:
		AudioServer.set_bus_volume_db(music_bus, linear_to_db(music_volume))

	if sfx_bus >= 0:
		AudioServer.set_bus_volume_db(sfx_bus, linear_to_db(sfx_volume))

func _apply_graphics() -> void:
	# Fullscreen
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

	# VSync
	if vsync_enabled:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	else:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)

	# Resolution
	if resolution_index >= 0 and resolution_index < RESOLUTIONS.size():
		var res := RESOLUTIONS[resolution_index]
		DisplayServer.window_set_size(res)
		# Center window
		var screen_size := DisplayServer.screen_get_size()
		var window_pos := Vector2i((screen_size - res) / 2.0)
		DisplayServer.window_set_position(window_pos)

## Get resolution string for display
func get_resolution_string(index: int) -> String:
	if index < 0 or index >= RESOLUTIONS.size():
		return "Unknown"
	var res := RESOLUTIONS[index]
	return "%d × %d" % [res.x, res.y]

## Get animation speed multiplier
func get_animation_speed_multiplier() -> float:
	return animation_speed

## Get text scale multiplier based on text_size setting
func get_text_scale() -> float:
	match text_size:
		0:
			return 0.85  # Small
		1:
			return 1.0   # Normal
		2:
			return 1.2   # Large
	return 1.0

## Check if colorblind mode is enabled
func is_colorblind_mode_active() -> bool:
	return colorblind_mode > 0

## Get colorblind-friendly color for team
func get_colorblind_color(team: int, base_color: Color) -> Color:
	if colorblind_mode == 0:
		return base_color

	# Adjust colors for different colorblind modes
	match colorblind_mode:
		1:  # Deuteranopia (red-green)
			if team == 1:
				return Color("#0077BB")  # Blue
			else:
				return Color("#EE7733")  # Orange
		2:  # Protanopia (red-green, different type)
			if team == 1:
				return Color("#0077BB")  # Blue
			else:
				return Color("#FFAA00")  # Yellow-orange
		3:  # Tritanopia (blue-yellow)
			if team == 1:
				return Color("#EE3377")  # Magenta
			else:
				return Color("#009988")  # Teal

	return base_color
