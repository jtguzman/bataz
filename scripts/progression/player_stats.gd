# res://scripts/progression/player_stats.gd
extends Node

## Player stats tracking and persistence - lifetime progression

signal stats_updated

const SAVE_PATH := "user://player_stats.save"

# Lifetime stats
var matches_played: int = 0
var matches_won: int = 0
var matches_lost: int = 0
var current_win_streak: int = 0
var best_win_streak: int = 0

# Card usage stats
var cards_played_movement: int = 0
var cards_played_attack: int = 0
var cards_played_defense: int = 0

# Combat stats
var attacks_made: int = 0
var attacks_successful: int = 0
var defenses_played: int = 0
var defenses_successful: int = 0
var pawns_eliminated: int = 0
var pawns_lost: int = 0

# Dice stats
var highest_d20_roll: int = 0
var total_dice_rolled: int = 0
var total_dice_value: int = 0

# Game duration (in seconds)
var total_playtime: float = 0.0
var shortest_match: float = 0.0
var longest_match: float = 0.0

# Unlocks (cosmetics system - future)
var unlocked_skins: Array[String] = []
var unlocked_card_backs: Array[String] = []
var unlocked_boards: Array[String] = []

# Active cosmetics
var active_pawn_skin: String = "default"
var active_card_back: String = "default"
var active_board: String = "default"

func _ready() -> void:
	load_stats()

## Load stats from disk
func load_stats() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		print("[PlayerStats] No save file found, using defaults")
		return

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		push_warning("[PlayerStats] Failed to open save file")
		return

	var json_string := file.get_as_text()
	file.close()

	var json := JSON.new()
	var error := json.parse(json_string)
	if error != OK:
		push_warning("[PlayerStats] Failed to parse stats JSON")
		return

	var data: Dictionary = json.data
	if data.is_empty():
		return

	# Match stats
	matches_played = data.get("matches_played", 0)
	matches_won = data.get("matches_won", 0)
	matches_lost = data.get("matches_lost", 0)
	current_win_streak = data.get("current_win_streak", 0)
	best_win_streak = data.get("best_win_streak", 0)

	# Card stats
	cards_played_movement = data.get("cards_played_movement", 0)
	cards_played_attack = data.get("cards_played_attack", 0)
	cards_played_defense = data.get("cards_played_defense", 0)

	# Combat stats
	attacks_made = data.get("attacks_made", 0)
	attacks_successful = data.get("attacks_successful", 0)
	defenses_played = data.get("defenses_played", 0)
	defenses_successful = data.get("defenses_successful", 0)
	pawns_eliminated = data.get("pawns_eliminated", 0)
	pawns_lost = data.get("pawns_lost", 0)

	# Dice stats
	highest_d20_roll = data.get("highest_d20_roll", 0)
	total_dice_rolled = data.get("total_dice_rolled", 0)
	total_dice_value = data.get("total_dice_value", 0)

	# Time stats
	total_playtime = data.get("total_playtime", 0.0)
	shortest_match = data.get("shortest_match", 0.0)
	longest_match = data.get("longest_match", 0.0)

	# Cosmetics
	var skins_data: Array = data.get("unlocked_skins", [])
	unlocked_skins.assign(skins_data)
	var card_backs_data: Array = data.get("unlocked_card_backs", [])
	unlocked_card_backs.assign(card_backs_data)
	var boards_data: Array = data.get("unlocked_boards", [])
	unlocked_boards.assign(boards_data)
	active_pawn_skin = data.get("active_pawn_skin", "default")
	active_card_back = data.get("active_card_back", "default")
	active_board = data.get("active_board", "default")

	print("[PlayerStats] Loaded stats from disk")

## Save stats to disk
func save_stats() -> void:
	var data := {
		"matches_played": matches_played,
		"matches_won": matches_won,
		"matches_lost": matches_lost,
		"current_win_streak": current_win_streak,
		"best_win_streak": best_win_streak,
		"cards_played_movement": cards_played_movement,
		"cards_played_attack": cards_played_attack,
		"cards_played_defense": cards_played_defense,
		"attacks_made": attacks_made,
		"attacks_successful": attacks_successful,
		"defenses_played": defenses_played,
		"defenses_successful": defenses_successful,
		"pawns_eliminated": pawns_eliminated,
		"pawns_lost": pawns_lost,
		"highest_d20_roll": highest_d20_roll,
		"total_dice_rolled": total_dice_rolled,
		"total_dice_value": total_dice_value,
		"total_playtime": total_playtime,
		"shortest_match": shortest_match,
		"longest_match": longest_match,
		"unlocked_skins": unlocked_skins,
		"unlocked_card_backs": unlocked_card_backs,
		"unlocked_boards": unlocked_boards,
		"active_pawn_skin": active_pawn_skin,
		"active_card_back": active_card_back,
		"active_board": active_board,
	}

	var json_string := JSON.stringify(data, "\t")
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if not file:
		push_warning("[PlayerStats] Failed to save stats")
		return

	file.store_string(json_string)
	file.close()
	print("[PlayerStats] Saved stats to disk")

