# AI Game Mode Fix

## Problem

The AI controller (`_ai_controller`) is instantiated in `main.gd:126-128` but is never triggered to execute turns. The game waits for player input even when it's the AI's turn.

## Root Cause

`main.gd` has no logic to detect when it's an AI player's turn and call `_ai_controller.execute_turn()`.

## Solution

Add AI turn detection in `_on_phase_changed()` when phase becomes `PLAY_CARD`:

```gdscript
func _on_phase_changed(phase: TurnManager.Phase) -> void:
	board.clear_highlights()
	_move_selected = Vector2i(-1, -1)
	_attack_selected = Vector2i(-1, -1)
	_pending_attack_card_index = -1
	_pending_attacker_pos = Vector2i(-1, -1)
	match phase:
		TurnManager.Phase.PLAY_CARD:
			# NEW: Trigger AI turn if current player is AI
			var current := TurnManager.current_player
			if GameConfig.is_ai(current) and _ai_controller != null:
				# Small delay so UI updates first
				await get_tree().create_timer(0.3).timeout
				_ai_controller.execute_turn(board.get_board_state(), hud.hand_p1 if current == 1 else hud.hand_p2, current)

		TurnManager.Phase.END:
			if GameManager.state != GameManager.State.GAME_OVER:
				_do_flip_then_next_turn()
		TurnManager.Phase.RESOLVE_DEFENSE:
			var pending: Dictionary = TurnManager.pending_attack
			if not pending.is_empty():
				var ap: Vector2i = pending.get("attacker_pos", Vector2i(-1, -1))
				var dp: Vector2i = pending.get("defender_pos", Vector2i(-1, -1))
				if ap != Vector2i(-1, -1):
					board.set_selected(ap)
				if dp != Vector2i(-1, -1):
					board.highlight_attack_targets([dp])
```

## Test Files Created

1. **scripts/tests/ai_test.gd** - Unit tests for AI logic
   - Run via: Attach to Node and run scene

2. **scripts/tests/ai_integration_test.gd** - Integration test scene
   - Run via: Create scene with this as root script

3. **scripts/tests/ai_diagnostic.gd** - System diagnostic
   - Run via: Tools > Execute EditorScript

## Testing Steps

1. Run diagnostic: `Tools > Execute EditorScript > ai_diagnostic.gd`
2. Apply fix to main.gd
3. Close Godot completely
4. Delete `.godot/` cache
5. Reopen project
6. Test "Play vs AI" > Easy
7. Verify AI places pawns automatically
8. Skip placement as P1
9. Verify AI takes turn automatically after your turn

## Files to Modify

- `/home/jtguzman/Documents/games/bataz/scripts/game/main.gd` (line ~230)

## Additional Issues

The phantom compile errors about main.gd are caused by Godot's script cache being corrupted. After applying the fix:
1. Close Godot
2. `rm -rf .godot/`
3. Reopen project
