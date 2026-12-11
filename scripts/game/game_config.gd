# res://scripts/game/game_config.gd
extends Node

## Global configuration for game mode (hot-seat, online, tutorial)

enum PlayerType { HUMAN }
enum GameMode { HOT_SEAT, ONLINE, TUTORIAL }

var game_mode: GameMode = GameMode.HOT_SEAT
var player1_type: PlayerType = PlayerType.HUMAN
var player2_type: PlayerType = PlayerType.HUMAN
var current_puzzle_id: String = ""

## Configure game for hot-seat (both human)
func setup_hot_seat() -> void:
	game_mode = GameMode.HOT_SEAT
	player1_type = PlayerType.HUMAN
	player2_type = PlayerType.HUMAN

## Configure game for online multiplayer
func setup_online() -> void:
	game_mode = GameMode.ONLINE
	player1_type = PlayerType.HUMAN
	player2_type = PlayerType.HUMAN

## Configure game for tutorial puzzle mode
func setup_tutorial(puzzle_id: String) -> void:
	game_mode = GameMode.TUTORIAL
	current_puzzle_id = puzzle_id
	player1_type = PlayerType.HUMAN
	player2_type = PlayerType.HUMAN

## Check if a player is AI (always false now - AI removed)
func is_ai(_player: int) -> bool:
	return false

## Check if a player is human
func is_human(player: int) -> bool:
	return not is_ai(player)
