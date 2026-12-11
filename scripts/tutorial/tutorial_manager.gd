# res://scripts/tutorial/tutorial_manager.gd
extends Node

## Interactive tutorial system - guides player through 5 steps

signal tutorial_completed
signal tutorial_skipped

enum Step {
	DISABLED,
	PLAY_MOVEMENT_CARD,
	MOVE_PAWN,
	PLAY_ATTACK_CARD,
	ATTACK_ENEMY,
	DEFEND_AGAINST_ATTACK,
	EXPLAIN_ADJACENCY,
	EXPLAIN_WIN_CONDITION,
	COMPLETED
}

var current_step: Step = Step.DISABLED
var is_active: bool = false

# Tutorial state
var _tutorial_move_count: int = 0

## Start tutorial from beginning
func start_tutorial() -> void:
	is_active = true
	current_step = Step.PLAY_MOVEMENT_CARD
	print("[Tutorial] Started - Step: PLAY_MOVEMENT_CARD")

## Stop tutorial (user skipped)
func skip_tutorial() -> void:
	if not is_active:
		return
	is_active = false
	current_step = Step.DISABLED
	_save_tutorial_completion()  # don't auto-pop the tutorial in every new match
	tutorial_skipped.emit()
	print("[Tutorial] Skipped by user")

## Complete current step and advance to next
func complete_step() -> void:
	if not is_active:
		return

	match current_step:
		Step.PLAY_MOVEMENT_CARD:
			current_step = Step.MOVE_PAWN
			print("[Tutorial] Completed PLAY_MOVEMENT_CARD → Next: MOVE_PAWN")

		Step.MOVE_PAWN:
			if _tutorial_move_count >= 1:
				current_step = Step.PLAY_ATTACK_CARD
				print("[Tutorial] Completed MOVE_PAWN → Next: PLAY_ATTACK_CARD")

		Step.PLAY_ATTACK_CARD:
			current_step = Step.ATTACK_ENEMY
			print("[Tutorial] Completed PLAY_ATTACK_CARD → Next: ATTACK_ENEMY")

		Step.ATTACK_ENEMY:
			current_step = Step.DEFEND_AGAINST_ATTACK
			print("[Tutorial] Completed ATTACK_ENEMY → Next: DEFEND_AGAINST_ATTACK")

		Step.DEFEND_AGAINST_ATTACK:
			current_step = Step.EXPLAIN_ADJACENCY
			print("[Tutorial] Completed DEFEND_AGAINST_ATTACK → Next: EXPLAIN_ADJACENCY")

		Step.EXPLAIN_ADJACENCY:
			current_step = Step.EXPLAIN_WIN_CONDITION
			print("[Tutorial] Completed EXPLAIN_ADJACENCY → Next: EXPLAIN_WIN_CONDITION")

		Step.EXPLAIN_WIN_CONDITION:
			current_step = Step.COMPLETED
			is_active = false
			tutorial_completed.emit()
			_save_tutorial_completion()
			print("[Tutorial] Completed!")

## Get instruction text for current step
func get_current_instruction() -> String:
	match current_step:
		Step.PLAY_MOVEMENT_CARD:
			return "Play a [color=#52C77A]Movement card[/color] from your hand.\nTap the green card at the bottom."

		Step.MOVE_PAWN:
			return "You rolled movement points!\nTap one of your pieces (bottom 2 rows), then tap an adjacent cell to move."

		Step.PLAY_ATTACK_CARD:
			return "Now play an [color=#E05252]Attack card[/color] (red button).\nYour piece must be next to an enemy to attack."

		Step.ATTACK_ENEMY:
			return "Select one of your pieces next to an enemy, then tap the enemy to attack."

		Step.DEFEND_AGAINST_ATTACK:
			return "The enemy is attacking!\nChoose to play a [color=#4A90D9]Defense card[/color] (blue) or Pass."

		Step.EXPLAIN_ADJACENCY:
			return "The more allies next to your piece, the bigger your attack die!\n\n0 allies = 1d4\n2 allies = 1d8\n5+ allies = 1d20"

		Step.EXPLAIN_WIN_CONDITION:
			return "Eliminate all enemy pieces to win!\n\nUse Movement to position, Attack to strike, Defense to survive.\n\nGood luck!"

	return ""

## Check if a specific action is allowed in current tutorial step
func is_action_allowed(action: String) -> bool:
	if not is_active:
		return true  # Tutorial disabled, all actions allowed

	match current_step:
		Step.PLAY_MOVEMENT_CARD:
			return action == "play_movement_card"

		Step.MOVE_PAWN:
			return action == "move_pawn" or action == "select_pawn"

		Step.PLAY_ATTACK_CARD:
			return action == "play_attack_card"

		Step.ATTACK_ENEMY:
			return action == "select_attacker" or action == "select_target"

		Step.DEFEND_AGAINST_ATTACK:
			return action == "play_defense_card" or action == "pass_defense"

	return true  # Remaining steps are informational, allow all actions

## Notify tutorial of player action
func on_action_performed(action: String) -> void:
	if not is_active:
		return

	match action:
		"played_movement_card":
			if current_step == Step.PLAY_MOVEMENT_CARD:
				complete_step()

		"moved_pawn":
			if current_step == Step.MOVE_PAWN:
				_tutorial_move_count += 1
				if _tutorial_move_count >= 1:
					complete_step()

		"played_attack_card":
			if current_step == Step.PLAY_ATTACK_CARD:
				complete_step()

		"attack_declared":
			if current_step == Step.ATTACK_ENEMY:
				complete_step()

		"defense_resolved":
			if current_step == Step.DEFEND_AGAINST_ATTACK:
				complete_step()

## Check if tutorial should start on first launch
func should_show_tutorial_on_start() -> bool:
	var save_path := "user://tutorial_completed.save"
	return not FileAccess.file_exists(save_path)

func _save_tutorial_completion() -> void:
	var file := FileAccess.open("user://tutorial_completed.save", FileAccess.WRITE)
	if file:
		file.store_string("completed")
		file.close()

## Reset tutorial completion (for testing or settings)
func reset_tutorial_save() -> void:
	var save_path := "user://tutorial_completed.save"
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