## Record match result
func record_match(won: bool, duration: float) -> void:
	matches_played += 1

	if won:
		matches_won += 1
		current_win_streak += 1
		best_win_streak = max(best_win_streak, current_win_streak)
	else:
		matches_lost += 1
		current_win_streak = 0

	total_playtime += duration

	if shortest_match == 0.0 or duration < shortest_match:
		shortest_match = duration

	if duration > longest_match:
		longest_match = duration

	save_stats()
	stats_updated.emit()

## Record card played
func record_card_played(card_type: CardType.Type) -> void:
	match card_type:
		CardType.Type.MOVEMENT:
			cards_played_movement += 1
		CardType.Type.ATTACK:
			cards_played_attack += 1
		CardType.Type.DEFENSE:
			cards_played_defense += 1

## Record attack
func record_attack(success: bool) -> void:
	attacks_made += 1
	if success:
		attacks_successful += 1

## Record defense
func record_defense(success: bool) -> void:
	defenses_played += 1
	if success:
		defenses_successful += 1

## Record pawn eliminated (by you)
func record_pawn_eliminated() -> void:
	pawns_eliminated += 1

## Record pawn lost (yours died)
func record_pawn_lost() -> void:
	pawns_lost += 1

## Record dice roll
func record_dice_roll(die_sides: int, result: int) -> void:
	total_dice_rolled += 1
	total_dice_value += result

	if die_sides == 20 and result > highest_d20_roll:
		highest_d20_roll = result

## Get win rate as percentage
func get_win_rate() -> float:
	if matches_played == 0:
		return 0.0
	return (float(matches_won) / float(matches_played)) * 100.0

## Get favorite card type (most played)
func get_favorite_card_type() -> String:
	var max_count: int = max(cards_played_movement, max(cards_played_attack, cards_played_defense))
	if max_count == 0:
		return "None"

	if cards_played_movement == max_count:
		return "Movement"
	elif cards_played_attack == max_count:
		return "Attack"
	else:
		return "Defense"

## Get average match duration in minutes
func get_average_match_duration() -> float:
	if matches_played == 0:
		return 0.0
	return (total_playtime / float(matches_played)) / 60.0

## Get average dice roll
func get_average_dice_roll() -> float:
	if total_dice_rolled == 0:
		return 0.0
	return float(total_dice_value) / float(total_dice_rolled)

## Unlock cosmetic item
func unlock_cosmetic(category: String, item_id: String) -> void:
	match category:
		"skin":
			if not unlocked_skins.has(item_id):
				unlocked_skins.append(item_id)
		"card_back":
			if not unlocked_card_backs.has(item_id):
				unlocked_card_backs.append(item_id)
		"board":
			if not unlocked_boards.has(item_id):
				unlocked_boards.append(item_id)

	save_stats()
	stats_updated.emit()

## Set active cosmetic
func set_active_cosmetic(category: String, item_id: String) -> void:
	match category:
		"skin":
			if unlocked_skins.has(item_id) or item_id == "default":
				active_pawn_skin = item_id
		"card_back":
			if unlocked_card_backs.has(item_id) or item_id == "default":
				active_card_back = item_id
		"board":
			if unlocked_boards.has(item_id) or item_id == "default":
				active_board = item_id

	save_stats()
	stats_updated.emit()

## Reset all stats (for testing or user request)
func reset_stats() -> void:
	matches_played = 0
	matches_won = 0
	matches_lost = 0
	current_win_streak = 0
	best_win_streak = 0
	cards_played_movement = 0
	cards_played_attack = 0
	cards_played_defense = 0
	attacks_made = 0
	attacks_successful = 0
	defenses_played = 0
	defenses_successful = 0
	pawns_eliminated = 0
	pawns_lost = 0
	highest_d20_roll = 0
	total_dice_rolled = 0
	total_dice_value = 0
	total_playtime = 0.0
	shortest_match = 0.0
	longest_match = 0.0
	unlocked_skins.clear()
	unlocked_card_backs.clear()
	unlocked_boards.clear()
	active_pawn_skin = "default"
	active_card_back = "default"
	active_board = "default"

	save_stats()
	stats_updated.emit()
