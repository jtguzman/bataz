# res://scripts/tutorial/puzzle_manager.gd
extends Node

## Manages puzzle loading, state initialization, victory validation, and hints

signal puzzle_started(puzzle: TutorialPuzzle)
signal puzzle_completed(puzzle_id: String, stars: int)
signal puzzle_failed
signal hint_unlocked(hint_text: String)

var current_puzzle: TutorialPuzzle = null
var turn_count: int = 0
var attempt_count: int = 0
var hints_used: int = 0

## Load and initialize a puzzle by ID
func load_puzzle(puzzle_id: String) -> void:
	var path := "res://resources/puzzles/%s.tres" % puzzle_id
	if not ResourceLoader.exists(path):
		push_error("[PuzzleManager] Puzzle not found: %s" % path)
		return

	current_puzzle = load(path) as TutorialPuzzle
	if current_puzzle == null:
		push_error("[PuzzleManager] Failed to load puzzle: %s" % path)
		return

	turn_count = 0
	attempt_count = 0
	hints_used = 0
	_initialize_game_state()
	puzzle_started.emit(current_puzzle)
	print("[PuzzleManager] Loaded puzzle: %s" % current_puzzle.title)

## Initialize game state from puzzle definition
func _initialize_game_state() -> void:
	# Reset game manager
	GameManager.reset()
	GameManager.state = GameManager.State.PLAYING
	GameManager.board_state = current_puzzle.board_state.duplicate()
	_update_pawn_counts()

	# Convert int arrays to CardType.Type arrays
	var p1_hand: Array[CardType.Type] = []
	for card_int in current_puzzle.hand_p1:
		p1_hand.append(card_int as CardType.Type)

	var p2_hand: Array[CardType.Type] = []
	for card_int in current_puzzle.hand_p2:
		p2_hand.append(card_int as CardType.Type)

	# Set hands
	CardSystem.hand_p1 = p1_hand
	CardSystem.hand_p2 = p2_hand
	CardSystem.hand_changed.emit(1, p1_hand.duplicate())
	CardSystem.hand_changed.emit(2, p2_hand.duplicate())

	# Set turn state
	TurnManager.current_player = current_puzzle.current_player
	TurnManager.phase = TurnManager.Phase.PLAY_CARD

	# Set fixed movement points if specified
	if current_puzzle.movement_points >= 0:
		TurnManager.movement_points = current_puzzle.movement_points

	# Set fixed dice rolls if specified
	TurnManager.fixed_attack_roll = current_puzzle.fixed_attack_roll
	TurnManager.fixed_defense_roll = current_puzzle.fixed_defense_roll

## Update pawn counts from board state
func _update_pawn_counts() -> void:
	GameManager.pawn_count = [0, 0, 0]
	for pos in GameManager.board_state:
		var team: int = GameManager.board_state[pos]
		GameManager.pawn_count[team] += 1

## Check if victory condition is met
func check_victory() -> bool:
	if current_puzzle == null:
		return false

	match current_puzzle.victory_type:
		TutorialPuzzle.VictoryType.ELIMINATE_ALL:
			var enemy := 2 if current_puzzle.current_player == 1 else 1
			return GameManager.pawn_count[enemy] == 0

		TutorialPuzzle.VictoryType.ELIMINATE_TARGET:
			var target_positions: Array = current_puzzle.victory_params.get("targets", [])
			for pos in target_positions:
				if GameManager.is_occupied(pos):
					return false  # Target still exists
			return true

		TutorialPuzzle.VictoryType.POSITION_REACHED:
			var target: Vector2i = current_puzzle.victory_params.get("target_pos", Vector2i(-1, -1))
			var player: int = current_puzzle.victory_params.get("player", 1)
			return GameManager.get_team_at(target) == player

		TutorialPuzzle.VictoryType.SURVIVE_TURNS:
			var player: int = current_puzzle.victory_params.get("player", 1)
			var min_pawns: int = current_puzzle.victory_params.get("min_pawns", 1)
			return turn_count >= current_puzzle.max_turns and GameManager.pawn_count[player] >= min_pawns

		TutorialPuzzle.VictoryType.FORMATION_ACHIEVED:
			# Check if specified formation is achieved
			var required_adjacents: int = current_puzzle.victory_params.get("required_adjacents", 3)
			var player: int = current_puzzle.victory_params.get("player", 1)
			var pawn_count: int = 0
			for pos in GameManager.board_state:
				if GameManager.board_state[pos] == player:
					var adjacent := GameManager.get_adjacent_allies(pos, player)
					if adjacent >= required_adjacents:
						pawn_count += 1
			var target_count: int = current_puzzle.victory_params.get("target_count", 1)
			return pawn_count >= target_count

		TutorialPuzzle.VictoryType.ADVANTAGE_GAINED:
			var player: int = current_puzzle.victory_params.get("player", 1)
			var enemy: int = 3 - player
			var required_diff: int = current_puzzle.victory_params.get("required_diff", 1)
			return (GameManager.pawn_count[player] - GameManager.pawn_count[enemy]) >= required_diff

	return false

## Called when a turn ends
func on_turn_ended() -> void:
	turn_count += 1

	# Check if turn limit exceeded
	if current_puzzle.max_turns > 0 and turn_count >= current_puzzle.max_turns:
		if not check_victory():
			puzzle_failed.emit()
			attempt_count += 1
			_unlock_hint_if_eligible()

## Request next hint
func request_hint() -> String:
	if current_puzzle == null:
		return "No puzzle loaded."

	if hints_used >= current_puzzle.hints.size():
		return "No more hints available."

	var hint := current_puzzle.hints[hints_used]
	hints_used += 1
	hint_unlocked.emit(hint)
	return hint

## Unlock hint after failed attempts
func _unlock_hint_if_eligible() -> void:
	if current_puzzle == null:
		return

	# Unlock next hint after each failed attempt
	if attempt_count > hints_used and hints_used < current_puzzle.hints.size():
		var hint := current_puzzle.hints[hints_used]
		hints_used += 1
		hint_unlocked.emit(hint)
		print("[PuzzleManager] Auto-unlocked hint %d after attempt %d" % [hints_used, attempt_count])

## Restart current puzzle
func restart_puzzle() -> void:
	if current_puzzle == null:
		return

	attempt_count += 1
	turn_count = 0
	_initialize_game_state()
	puzzle_started.emit(current_puzzle)
	print("[PuzzleManager] Restarted puzzle (attempt %d)" % attempt_count)

## Calculate star rating (1-3) based on performance
func calculate_stars() -> int:
	if not check_victory():
		return 0

	var stars := 1  # Base: completed

	# 2 stars: within turn limit
	if current_puzzle.max_turns > 0 and turn_count <= current_puzzle.max_turns:
		stars = 2

	# 3 stars: no hints + efficient completion (75% of turn limit or better)
	if hints_used == 0:
		if current_puzzle.max_turns > 0:
			if turn_count <= (current_puzzle.max_turns * 0.75):
				stars = 3
		else:
			# For unlimited turn puzzles, 3 stars if no hints used
			stars = 3

	return stars

## Get current hint count
func get_hints_used() -> int:
	return hints_used

## Get total hints available
func get_total_hints() -> int:
	if current_puzzle == null:
		return 0
	return current_puzzle.hints.size()
