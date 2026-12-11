# res://scripts/tutorial/puzzle_progress.gd
extends Node

## Manages persistent progress tracking for tutorial puzzles

const SAVE_PATH := "user://tutorial_progress.save"

var completed_puzzles: Dictionary = {}  # puzzle_id -> {stars: int, attempts: int}

func _ready() -> void:
	load_progress()
	print("[PuzzleProgress] Loaded progress: %d puzzles completed" % completed_puzzles.size())

## Save progress to disk
func save_progress() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_var(completed_puzzles)
		file.close()
		print("[PuzzleProgress] Saved progress: %d puzzles" % completed_puzzles.size())
	else:
		push_error("[PuzzleProgress] Failed to save progress")

## Load progress from disk
func load_progress() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if file:
			completed_puzzles = file.get_var()
			file.close()
		else:
			push_error("[PuzzleProgress] Failed to load progress")
	else:
		completed_puzzles = {}

## Mark a puzzle as completed with star rating
func mark_completed(puzzle_id: String, stars: int) -> void:
	if not completed_puzzles.has(puzzle_id):
		completed_puzzles[puzzle_id] = {"stars": stars, "attempts": 1}
		print("[PuzzleProgress] First completion: %s (%d stars)" % [puzzle_id, stars])
	else:
		var current_stars: int = completed_puzzles[puzzle_id]["stars"]
		completed_puzzles[puzzle_id]["stars"] = max(stars, current_stars)
		completed_puzzles[puzzle_id]["attempts"] += 1
		print("[PuzzleProgress] Re-completed: %s (%d stars, %d attempts)" % [puzzle_id, stars, completed_puzzles[puzzle_id]["attempts"]])
	save_progress()

## Check if a puzzle is unlocked (linear unlock system)
func is_puzzle_unlocked(puzzle_id: String) -> bool:
	# Extract tier and number from puzzle_id (e.g., "beginner_01")
	var parts := puzzle_id.split("_")
	if parts.size() != 2:
		return false

	var tier: String = parts[0]
	var puzzle_num := int(parts[1])

	# First puzzle is always unlocked
	if puzzle_num <= 1:
		return true

	# Check if previous puzzle is completed
	var prev_id := "%s_%02d" % [tier, puzzle_num - 1]
	return completed_puzzles.has(prev_id)

## Get star rating for a puzzle (0 if not completed)
func get_stars(puzzle_id: String) -> int:
	return completed_puzzles.get(puzzle_id, {}).get("stars", 0)

## Get total number of completed puzzles
func get_total_completed() -> int:
	return completed_puzzles.size()

## Get total stars earned across all puzzles
func get_total_stars() -> int:
	var total := 0
	for data in completed_puzzles.values():
		total += data.get("stars", 0)
	return total

## Reset all progress (for testing)
func reset_progress() -> void:
	completed_puzzles = {}
	save_progress()
	print("[PuzzleProgress] Progress reset")
